--[[
    ADMIN HUB (SUDITO + ITZNPC)
    Script unificado:
      - Tags ADMIN HUB / OWNER (sistema do súdito)
      - Obediência ao OWNER (KING_IDS): kick, kill, fly, unfly, bring, freeze, unfreeze
      - Todas as funções do ITZNPC Hub v1.4
      - Parceria Vexro Emotes intacta (;emotes)
      - Comando ;title para identificação entre quem usa o mesmo script

    - Título começa DESLIGADO
    - Só ativa/desativa por comando ;title (sem painel flutuante)
    - KING_IDS e funções de comando do OWNER intactas
]]

local CoreGui          = game:GetService("CoreGui")
local Players          = game:GetService("Players")
local RunService       = game:GetService("RunService")
local TweenService     = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local TeleportService  = game:GetService("TeleportService")
local Lighting         = game:GetService("Lighting")
local TextService      = game:GetService("TextService")
local TextChatService  = game:GetService("TextChatService")
local ReplicatedStorage= game:GetService("ReplicatedStorage")

local LP = Players.LocalPlayer
local env = (getgenv and getgenv()) or _G

if env.__ADMIN_SUDITO_CLEANUP then
	pcall(env.__ADMIN_SUDITO_CLEANUP)
end

---------------------------------------------------------------------
-- IDs do dono
---------------------------------------------------------------------
local KING_IDS = {
	[3957366350] = true,
	[3800853483] = true,
}

---------------------------------------------------------------------
-- CONFIG VISUAL DAS TAGS
---------------------------------------------------------------------
local TITLE_SCALE = 1
local STUDS_PER_PX = 0.017
local MIN_SCALE = 0.2
local MAX_SCALE = 1.6
local OWNER_HEIGHT = 2.7
local LITE_HEIGHT = 2.3

local FONT = Enum.Font.SourceSansBold
local OWNER_TEXT = "OWNER"
local OWNER_SIZE = 66
local LETTER_H = 76
local RAIN_LINES = 7
local LITE_TEXT = "ADMIN HUB"
local LITE_GLITCH = "4DM1N HU8"
local LITE_SIZE = 34

local RED       = Color3.fromRGB(255, 0, 0)
local LIGHT_RED = Color3.fromRGB(255, 92, 100)
local DARK_RED  = Color3.fromRGB(120, 0, 0)
local BLACK     = Color3.new(0, 0, 0)
local WHITE     = Color3.new(1, 1, 1)
local MUTED     = Color3.fromRGB(200, 200, 200)

local ALT = {
	O = {"0", "1"},
	W = {"1", "0"},
	N = {"0", "1"},
	E = {"3", "0", "1"},
	R = {"2", "1", "0"},
}

local alive = true
local connections = {}
local function track(c)
	connections[#connections + 1] = c
	return c
end

local function putGui(obj)
	local ok = pcall(function()
		if gethui then
			obj.Parent = gethui()
		else
			obj.Parent = CoreGui
		end
	end)
	if not ok or not obj.Parent then
		obj.Parent = LP:WaitForChild("PlayerGui")
	end
end

local function randBit()
	return (math.random() < 0.5) and "0" or "1"
end

local function easeOutBack(x)
	local c1 = 1.70158
	local c3 = c1 + 1
	return 1 + c3 * (x - 1) ^ 3 + c1 * (x - 1) ^ 2
end

local function easeOutCubic(x)
	return 1 - (1 - x) ^ 3
end

local function ramp(v)
	v = math.clamp(v, 0, 1)
	if v < 0.5 then
		return DARK_RED:Lerp(RED, v * 2)
	end
	return RED:Lerp(LIGHT_RED, (v - 0.5) * 2)
end

local function tri(p)
	return math.abs(2 * (p % 1) - 1)
end

local function textWidth(ch, size)
	local ok, v = pcall(function()
		return TextService:GetTextSize(ch, size, FONT, Vector2.new(1000, 1000)).X
	end)
	if ok and type(v) == "number" then
		return v
	end
	return size * 0.6
end

---------------------------------------------------------------------
-- CHAT
---------------------------------------------------------------------
local Chat = { handlers = {}, channel = nil, outbox = {}, sending = false }
local useTCS = false
pcall(function()
	useTCS = (TextChatService.ChatVersion == Enum.ChatVersion.TextChatService)
end)

function Chat.onMessage(fn)
	Chat.handlers[#Chat.handlers + 1] = fn
end

local function dispatch(plr, text)
	if type(text) ~= "string" then return end
	for _, fn in ipairs(Chat.handlers) do
		pcall(fn, plr, text)
	end
end

if useTCS then
	task.spawn(function()
		local channels = TextChatService:WaitForChild("TextChannels", 15)
		local general = channels and channels:WaitForChild("RBXGeneral", 15)
		if general and alive then
			Chat.channel = general
			track(general.MessageReceived:Connect(function(message)
				local src = message.TextSource
				if not src then return end
				local plr = Players:GetPlayerByUserId(src.UserId)
				if plr then
					dispatch(plr, message.Text)
				end
			end))
		end
	end)
else
	local function hook(plr)
		track(plr.Chatted:Connect(function(msg)
			dispatch(plr, msg)
		end))
	end
	for _, plr in ipairs(Players:GetPlayers()) do
		hook(plr)
	end
	track(Players.PlayerAdded:Connect(hook))
end

function Chat.send(text)
	Chat.outbox[#Chat.outbox + 1] = text
	if Chat.sending then return end
	Chat.sending = true
	task.spawn(function()
		while alive and #Chat.outbox > 0 do
			local msg = table.remove(Chat.outbox, 1)
			if useTCS and not Chat.channel then
				local t0 = os.clock()
				while alive and not Chat.channel and os.clock() - t0 < 15 do
					task.wait(0.5)
				end
			end
			pcall(function()
				if useTCS then
					if Chat.channel then
						Chat.channel:SendAsync(msg)
					end
				else
					local ev = ReplicatedStorage:FindFirstChild("DefaultChatSystemChatEvents")
					local say = ev and ev:FindFirstChild("SayMessageRequest")
					if say then
						say:FireServer(msg, "All")
					end
				end
			end)
			task.wait(1.3)
		end
		Chat.sending = false
	end)
end

---------------------------------------------------------------------
-- TAGS
---------------------------------------------------------------------
local tags = {}
local tagLoop = nil

local function destroyTag(tag)
	if tags[tag.uid] == tag then
		tags[tag.uid] = nil
	end
	if tag.bb then
		tag.bb:Destroy()
		tag.bb = nil
	end
end

local function adorn(tag)
	local char = tag.player.Character
	local head = char and char:FindFirstChild("Head")
	if tag.bb and tag.bb.Adornee ~= head then
		tag.bb.Adornee = head
	end
	return head
end

local function distScale(cam, head)
	local dist = (cam.CFrame.Position - head.Position).Magnitude
	local pxPerStud = cam.ViewportSize.Y
		/ (2 * math.tan(math.rad(cam.FieldOfView) / 2) * math.max(dist, 0.5))
	return math.clamp(STUDS_PER_PX * TITLE_SCALE * pxPerStud, MIN_SCALE, MAX_SCALE)
end

local function spawnBit(parent)
	local x = math.random(12, 88) / 100
	local y = math.random(45, 82) / 100
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.AnchorPoint = Vector2.new(0.5, 0.5)
	l.Size = UDim2.new(0, 14, 0, 14)
	l.Position = UDim2.new(x, 0, y, 0)
	l.Font = FONT
	l.Text = randBit()
	l.TextSize = math.random(11, 16)
	l.TextColor3 = (math.random() < 0.3) and WHITE or LIGHT_RED
	l.TextStrokeColor3 = BLACK
	l.TextStrokeTransparency = 0.5
	l.ZIndex = 8
	l.Parent = parent
	local info = TweenInfo.new(1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	TweenService:Create(l, info, {
		Position = UDim2.new(x, 0, y - 0.35, 0),
		TextTransparency = 1,
		TextStrokeTransparency = 1,
	}):Play()
	task.delay(1.05, function()
		l:Destroy()
	end)
end

local function newOwnerTag(plr)
	local tag = {
		kind = "owner",
		player = plr,
		uid = plr.UserId,
		t0 = os.clock(),
		leaving = false,
		leaveT = 0,
	}
	tag.nextGlitch = tag.t0 + 2.8
	tag.glitchUntil = 0
	tag.nextBit = tag.t0 + 0.9
	tag.nextRain = tag.t0
	tag.nextTick = tag.t0

	local count = #OWNER_TEXT
	local widths, total = {}, 0
	for i = 1, count do
		widths[i] = math.ceil(textWidth(OWNER_TEXT:sub(i, i), OWNER_SIZE)) + 2
		total = total + widths[i]
	end
	total = total + 2 * (count - 1)
	local designW = math.max(300, total + 70)

	local bb = Instance.new("BillboardGui")
	bb.Name = "OwnerTag"
	bb.AlwaysOnTop = true
	bb.Size = UDim2.new(0, math.floor(designW * 1.8), 0, 260)
	bb.StudsOffsetWorldSpace = Vector3.new(0, OWNER_HEIGHT, 0)
	bb.LightInfluence = 0
	bb.ResetOnSpawn = false
	putGui(bb)

	local root = Instance.new("Frame")
	root.BackgroundTransparency = 1
	root.AnchorPoint = Vector2.new(0.5, 0.5)
	root.Position = UDim2.new(0.5, 0, 0.5, 0)
	root.Size = UDim2.new(0, designW, 0, 130)
	root.Parent = bb

	local rootScale = Instance.new("UIScale")
	rootScale.Parent = root

	local holder = Instance.new("Frame")
	holder.Name = "Letters"
	holder.BackgroundTransparency = 1
	holder.AnchorPoint = Vector2.new(0.5, 0.5)
	holder.Position = UDim2.new(0.5, 0, 0.45, 0)
	holder.Size = UDim2.new(0, total, 0, LETTER_H)
	holder.Parent = root

	local holderScale = Instance.new("UIScale")
	holderScale.Parent = holder

	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.VerticalAlignment = Enum.VerticalAlignment.Center
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Padding = UDim.new(0, 2)
	layout.Parent = holder

	local letters = {}
	for i = 1, count do
		local ch = OWNER_TEXT:sub(i, i)
		local slot = Instance.new("Frame")
		slot.BackgroundTransparency = 1
		slot.Size = UDim2.new(0, widths[i], 1, 0)
		slot.LayoutOrder = i
		slot.Parent = holder

		local rainLabel = Instance.new("TextLabel")
		rainLabel.Name = "Rain"
		rainLabel.BackgroundTransparency = 1
		rainLabel.AnchorPoint = Vector2.new(0.5, 0.5)
		rainLabel.Position = UDim2.new(0.5, 0, 0.5, 0)
		rainLabel.Size = UDim2.new(0, widths[i] + 8, 0, 104)
		rainLabel.Font = FONT
		rainLabel.TextSize = 13
		rainLabel.TextColor3 = RED
		rainLabel.TextYAlignment = Enum.TextYAlignment.Center
		rainLabel.ZIndex = 1
		rainLabel.Parent = slot

		local rainFade = Instance.new("UIGradient")
		rainFade.Rotation = 90
		rainFade.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.25, 0.1),
			NumberSequenceKeypoint.new(0.75, 0.1),
			NumberSequenceKeypoint.new(1, 1),
		})
		rainFade.Parent = rainLabel

		local rain = {}
		for r = 1, RAIN_LINES do
			rain[r] = randBit()
		end
		rainLabel.Text = table.concat(rain, "\n")

		local function mk(name, z)
			local l = Instance.new("TextLabel")
			l.Name = name
			l.BackgroundTransparency = 1
			l.AnchorPoint = Vector2.new(0.5, 0.5)
			l.Position = UDim2.new(0.5, 0, 0.5, 0)
			l.Size = UDim2.new(0, widths[i] + 20, 1, 0)
			l.Font = FONT
			l.Text = ch
			l.TextSize = OWNER_SIZE
			l.TextColor3 = WHITE
			l.ZIndex = z
			l.Parent = slot
			return l
		end

		local shadow = mk("Shadow", 2)
		local glow = mk("Glow", 3)
		local main = mk("Main", 4)
		shadow.TextColor3 = BLACK
		glow.TextColor3 = RED

		local glowStroke = Instance.new("UIStroke")
		glowStroke.Thickness = 6
		glowStroke.Color = RED
		glowStroke.Parent = glow

		local mainStroke = Instance.new("UIStroke")
		mainStroke.Thickness = 2.5
		mainStroke.Color = BLACK
		mainStroke.Parent = main

		local grad = Instance.new("UIGradient")
		grad.Rotation = 35
		grad.Parent = main

		letters[i] = {
			ch = ch, cur = ch, rain = rain, rainLabel = rainLabel,
			shadow = shadow, glow = glow, main = main,
			glowStroke = glowStroke, mainStroke = mainStroke, grad = grad,
		}
	end

	local line = Instance.new("Frame")
	line.AnchorPoint = Vector2.new(0.5, 0.5)
	line.Position = UDim2.new(0.5, 0, 0.88, 0)
	line.Size = UDim2.new(0, 0, 0, 3)
	line.BorderSizePixel = 0
	line.BackgroundColor3 = WHITE
	line.Parent = root

	local lineGrad = Instance.new("UIGradient")
	lineGrad.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.25, 0),
		NumberSequenceKeypoint.new(0.75, 0),
		NumberSequenceKeypoint.new(1, 1),
	})
	lineGrad.Parent = line

	local function square()
		local d = Instance.new("Frame")
		d.AnchorPoint = Vector2.new(0.5, 0.5)
		d.Size = UDim2.new(0, 6, 0, 6)
		d.BorderSizePixel = 0
		d.BackgroundColor3 = RED
		d.Position = UDim2.new(0.5, 0, 0.88, 0)
		d.Parent = root
		return d
	end

	tag.bb = bb
	tag.root = root
	tag.rootScale = rootScale
	tag.holderScale = holderScale
	tag.letters = letters
	tag.line = line
	tag.lineGrad = lineGrad
	tag.sL = square()
	tag.sR = square()
	local lineMax = total + 30

	local function setChar(L, c)
		if L.cur ~= c then
			L.cur = c
			L.main.Text = c
			L.glow.Text = c
			L.shadow.Text = c
		end
	end

	tag.update = function(self, now, cam)
		if not self.player.Parent then
			destroyTag(self)
			return
		end
		local head = adorn(self)
		if not head then return end
		local t = now - self.t0

		local out = 1
		if self.leaving then
			out = 1 - math.clamp((now - self.leaveT) / 0.4, 0, 1)
			if out <= 0 then
				destroyTag(self)
				return
			end
		end

		if cam then
			self.rootScale.Scale = distScale(cam, head)
		end

		local stepTick = false
		if now >= self.nextTick then
			self.nextTick = now + 0.07
			stepTick = true
		end

		local glitching = now < self.glitchUntil
		if not glitching and not self.leaving and t > 1.6 and now >= self.nextGlitch then
			self.glitchUntil = now + 0.22
			self.nextGlitch = now + 0.22 + 2.6 + math.random() * 3
			glitching = true
		end

		if now >= self.nextRain then
			self.nextRain = now + 0.13
			for i = 1, count do
				local L = letters[i]
				table.remove(L.rain)
				table.insert(L.rain, 1, randBit())
				L.rainLabel.Text = table.concat(L.rain, "\n")
			end
		end

		local shinePos = ((t % 4) / 2.4) * 1.7 - 0.35

		for i = 1, count do
			local L = letters[i]
			local p = math.clamp((t - (i - 1) * 0.12) / 0.6, 0, 1)
			local e = easeOutBack(p)
			local alpha = math.clamp(p * 1.6, 0, 1) * out

			local y = math.sin(t * 3 + i * 0.75) * 4 + (1 - e) * -50 + (1 - out) * -18
			local rot = math.sin(t * 2.2 + i) * 3 + (1 - e) * ((i % 2 == 0) and 22 or -22)

			local jx, jy = 0, 0
			if glitching then
				jx = math.random(-4, 4)
				jy = math.random(-3, 3)
				if math.random() < 0.45 then
					local a = ALT[L.ch] or {"0", "1"}
					setChar(L, a[math.random(#a)])
				else
					setChar(L, L.ch)
				end
			elseif p < 0.92 then
				if stepTick then
					setChar(L, randBit())
				end
			else
				setChar(L, L.ch)
			end

			L.main.Position = UDim2.new(0.5, jx, 0.5, y + jy)
			L.glow.Position = UDim2.new(0.5, jx + (glitching and 5 or 0), 0.5, y + jy)
			L.shadow.Position = UDim2.new(0.5, jx + (glitching and -5 or 3), 0.5, y + jy + 4)
			L.main.Rotation = rot
			L.glow.Rotation = rot
			L.shadow.Rotation = rot

			if glitching then
				L.glow.TextColor3 = WHITE
				L.glow.TextTransparency = 1 - alpha * 0.8
				L.glowStroke.Color = WHITE
				L.shadow.TextColor3 = RED
				L.shadow.TextTransparency = 1 - alpha * 0.9
			else
				L.glow.TextColor3 = RED
				L.glow.TextTransparency = 1 - alpha * 0.45
				L.glowStroke.Color = RED
				L.shadow.TextColor3 = BLACK
				L.shadow.TextTransparency = 1 - alpha * 0.6
			end
			L.glowStroke.Thickness = 5.5 + math.sin(t * 4 + i) * 2
			L.glowStroke.Transparency = 1 - alpha * 0.4
			L.rainLabel.TextTransparency = 1 - alpha * 0.5
			L.main.TextTransparency = 1 - alpha
			L.mainStroke.Transparency = 1 - alpha

			local phase = t * 0.35 + (i - 1) * 0.12
			local center = (shinePos - (i - 1) / count) * count
			local pts = {}
			for s = 0, 5 do
				local x = s / 5
				local base = ramp(0.18 + 0.7 * tri(phase + x * 0.6))
				local k = math.clamp(1 - math.abs(x - center) / 1.0, 0, 1)
				k = k * k * (3 - 2 * k)
				pts[s + 1] = ColorSequenceKeypoint.new(x, base:Lerp(WHITE, k * 0.9))
			end
			L.grad.Color = ColorSequence.new(pts)
		end

		self.holderScale.Scale = (1 + math.sin(t * 2) * 0.025) * (0.8 + 0.2 * out)

		local lp2 = math.clamp((t - 0.5) / 0.7, 0, 1)
		local w = lineMax * easeOutCubic(lp2) * out
		local lineAlpha = lp2 * out
		local ph = t * 0.4

		self.line.Size = UDim2.new(0, w, 0, 3)
		self.line.BackgroundTransparency = 1 - lineAlpha
		self.lineGrad.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, ramp(0.15 + 0.7 * tri(ph))),
			ColorSequenceKeypoint.new(0.5, ramp(0.15 + 0.7 * tri(ph + 0.3))),
			ColorSequenceKeypoint.new(1, ramp(0.15 + 0.7 * tri(ph + 0.6))),
		})

		self.sL.Position = UDim2.new(0.5, -(w / 2 + 8), 0.88, 0)
		self.sR.Position = UDim2.new(0.5, (w / 2 + 8), 0.88, 0)
		self.sL.BackgroundTransparency = 1 - lineAlpha
		self.sR.BackgroundTransparency = 1 - lineAlpha

		if not self.leaving and t > 0.9 and now >= self.nextBit then
			self.nextBit = now + 0.12 + math.random() * 0.2
			spawnBit(self.root)
		end
	end

	return tag
end

local function newLiteTag(plr)
	local tag = {
		kind = "lite",
		player = plr,
		uid = plr.UserId,
		t0 = os.clock(),
		leaving = false,
		leaveT = 0,
		cur = LITE_TEXT,
		seed = math.random() * 10,
	}
	tag.glitchUntil = 0
	tag.nextGlitch = tag.t0 + 3 + math.random() * 4

	local bb = Instance.new("BillboardGui")
	bb.Name = "AdminHubTag"
	bb.AlwaysOnTop = true
	bb.Size = UDim2.new(0, 420, 0, 150)
	bb.StudsOffsetWorldSpace = Vector3.new(0, LITE_HEIGHT, 0)
	bb.LightInfluence = 0
	bb.ResetOnSpawn = false
	putGui(bb)

	local root = Instance.new("Frame")
	root.BackgroundTransparency = 1
	root.AnchorPoint = Vector2.new(0.5, 0.5)
	root.Position = UDim2.new(0.5, 0, 0.5, 0)
	root.Size = UDim2.new(0, 240, 0, 64)
	root.Parent = bb

	local rootScale = Instance.new("UIScale")
	rootScale.Parent = root

	local function mk(name, z)
		local l = Instance.new("TextLabel")
		l.Name = name
		l.BackgroundTransparency = 1
		l.AnchorPoint = Vector2.new(0.5, 0.5)
		l.Position = UDim2.new(0.5, 0, 0.4, 0)
		l.Size = UDim2.new(0, 240, 0, 44)
		l.Font = FONT
		l.Text = LITE_TEXT
		l.TextSize = LITE_SIZE
		l.TextColor3 = WHITE
		l.ZIndex = z
		l.Parent = root
		return l
	end

	local shadow = mk("Shadow", 2)
	local glow = mk("Glow", 3)
	local main = mk("Main", 4)
	shadow.TextColor3 = BLACK
	glow.TextColor3 = RED

	local glowStroke = Instance.new("UIStroke")
	glowStroke.Thickness = 4
	glowStroke.Color = RED
	glowStroke.Parent = glow

	local mainStroke = Instance.new("UIStroke")
	mainStroke.Thickness = 2
	mainStroke.Color = BLACK
	mainStroke.Parent = main

	local grad = Instance.new("UIGradient")
	grad.Rotation = 15
	grad.Parent = main

	local line = Instance.new("Frame")
	line.AnchorPoint = Vector2.new(0.5, 0.5)
	line.Position = UDim2.new(0.5, 0, 0.88, 0)
	line.Size = UDim2.new(0, 0, 0, 2)
	line.BorderSizePixel = 0
	line.BackgroundColor3 = WHITE
	line.Parent = root

	local lineGrad = Instance.new("UIGradient")
	lineGrad.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.25, 0),
		NumberSequenceKeypoint.new(0.75, 0),
		NumberSequenceKeypoint.new(1, 1),
	})
	lineGrad.Parent = line

	tag.bb = bb
	tag.rootScale = rootScale
	tag.shadow = shadow
	tag.glow = glow
	tag.main = main
	tag.glowStroke = glowStroke
	tag.mainStroke = mainStroke
	tag.grad = grad
	tag.line = line
	tag.lineGrad = lineGrad

	tag.update = function(self, now, cam)
		if not self.player.Parent then
			destroyTag(self)
			return
		end
		local head = adorn(self)
		if not head then return end
		local t = now - self.t0

		local out = 1
		if self.leaving then
			out = 1 - math.clamp((now - self.leaveT) / 0.35, 0, 1)
			if out <= 0 then
				destroyTag(self)
				return
			end
		end

		if cam then
			self.rootScale.Scale = distScale(cam, head)
		end

		local p = math.clamp(t / 0.5, 0, 1)
		local e = easeOutBack(p)
		local alpha = math.clamp(p * 1.6, 0, 1) * out

		local glitching = now < self.glitchUntil
		if not glitching and not self.leaving and t > 2 and now >= self.nextGlitch then
			self.glitchUntil = now + 0.18
			self.nextGlitch = now + 0.18 + 5 + math.random() * 5
			glitching = true
		end
		local txt = LITE_TEXT
		if glitching and math.random() < 0.6 then
			txt = LITE_GLITCH
		end
		if self.cur ~= txt then
			self.cur = txt
			self.main.Text = txt
			self.glow.Text = txt
			self.shadow.Text = txt
		end

		local y = math.sin(t * 2.2 + self.seed) * 3 + (1 - e) * -26 + (1 - out) * -12
		local jx = glitching and math.random(-3, 3) or 0
		self.main.Position = UDim2.new(0.5, jx, 0.4, y)
		self.glow.Position = UDim2.new(0.5, jx + (glitching and 4 or 0), 0.4, y)
		self.shadow.Position = UDim2.new(0.5, jx + (glitching and -4 or 2), 0.4, y + 3)

		if glitching then
			self.glow.TextColor3 = WHITE
			self.glow.TextTransparency = 1 - alpha * 0.8
			self.glowStroke.Color = WHITE
			self.shadow.TextColor3 = RED
			self.shadow.TextTransparency = 1 - alpha * 0.9
		else
			self.glow.TextColor3 = RED
			self.glow.TextTransparency = 1 - alpha * 0.45
			self.glowStroke.Color = RED
			self.shadow.TextColor3 = BLACK
			self.shadow.TextTransparency = 1 - alpha * 0.6
		end
		self.glowStroke.Thickness = 3.5 + math.sin(t * 3.5 + self.seed) * 1.5
		self.glowStroke.Transparency = 1 - alpha * 0.4
		self.main.TextTransparency = 1 - alpha
		self.mainStroke.Transparency = 1 - alpha

		local phase = t * 0.3 + self.seed
		local shinePos = ((t % 5.5) / 2.2) * 1.6 - 0.3
		local pts = {}
		for s = 0, 5 do
			local x = s / 5
			local base = ramp(0.18 + 0.7 * tri(phase + x * 0.5))
			local k = math.clamp(1 - math.abs(x - shinePos) / 0.28, 0, 1)
			k = k * k * (3 - 2 * k)
			pts[s + 1] = ColorSequenceKeypoint.new(x, base:Lerp(WHITE, k * 0.9))
		end
		self.grad.Color = ColorSequence.new(pts)

		local lp2 = math.clamp((t - 0.3) / 0.6, 0, 1)
		local w = 120 * easeOutCubic(lp2) * out
		local ph = t * 0.4
		self.line.Size = UDim2.new(0, w, 0, 2)
		self.line.BackgroundTransparency = 1 - lp2 * out
		self.lineGrad.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, ramp(0.15 + 0.7 * tri(ph))),
			ColorSequenceKeypoint.new(0.5, ramp(0.15 + 0.7 * tri(ph + 0.3))),
			ColorSequenceKeypoint.new(1, ramp(0.15 + 0.7 * tri(ph + 0.6))),
		})
	end

	return tag
end

local function ensureLoop()
	if tagLoop then return end
	tagLoop = RunService.RenderStepped:Connect(function()
		local now = os.clock()
		local cam = workspace.CurrentCamera
		for _, tag in pairs(tags) do
			pcall(tag.update, tag, now, cam)
		end
	end)
end

local function setTag(plr, kind)
	local old = tags[plr.UserId]
	if old and old.kind == kind and not old.leaving then
		return
	end
	if old then
		destroyTag(old)
	end
	local tag
	if kind == "owner" then
		tag = newOwnerTag(plr)
	else
		tag = newLiteTag(plr)
	end
	tags[plr.UserId] = tag
	ensureLoop()
end

local function dropTag(uid, animated)
	local tag = tags[uid]
	if not tag then return end
	if animated and not tag.leaving then
		tag.leaving = true
		tag.leaveT = os.clock()
	else
		destroyTag(tag)
	end
end

---------------------------------------------------------------------
-- EFEITOS NO PERSONAGEM (OWNER)
---------------------------------------------------------------------
local Fly = { on = false, speed = 100, bv = nil, bg = nil, conn = nil, char = nil, vols = {} }

local function muteSounds(char)
	Fly.vols = {}
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if not hrp then return end
	for _, s in ipairs(hrp:GetChildren()) do
		if s:IsA("Sound") then
			Fly.vols[s] = s.Volume
			s.Volume = 0
		end
	end
end

local function restoreSounds(char)
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if hrp then
		for _, s in ipairs(hrp:GetChildren()) do
			if s:IsA("Sound") then
				s.Volume = Fly.vols[s] or 0.5
			end
		end
	end
	Fly.vols = {}
end

function Fly.start()
	if Fly.on then return end
	local char = LP.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not hrp or not hum then return end

	Fly.on = true
	Fly.char = char
	hum.Sit = false
	hum.PlatformStand = true
	muteSounds(char)

	local bv = Instance.new("BodyVelocity")
	bv.MaxForce = Vector3.new(1e9, 1e9, 1e9)
	bv.Velocity = Vector3.new(0, 0, 0)
	bv.Parent = hrp
	Fly.bv = bv

	local bg = Instance.new("BodyGyro")
	bg.MaxTorque = Vector3.new(1e9, 1e9, 1e9)
	bg.CFrame = hrp.CFrame
	bg.Parent = hrp
	Fly.bg = bg

	Fly.conn = RunService.RenderStepped:Connect(function()
		local c = Fly.char
		local h = c and c:FindFirstChildOfClass("Humanoid")
		local r = c and c:FindFirstChild("HumanoidRootPart")
		local cam = workspace.CurrentCamera
		if not Fly.on or not h or not r or not cam or not Fly.bv or not Fly.bg then return end
		if not h.PlatformStand then h.PlatformStand = true end

		local look = cam.CFrame.LookVector
		local move = h.MoveDirection * Fly.speed
		if move.Magnitude > 0 then
			if math.abs(look.Y) > 0.2 then
				move = move + Vector3.new(0, look.Y * Fly.speed, 0)
			end
		else
			move = Fly.bv.Velocity:Lerp(Vector3.new(0, 0, 0), 0.15)
		end

		Fly.bv.Velocity = Fly.bv.Velocity:Lerp(move, 0.25)

		local factor = math.min(move.Magnitude / Fly.speed, 1)
		local dir = 1
		if cam.CFrame:VectorToObjectSpace(move).Z < 0 then dir = -1 end
		local tilt = CFrame.Angles(math.rad(40) * factor * dir, 0, 0)
		local target = CFrame.new(r.Position, r.Position + look) * tilt
		Fly.bg.CFrame = Fly.bg.CFrame:Lerp(target, 0.3)
	end)
end

function Fly.stop()
	if not Fly.on then return end
	Fly.on = false
	if Fly.conn then Fly.conn:Disconnect() Fly.conn = nil end
	if Fly.bv then Fly.bv:Destroy() Fly.bv = nil end
	if Fly.bg then Fly.bg:Destroy() Fly.bg = nil end
	local char = LP.Character
	if char then
		restoreSounds(char)
		local hum = char:FindFirstChildOfClass("Humanoid")
		if hum then
			hum.PlatformStand = false
			hum.Sit = false
			hum:ChangeState(Enum.HumanoidStateType.GettingUp)
		end
	end
end

function Fly.reset()
	Fly.on = false
	if Fly.conn then Fly.conn:Disconnect() Fly.conn = nil end
	Fly.bv = nil
	Fly.bg = nil
	Fly.vols = {}
end

local function doKill()
	local char = LP.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if hum then hum.Health = 0 end
end

local function doBring(sender)
	local sc = sender.Character
	local shrp = sc and sc:FindFirstChild("HumanoidRootPart")
	local char = LP.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if not shrp or not hrp then return end
	local pos = (shrp.CFrame * CFrame.new(0, 0, -4)).Position
	hrp.CFrame = CFrame.lookAt(pos, Vector3.new(shrp.Position.X, pos.Y, shrp.Position.Z))
end

local frozenNow = false
local function setFrozen(on)
	frozenNow = on
	local char = LP.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if hrp then hrp.Anchored = on end
end

---------------------------------------------------------------------
-- ESTADO DO TÍTULO (começa DESLIGADO – só por ;title)
---------------------------------------------------------------------
local active = false
local peers = {}
local lastHello = 0
local helloPending = false
local titleCooldown = 0

local function scheduleHello(force)
	if helloPending then return end
	if not force and os.clock() - lastHello < 30 then return end
	helloPending = true
	task.delay(0.4 + math.random() * 5, function()
		helloPending = false
		if not alive or not active then return end
		lastHello = os.clock()
		Chat.send(";title")
	end)
end

local function activate()
	if active then return end
	active = true
	setTag(LP, "lite")
	lastHello = os.clock()
	titleCooldown = os.clock() + 2.0
	Chat.send(";title")
end

local function deactivate()
	if not active then return end
	active = false
	Fly.stop()
	if frozenNow then setFrozen(false) end
	titleCooldown = os.clock() + 2.0
	Chat.send(";off")
	peers = {}
	for uid in pairs(tags) do
		dropTag(uid, true)
	end
end

---------------------------------------------------------------------
-- MENSAGENS DO CHAT (tags + ordens do OWNER)
---------------------------------------------------------------------
Chat.onMessage(function(plr, text)
	if not active or plr == LP then return end
	local cmd, arg = text:lower():match("^;(%a+)%s*(.-)%s*$")
	if not cmd then return end
	local isKing = KING_IDS[plr.UserId] == true

	if cmd == "title" or cmd == "hub" then
		if not isKing and not peers[plr.UserId] then
			peers[plr.UserId] = true
			setTag(plr, "lite")
			scheduleHello(false)
		end
	elseif cmd == "off" then
		if peers[plr.UserId] then
			peers[plr.UserId] = nil
			dropTag(plr.UserId, true)
		end
	elseif not isKing then
		return
	elseif cmd == "ping" then
		scheduleHello(true)
	elseif cmd == "owner" then
		if arg == "on" then
			setTag(plr, "owner")
		elseif arg == "off" then
			dropTag(plr.UserId, true)
		end
	elseif arg == LP.Name:lower() then
		if cmd == "kick" then
			task.delay(0.3, function()
				LP:Kick("Expulso pelo OWNER")
			end)
		elseif cmd == "kill" then
			doKill()
		elseif cmd == "fly" then
			Fly.start()
		elseif cmd == "unfly" then
			Fly.stop()
		elseif cmd == "bring" then
			doBring(plr)
		elseif cmd == "freeze" then
			setFrozen(true)
		elseif cmd == "unfreeze" then
			setFrozen(false)
		end
	end
end)

track(Players.PlayerRemoving:Connect(function(plr)
	peers[plr.UserId] = nil
	dropTag(plr.UserId, false)
end))

track(LP.CharacterAdded:Connect(function()
	Fly.reset()
	frozenNow = false
end))

---------------------------------------------------------------------
-- ITZNPC HUB
---------------------------------------------------------------------
local flySpeed, flying = 100, false
local bodyVelocity, bodyGyro, flightConnection
local espEnabled = false
local spinning, spinGyro, spinSpeed = false, nil, 50
local notifSlots = 0
local savedSpeed, savedJump, persistEnabled = 16, 50, false
local killed = false
local conns = {}
local function track2(c)
	conns[#conns + 1] = c
	return c
end

local screenGui = Instance.new("ScreenGui")
screenGui.Name = "AdminHubITZ"
screenGui.Parent = CoreGui
screenGui.ResetOnSpawn = false
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screenGui.IgnoreGuiInset = true

local function tw(obj, prop, to, t)
	TweenService:Create(obj, TweenInfo.new(t, Enum.EasingStyle.Quad), {[prop]=to}):Play()
end

local function notify(text)
	spawn(function()
		notifSlots = notifSlots + 1
		local slot = notifSlots
		local notif = Instance.new("Frame")
		notif.Size = UDim2.new(0, 320, 0, 50)
		notif.Position = UDim2.new(0.5, -160, 0, 20 + (slot - 1) * 58)
		notif.BackgroundColor3 = Color3.fromRGB(15, 15, 15)
		notif.BackgroundTransparency = 1
		notif.BorderSizePixel = 0
		notif.ZIndex = 200
		notif.Parent = screenGui
		Instance.new("UICorner", notif).CornerRadius = UDim.new(0, 8)

		local stroke = Instance.new("UIStroke", notif)
		stroke.Color = Color3.fromRGB(255, 255, 255)
		stroke.Thickness = 1.5
		stroke.Transparency = 1

		local lbl = Instance.new("TextLabel", notif)
		lbl.Size = UDim2.new(1, -16, 1, 0)
		lbl.Position = UDim2.new(0, 8, 0, 0)
		lbl.BackgroundTransparency = 1
		lbl.Text = text
		lbl.TextColor3 = Color3.fromRGB(255, 255, 255)
		lbl.Font = Enum.Font.GothamBold
		lbl.TextSize = 14
		lbl.TextXAlignment = Enum.TextXAlignment.Left
		lbl.TextTransparency = 1
		lbl.TextWrapped = true
		lbl.ZIndex = 201

		tw(notif, "BackgroundTransparency", 0.1, 0.3)
		tw(lbl, "TextTransparency", 0, 0.3)
		tw(stroke, "Transparency", 0.5, 0.3)

		wait(3)

		tw(notif, "BackgroundTransparency", 1, 0.3)
		tw(lbl, "TextTransparency", 1, 0.3)
		tw(stroke, "Transparency", 1, 0.3)

		wait(0.35)
		if notif then notif:Destroy() end
		notifSlots = math.max(0, notifSlots - 1)
	end)
end

local function playIntro()
	local ov = Instance.new("Frame")
	ov.Name = "Intro"
	ov.Size = UDim2.new(1, 0, 1, 0)
	ov.BackgroundColor3 = Color3.fromRGB(5, 5, 8)
	ov.BackgroundTransparency = 0
	ov.BorderSizePixel = 0
	ov.ZIndex = 500
	ov.Parent = screenGui

	local glow = Instance.new("Frame", ov)
	glow.Size = UDim2.new(0, 180, 0, 3)
	glow.Position = UDim2.new(0.5, -90, 0.5, -78)
	glow.BackgroundColor3 = Color3.fromRGB(255, 40, 40)
	glow.BorderSizePixel = 0
	glow.BackgroundTransparency = 1
	glow.ZIndex = 502
	Instance.new("UICorner", glow).CornerRadius = UDim.new(1, 0)

	local function mkLbl(text, yOff, sz, col, bold)
		local l = Instance.new("TextLabel", ov)
		l.Size = UDim2.new(1, -40, 0, sz + 14)
		l.Position = UDim2.new(0, 20, 0.5, yOff)
		l.BackgroundTransparency = 1
		l.Text = text
		l.TextColor3 = col or Color3.fromRGB(255, 255, 255)
		l.Font = bold and Enum.Font.GothamBold or Enum.Font.Gotham
		l.TextSize = sz
		l.TextXAlignment = Enum.TextXAlignment.Center
		l.TextTransparency = 1
		l.TextWrapped = true
		l.ZIndex = 501
		return l
	end

	local brand = mkLbl("ADMIN HUB  x  VEXRO", -62, 26, Color3.fromRGB(255, 255, 255), true)
	local sub   = mkLbl("Mobile Hub  •  Emotes Partnership", -28, 14, Color3.fromRGB(220, 150, 150), false)
	local ver   = mkLbl("v1.4  |  Title System", 2, 15, Color3.fromRGB(140, 140, 150), false)
	local line  = mkLbl("────────────────────────", 28, 12, Color3.fromRGB(50, 48, 70), false)
	local hint  = mkLbl(";cmds   •   ;emotes   •   ;title   •   ;credits", 52, 13, Color3.fromRGB(120, 120, 135), false)

	spawn(function()
		local function fi(obj, d, prop)
			wait(d)
			tw(obj, prop or "TextTransparency", 0, 0.55)
		end
		fi(glow, 0.15, "BackgroundTransparency")
		fi(brand, 0.35)
		fi(sub, 0.75)
		fi(ver, 1.1)
		fi(line, 1.35)
		fi(hint, 1.6)
		wait(3.2)
		for _, l in ipairs({brand, sub, ver, line, hint}) do
			tw(l, "TextTransparency", 1, 0.45)
		end
		tw(glow, "BackgroundTransparency", 1, 0.45)
		wait(0.5)
		tw(ov, "BackgroundTransparency", 1, 0.7)
		wait(0.75)
		ov:Destroy()
	end)
end

local creditsLang = "PT"
local creditsData = {
	PT = {
		title    = "Admin Hub  x  Vexro",
		founders = "Fundadores",
		dev1     = "@ITZNPC_ofc  -  Criador, conceito & testes",
		dev2     = "Claude AI  -  Engenharia & desenvolvimento do código",
		partner  = "Parceria Emotes",
		partner1 = "Zyrovell / Egee  -  Vexro Emotes (comando ;emotes)",
		partner2 = "Discord: _ege.  |  Site: vexroscripts.com.tr",
		version  = "Versão: 1.4   |   Title System integrado",
		body = {
			"Este projeto foi desenvolvido com o objetivo de criar",
			"uma solução completa e funcional para dispositivos",
			"móveis dentro do Roblox.",
			"",
			"O desenvolvimento partiu da iniciativa de @ITZNPC_ofc.",
			"",
			"A parceria com a Claude AI foi essencial.",
			"",
			"Sistema de título (ADMIN HUB) integrado para identificação",
			"entre usuários do mesmo script. Ative com ;title",
			"",
			"PARCERIA: O comando ;emotes carrega o Vexro Emotes,",
			"criado por Zyrovell (Egee). Os créditos do sistema de",
			"emotes pertencem integralmente ao autor original.",
		},
		btnSwitch = "EN  English",
	},
	EN = {
		title    = "Admin Hub  x  Vexro",
		founders = "Founders",
		dev1     = "@ITZNPC_ofc  -  Creator, concept & testing",
		dev2     = "Claude AI  -  Code engineering & development",
		partner  = "Emotes Partnership",
		partner1 = "Zyrovell / Egee  -  Vexro Emotes (;emotes command)",
		partner2 = "Discord: _ege.  |  Site: vexroscripts.com.tr",
		version  = "Version: 1.4   |   Title System integrated",
		body = {
			"This project was developed with the goal of creating a",
			"complete and functional solution for mobile devices",
			"within Roblox.",
			"",
			"Development was initiated by @ITZNPC_ofc.",
			"",
			"The partnership with Claude AI was essential.",
			"",
			"Title system (ADMIN HUB) integrated for identification",
			"among users of the same script. Activate with ;title",
			"",
			"PARTNERSHIP: The ;emotes command loads Vexro Emotes,",
			"created by Zyrovell (Egee). Full credit for the emote",
			"system belongs to the original author.",
		},
		btnSwitch = "PT  Portugues",
	}
}

local function showCreditsPanel()
	if screenGui:FindFirstChild("CreditsPanel") then
		screenGui.CreditsPanel:Destroy()
		return
	end

	local panel = Instance.new("Frame")
	panel.Name = "CreditsPanel"
	panel.Size = UDim2.new(0, 400, 0, 560)
	panel.Position = UDim2.new(0.5, -200, 0.5, -280)
	panel.BackgroundColor3 = Color3.fromRGB(12, 12, 16)
	panel.BorderSizePixel = 0
	panel.ZIndex = 300
	panel.Parent = screenGui
	Instance.new("UICorner", panel).CornerRadius = UDim.new(0, 14)

	local ps = Instance.new("UIStroke", panel)
	ps.Color = Color3.fromRGB(255, 60, 60)
	ps.Thickness = 1.5
	ps.Transparency = 0.35

	local header = Instance.new("Frame", panel)
	header.Size = UDim2.new(1, 0, 0, 48)
	header.BackgroundColor3 = Color3.fromRGB(18, 16, 28)
	header.BorderSizePixel = 0
	header.ZIndex = 301
	Instance.new("UICorner", header).CornerRadius = UDim.new(0, 14)

	local accent = Instance.new("Frame", header)
	accent.Size = UDim2.new(0, 4, 1, 0)
	accent.BackgroundColor3 = Color3.fromRGB(255, 60, 60)
	accent.BorderSizePixel = 0
	accent.ZIndex = 302

	local titleLbl = Instance.new("TextLabel", header)
	titleLbl.Size = UDim2.new(0.55, 0, 1, 0)
	titleLbl.Position = UDim2.new(0.04, 0, 0, 0)
	titleLbl.BackgroundTransparency = 1
	titleLbl.Text = "CRÉDITOS"
	titleLbl.TextColor3 = Color3.fromRGB(245, 245, 255)
	titleLbl.Font = Enum.Font.GothamBold
	titleLbl.TextSize = 15
	titleLbl.TextXAlignment = Enum.TextXAlignment.Left
	titleLbl.ZIndex = 302

	local langBtn = Instance.new("TextButton", header)
	langBtn.Size = UDim2.new(0, 95, 0, 28)
	langBtn.Position = UDim2.new(1, -132, 0.5, -14)
	langBtn.BackgroundColor3 = Color3.fromRGB(28, 24, 48)
	langBtn.Text = creditsData[creditsLang].btnSwitch
	langBtn.TextColor3 = Color3.fromRGB(255, 195, 195)
	langBtn.Font = Enum.Font.GothamBold
	langBtn.TextSize = 11
	langBtn.BorderSizePixel = 0
	langBtn.ZIndex = 302
	Instance.new("UICorner", langBtn).CornerRadius = UDim.new(0, 7)

	local closeBtn = Instance.new("TextButton", header)
	closeBtn.Size = UDim2.new(0, 28, 0, 28)
	closeBtn.Position = UDim2.new(1, -34, 0.5, -14)
	closeBtn.BackgroundColor3 = Color3.fromRGB(45, 20, 28)
	closeBtn.Text = "X"
	closeBtn.TextColor3 = Color3.fromRGB(255, 100, 110)
	closeBtn.Font = Enum.Font.GothamBold
	closeBtn.TextSize = 14
	closeBtn.BorderSizePixel = 0
	closeBtn.ZIndex = 302
	Instance.new("UICorner", closeBtn).CornerRadius = UDim.new(0, 7)

	closeBtn.MouseButton1Click:Connect(function()
		panel:Destroy()
	end)

	local scroll = Instance.new("ScrollingFrame", panel)
	scroll.Size = UDim2.new(1, -16, 1, -54)
	scroll.Position = UDim2.new(0, 8, 0, 50)
	scroll.BackgroundTransparency = 1
	scroll.BorderSizePixel = 0
	scroll.ScrollBarThickness = 5
	scroll.ScrollBarImageColor3 = Color3.fromRGB(90, 90, 90)
	scroll.ZIndex = 301
	scroll.CanvasSize = UDim2.new(0, 0, 0, 0)

	local function rebuildContent(lang)
		for _, c in ipairs(scroll:GetChildren()) do
			if c:IsA("GuiObject") then c:Destroy() end
		end
		local d = creditsData[lang]
		local y = 10

		local function addText(text, sz, col, bold)
			local l = Instance.new("TextLabel", scroll)
			l.Size = UDim2.new(1, -8, 0, sz + 10)
			l.Position = UDim2.new(0, 4, 0, y)
			l.BackgroundTransparency = 1
			l.Text = text
			l.TextColor3 = col
			l.Font = bold and Enum.Font.GothamBold or Enum.Font.Gotham
			l.TextSize = sz
			l.TextXAlignment = Enum.TextXAlignment.Center
			l.TextWrapped = true
			l.ZIndex = 302
			y = y + sz + 12
		end

		local function addSep()
			local s = Instance.new("Frame", scroll)
			s.Size = UDim2.new(0.88, 0, 0, 1)
			s.Position = UDim2.new(0.06, 0, 0, y)
			s.BackgroundColor3 = Color3.fromRGB(50, 50, 50)
			s.BorderSizePixel = 0
			s.ZIndex = 302
			y = y + 14
		end

		addText(d.title, 17, Color3.fromRGB(255, 255, 255), true)
		addSep()
		for _, line in ipairs(d.body) do
			if line == "" then
				y = y + 6
			else
				addText(line, 12, Color3.fromRGB(185, 185, 185), false)
			end
		end
		addSep()
		addText(d.founders, 14, Color3.fromRGB(255, 215, 60), true)
		addText(d.dev1, 12, Color3.fromRGB(210, 210, 210), false)
		addText(d.dev2, 12, Color3.fromRGB(210, 210, 210), false)
		addSep()
		addText(d.partner or "Parceria Emotes", 14, Color3.fromRGB(255, 140, 140), true)
		addText(d.partner1 or "", 12, Color3.fromRGB(210, 210, 210), false)
		addText(d.partner2 or "", 12, Color3.fromRGB(210, 210, 210), false)
		addSep()
		addText(d.version, 11, Color3.fromRGB(120, 120, 120), false)
		scroll.CanvasSize = UDim2.new(0, 0, 0, y + 20)
	end

	rebuildContent(creditsLang)

	langBtn.MouseButton1Click:Connect(function()
		creditsLang = (creditsLang == "PT") and "EN" or "PT"
		langBtn.Text = creditsData[creditsLang].btnSwitch
		rebuildContent(creditsLang)
	end)

	local dragging2, dragStart2, startPos2
	header.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			dragging2 = true
			dragStart2 = i.Position
			startPos2 = panel.Position
		end
	end)
	header.InputChanged:Connect(function(i)
		if dragging2 and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
			local d = i.Position - dragStart2
			panel.Position = UDim2.new(startPos2.X.Scale, startPos2.X.Offset + d.X, startPos2.Y.Scale, startPos2.Y.Offset + d.Y)
		end
	end)
	header.InputEnded:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			dragging2 = false
		end
	end)
end

---------------------------------------------------------------------
-- ESP
---------------------------------------------------------------------
local espBillboards = {}

local function removeESP(p)
	if espBillboards[p] then
		pcall(function() espBillboards[p]:Destroy() end)
		espBillboards[p] = nil
	end
	if p.Character then
		local h = p.Character:FindFirstChild("ESP_H")
		if h then h:Destroy() end
	end
end

local function createESP(p)
	if p == LP then return end
	if not p.Character or not p.Character:FindFirstChild("HumanoidRootPart") then return end
	removeESP(p)

	pcall(function()
		local h = Instance.new("Highlight", p.Character)
		h.Name = "ESP_H"
		h.Adornee = p.Character
		h.FillColor = Color3.fromRGB(255, 30, 30)
		h.OutlineColor = Color3.fromRGB(255, 255, 255)
		h.FillTransparency = 0.55
		h.OutlineTransparency = 0
	end)

	pcall(function()
		local bb = Instance.new("BillboardGui", CoreGui)
		bb.Name = "ESP_BB"
		bb.Adornee = p.Character.HumanoidRootPart
		bb.Size = UDim2.new(0, 130, 0, 46)
		bb.StudsOffset = Vector3.new(0, 3.4, 0)
		bb.AlwaysOnTop = true
		bb.ResetOnSpawn = false

		local nameLbl = Instance.new("TextLabel", bb)
		nameLbl.Size = UDim2.new(1, 0, 0.52, 0)
		nameLbl.BackgroundTransparency = 1
		nameLbl.Text = p.DisplayName
		nameLbl.TextColor3 = Color3.fromRGB(255, 255, 255)
		nameLbl.Font = Enum.Font.GothamBold
		nameLbl.TextSize = 14
		nameLbl.TextStrokeTransparency = 0.35

		local distLbl = Instance.new("TextLabel", bb)
		distLbl.Size = UDim2.new(1, 0, 0.48, 0)
		distLbl.Position = UDim2.new(0, 0, 0.52, 0)
		distLbl.BackgroundTransparency = 1
		distLbl.Text = "-- m"
		distLbl.TextColor3 = Color3.fromRGB(200, 200, 200)
		distLbl.Font = Enum.Font.Gotham
		distLbl.TextSize = 12
		distLbl.TextStrokeTransparency = 0.35

		espBillboards[p] = bb

		local espConn
		espConn = RunService.RenderStepped:Connect(function()
			if killed or not bb or not bb.Parent then
				if espConn then espConn:Disconnect() end
				return
			end
			if not espEnabled then return end
			local mc = LP.Character
			local tc = p.Character
			if mc and tc and mc:FindFirstChild("HumanoidRootPart") and tc:FindFirstChild("HumanoidRootPart") then
				local dist = math.floor((mc.HumanoidRootPart.Position - tc.HumanoidRootPart.Position).Magnitude)
				distLbl.Text = dist .. " m"
				if dist < 20 then
					distLbl.TextColor3 = Color3.fromRGB(255, 70, 70)
				elseif dist < 60 then
					distLbl.TextColor3 = Color3.fromRGB(255, 200, 40)
				else
					distLbl.TextColor3 = Color3.fromRGB(80, 220, 80)
				end
			end
		end)
	end)
end

local function enableESP()
	espEnabled = true
	for _, p in pairs(Players:GetPlayers()) do
		if p ~= LP then createESP(p) end
	end
end

local function disableESP()
	espEnabled = false
	for _, p in pairs(Players:GetPlayers()) do
		removeESP(p)
	end
end

for _, p in pairs(Players:GetPlayers()) do
	if p ~= LP then
		track2(p.CharacterAdded:Connect(function()
			wait(0.5)
			if espEnabled and not killed then createESP(p) end
		end))
	end
end

track2(Players.PlayerAdded:Connect(function(p)
	track2(p.CharacterAdded:Connect(function()
		wait(0.5)
		if espEnabled and not killed then createESP(p) end
	end))
end))

track2(Players.PlayerRemoving:Connect(function(p)
	removeESP(p)
end))

---------------------------------------------------------------------
-- FLY
---------------------------------------------------------------------
local function startFlying()
	if flying then return end
	local char = LP.Character
	if not char or not char:FindFirstChild("HumanoidRootPart") then return end
	flying = true
	local hum = char:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.Sit = false
		hum.PlatformStand = true
		hum:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, false)
		hum:SetStateEnabled(Enum.HumanoidStateType.FallingDown, false)
	end
	bodyVelocity = Instance.new("BodyVelocity")
	bodyVelocity.MaxForce = Vector3.new(1e9, 1e9, 1e9)
	bodyVelocity.Velocity = Vector3.new(0, 0, 0)
	bodyVelocity.Parent = char.HumanoidRootPart
	bodyGyro = Instance.new("BodyGyro")
	bodyGyro.MaxTorque = Vector3.new(1e9, 1e9, 1e9)
	bodyGyro.CFrame = char.HumanoidRootPart.CFrame
	bodyGyro.Parent = char.HumanoidRootPart
	local riseStart = tick()
	while tick() - riseStart < 0.18 do
		if not flying or not bodyVelocity then break end
		bodyVelocity.Velocity = Vector3.new(0, 12, 0)
		RunService.RenderStepped:Wait()
	end
	flightConnection = RunService.RenderStepped:Connect(function()
		if not flying or not char or not char:FindFirstChild("HumanoidRootPart") then return end
		local h = char:FindFirstChildOfClass("Humanoid")
		if h and not h.PlatformStand then h.PlatformStand = true end
		local cam = workspace.CurrentCamera.CFrame.LookVector
		local move = char.Humanoid.MoveDirection * flySpeed
		if move.Magnitude > 0 then
			if cam.Y > 0.2 then
				move = move + Vector3.new(0, cam.Y * flySpeed, 0)
			elseif cam.Y < -0.2 then
				move = move + Vector3.new(0, cam.Y * flySpeed, 0)
			end
		else
			move = bodyVelocity.Velocity:Lerp(Vector3.new(0, 0, 0), 0.15)
		end
		bodyVelocity.Velocity = bodyVelocity.Velocity:Lerp(move, 0.25)
		local factor = math.min(move.Magnitude / flySpeed, 1)
		local dir = 1
		if workspace.CurrentCamera.CFrame:VectorToObjectSpace(move).Z < 0 then dir = -1 end
		local tiltCF = CFrame.Angles(math.rad(40) * factor * dir, 0, 0)
		local target = CFrame.new(char.HumanoidRootPart.Position, char.HumanoidRootPart.Position + cam) * tiltCF
		bodyGyro.CFrame = bodyGyro.CFrame:Lerp(target, 0.3)
	end)
end

local function stopFlying()
	if not flying then return end
	flying = false
	local char = LP.Character
	if flightConnection then flightConnection:Disconnect() flightConnection = nil end
	if bodyVelocity then bodyVelocity:Destroy() bodyVelocity = nil end
	if bodyGyro then bodyGyro:Destroy() bodyGyro = nil end
	if char then
		local hum = char:FindFirstChildOfClass("Humanoid")
		if hum then hum.PlatformStand = false end
	end
end

track2(LP.CharacterAdded:Connect(function()
	if flying then
		flying = false
		if flightConnection then flightConnection:Disconnect() flightConnection = nil end
		bodyVelocity = nil
		bodyGyro = nil
	end
	if spinning then
		spinning = false
		spinGyro = nil
	end
end))

---------------------------------------------------------------------
-- TP / VIEW / SPIN
---------------------------------------------------------------------
local function tpTo(name)
	for _, p in pairs(Players:GetPlayers()) do
		if p.Name:lower():find(name:lower()) and p ~= LP then
			if p.Character and p.Character:FindFirstChild("HumanoidRootPart") then
				if LP.Character and LP.Character:FindFirstChild("HumanoidRootPart") then
					LP.Character.HumanoidRootPart.CFrame = p.Character.HumanoidRootPart.CFrame * CFrame.new(0, 0, 3)
					return p.Name
				end
			end
		end
	end
end

local function tpTool()
	if LP.Backpack:FindFirstChild("TP Tool") or (LP.Character and LP.Character:FindFirstChild("TP Tool")) then
		notify("TP Tool já existe!")
		return
	end
	local tool = Instance.new("Tool", LP.Backpack)
	tool.Name = "TP Tool"
	tool.RequiresHandle = false
	tool.Activated:Connect(function()
		local mouse = LP:GetMouse()
		if mouse.Target and LP.Character and LP.Character:FindFirstChild("HumanoidRootPart") then
			LP.Character.HumanoidRootPart.CFrame = CFrame.new(mouse.Hit.Position + Vector3.new(0, 3, 0))
		end
	end)
end

local function view(name)
	for _, p in pairs(Players:GetPlayers()) do
		if p.Name:lower():find(name:lower()) and p.Character and p.Character:FindFirstChild("Humanoid") then
			workspace.CurrentCamera.CameraSubject = p.Character.Humanoid
			return p.Name
		end
	end
end

local function unview()
	if LP.Character and LP.Character:FindFirstChild("Humanoid") then
		workspace.CurrentCamera.CameraSubject = LP.Character.Humanoid
	end
end

local function startSpin()
	if spinning then return end
	local char = LP.Character
	if not char or not char:FindFirstChild("HumanoidRootPart") then return end
	spinning = true
	local hrp = char.HumanoidRootPart
	if hrp:FindFirstChild("SpinVelocity") then hrp.SpinVelocity:Destroy() end
	spinGyro = Instance.new("BodyAngularVelocity", hrp)
	spinGyro.Name = "SpinVelocity"
	spinGyro.AngularVelocity = Vector3.new(0, math.rad(spinSpeed) * 60, 0)
	spinGyro.MaxTorque = Vector3.new(0, math.huge, 0)
	spinGyro.P = 1e6
end

local function stopSpin()
	if not spinning then return end
	spinning = false
	if spinGyro then spinGyro:Destroy() spinGyro = nil end
end

local function updateSpinSpeed()
	if spinning and spinGyro then
		spinGyro.AngularVelocity = Vector3.new(0, math.rad(spinSpeed) * 60, 0)
	end
end

---------------------------------------------------------------------
-- NOCLIP / ANTISIT / etc
---------------------------------------------------------------------
local noclipEnabled = false
local noclipConn = nil
local noclipOriginal = {}

local function enableNoclip()
	if noclipConn then noclipConn:Disconnect() noclipConn = nil end
	noclipEnabled = true
	noclipOriginal = {}
	local char = LP.Character
	if char then
		for _, p in pairs(char:GetDescendants()) do
			if p:IsA("BasePart") then
				noclipOriginal[p] = p.CanCollide
				p.CanCollide = false
			end
		end
	end
	noclipConn = RunService.Stepped:Connect(function()
		local c = LP.Character
		if not c then return end
		for _, p in pairs(c:GetDescendants()) do
			if p:IsA("BasePart") then
				if noclipOriginal[p] == nil then noclipOriginal[p] = p.CanCollide end
				p.CanCollide = false
			end
		end
	end)
end

local function disableNoclip()
	noclipEnabled = false
	if noclipConn then noclipConn:Disconnect() noclipConn = nil end
	local char = LP.Character
	if char then
		for _, p in pairs(char:GetDescendants()) do
			if p:IsA("BasePart") then
				local original = noclipOriginal[p]
				if original ~= nil then
					p.CanCollide = original
				else
					p.CanCollide = true
				end
			end
		end
	end
	noclipOriginal = {}
end

local antisitEnabled = false
local antisitConns = {}
local antisitCharConn = nil

local function antisitClear()
	for _, c in ipairs(antisitConns) do c:Disconnect() end
	table.clear(antisitConns)
end

local function antisitUnseat(hum)
	local seat = hum.SeatPart
	if seat then
		local weld = seat:FindFirstChild("SeatWeld")
		if weld then weld:Destroy() end
	end
	hum.Sit = false
	hum:ChangeState(Enum.HumanoidStateType.Jumping)
end

local function antisitApply(hum)
	antisitClear()
	hum:SetStateEnabled(Enum.HumanoidStateType.Seated, false)
	hum.Sit = false
	table.insert(antisitConns, hum:GetPropertyChangedSignal("Sit"):Connect(function()
		if antisitEnabled and hum.Sit then antisitUnseat(hum) end
	end))
	table.insert(antisitConns, hum.Seated:Connect(function(active)
		if antisitEnabled and active then antisitUnseat(hum) end
	end))
	table.insert(antisitConns, hum:GetPropertyChangedSignal("SeatPart"):Connect(function()
		if antisitEnabled and hum.SeatPart then antisitUnseat(hum) end
	end))
end

local function setAntisit(state)
	antisitEnabled = state
	antisitClear()
	local char = LP.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if hum then
		if state then
			antisitApply(hum)
		else
			hum:SetStateEnabled(Enum.HumanoidStateType.Seated, true)
		end
	end
	if state and not antisitCharConn then
		antisitCharConn = LP.CharacterAdded:Connect(function(c)
			local h = c:WaitForChild("Humanoid", 10)
			if h and antisitEnabled then antisitApply(h) end
		end)
	elseif not state and antisitCharConn then
		antisitCharConn:Disconnect()
		antisitCharConn = nil
	end
end

local infjumpConn = nil
local function setInfjump(state)
	if state then
		if infjumpConn then return end
		infjumpConn = UserInputService.JumpRequest:Connect(function()
			local char = LP.Character
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			if hum then hum:ChangeState(Enum.HumanoidStateType.Jumping) end
		end)
	elseif infjumpConn then
		infjumpConn:Disconnect()
		infjumpConn = nil
	end
end

local defaultFov = nil
local function setFov(n)
	local cam = workspace.CurrentCamera
	if not cam then return end
	if not defaultFov then defaultFov = cam.FieldOfView end
	cam.FieldOfView = n
end
local function resetFov()
	local cam = workspace.CurrentCamera
	if cam and defaultFov then cam.FieldOfView = defaultFov end
	defaultFov = nil
end

local defaultGravity = nil
local function setGravity(n)
	if not defaultGravity then defaultGravity = workspace.Gravity end
	workspace.Gravity = n
end
local function resetGravity()
	if defaultGravity then
		workspace.Gravity = defaultGravity
		defaultGravity = nil
	end
end

local fbConn = nil
local fbSaved = nil
local function fullbrightOn()
	if fbConn then return end
	fbSaved = {
		Brightness = Lighting.Brightness,
		ClockTime = Lighting.ClockTime,
		FogEnd = Lighting.FogEnd,
		GlobalShadows = Lighting.GlobalShadows,
		Ambient = Lighting.Ambient,
		OutdoorAmbient = Lighting.OutdoorAmbient,
	}
	fbConn = RunService.RenderStepped:Connect(function()
		Lighting.Brightness = 2
		Lighting.ClockTime = 14
		Lighting.FogEnd = 100000
		Lighting.GlobalShadows = false
		Lighting.Ambient = Color3.fromRGB(178, 178, 178)
		Lighting.OutdoorAmbient = Color3.fromRGB(178, 178, 178)
	end)
end
local function fullbrightOff()
	if fbConn then fbConn:Disconnect() fbConn = nil end
	if fbSaved then
		for k, v in pairs(fbSaved) do
			pcall(function() Lighting[k] = v end)
		end
		fbSaved = nil
	end
end

local afkConn = nil
local function setAntiAfk(state)
	if state then
		if afkConn then return end
		afkConn = LP.Idled:Connect(function()
			pcall(function()
				local vu = game:GetService("VirtualUser")
				vu:CaptureController()
				vu:ClickButton2(Vector2.new(0, 0))
			end)
		end)
	elseif afkConn then
		afkConn:Disconnect()
		afkConn = nil
	end
end

---------------------------------------------------------------------
-- REJOIN / RESET / FREECAM
---------------------------------------------------------------------
local function rejoin()
	TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, LP)
end

local function resetChar()
	local char = LP.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if hum then
		pcall(function() hum:ChangeState(Enum.HumanoidStateType.Dead) end)
	end
end

local fc = nil
local function freecamOff()
	if not fc then return end
	local f = fc
	fc = nil
	if f.renderConn then f.renderConn:Disconnect() end
	if f.inputConn then f.inputConn:Disconnect() end
	local cam = workspace.CurrentCamera
	local char = LP.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if hrp then hrp.Anchored = f.wasAnchored end
	if cam then
		cam.CameraType = f.camType or Enum.CameraType.Custom
		if hum then cam.CameraSubject = hum end
	end
end

local function freecamOn(speed)
	if fc then freecamOff() end
	local cam = workspace.CurrentCamera
	local char = LP.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not cam or not hrp or not hum then
		notify("FREECAM: personagem não encontrado")
		return false
	end
	local rx, ry = cam.CFrame:ToOrientation()
	local f = {
		speed = speed or 60,
		wasAnchored = hrp.Anchored,
		camType = cam.CameraType,
		pitch = rx,
		yaw = ry,
		pos = cam.CFrame.Position,
	}
	fc = f
	hrp.Anchored = true
	cam.CameraType = Enum.CameraType.Scriptable
	f.inputConn = UserInputService.InputChanged:Connect(function(input, gp)
		if gp then return end
		local t = input.UserInputType
		local look = false
		if t == Enum.UserInputType.MouseMovement then
			look = UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton2)
		elseif t == Enum.UserInputType.Touch then
			look = true
		end
		if look then
			f.yaw = f.yaw - input.Delta.X * 0.005
			f.pitch = math.clamp(f.pitch - input.Delta.Y * 0.005, -1.4, 1.4)
		end
	end)
	f.renderConn = RunService.RenderStepped:Connect(function(dt)
		local c = LP.Character
		local h = c and c:FindFirstChildOfClass("Humanoid")
		local r = c and c:FindFirstChild("HumanoidRootPart")
		local cm = workspace.CurrentCamera
		if not h or not r or not cm then
			freecamOff()
			return
		end
		local rot = CFrame.Angles(0, f.yaw, 0) * CFrame.Angles(f.pitch, 0, 0)
		local move = Vector3.new(0, 0, 0)
		if not UserInputService:GetFocusedTextBox() then
			if UserInputService:IsKeyDown(Enum.KeyCode.W) then move = move + rot.LookVector end
			if UserInputService:IsKeyDown(Enum.KeyCode.S) then move = move - rot.LookVector end
			if UserInputService:IsKeyDown(Enum.KeyCode.D) then move = move + rot.RightVector end
			if UserInputService:IsKeyDown(Enum.KeyCode.A) then move = move - rot.RightVector end
			if UserInputService:IsKeyDown(Enum.KeyCode.E) then move = move + Vector3.new(0, 1, 0) end
			if UserInputService:IsKeyDown(Enum.KeyCode.Q) then move = move - Vector3.new(0, 1, 0) end
		end
		local md = h.MoveDirection
		if md.Magnitude > 0 then
			local flatLook = Vector3.new(rot.LookVector.X, 0, rot.LookVector.Z)
			if flatLook.Magnitude > 0.001 then flatLook = flatLook.Unit end
			local flatRight = Vector3.new(rot.RightVector.X, 0, rot.RightVector.Z)
			if flatRight.Magnitude > 0.001 then flatRight = flatRight.Unit end
			move = move + rot.LookVector * md:Dot(flatLook) + rot.RightVector * md:Dot(flatRight)
		end
		local sp = f.speed
		if UserInputService:IsKeyDown(Enum.KeyCode.LeftShift) then sp = sp * 3 end
		if move.Magnitude > 0 then
			f.pos = f.pos + move * sp * dt
		end
		cm.CameraType = Enum.CameraType.Scriptable
		cm.CFrame = CFrame.new(f.pos) * rot
	end)
	return true
end

track2(LP.CharacterAdded:Connect(function(char)
	local hum = char:WaitForChild("Humanoid", 10)
	if hum and persistEnabled then
		hum.WalkSpeed = savedSpeed
		hum.JumpPower = savedJump
	end
	if noclipEnabled and not killed then
		wait(0.2)
		enableNoclip()
	end
end))

---------------------------------------------------------------------
-- PAINEL DE COMANDOS
---------------------------------------------------------------------
local function showCommandsPanel()
	if screenGui:FindFirstChild("CommandsPanel") then
		screenGui.CommandsPanel:Destroy()
		return
	end

	local PW, PH = 300, 380
	local RADIUS = 14
	local panel = Instance.new("Frame")
	panel.Name = "CommandsPanel"
	panel.Size = UDim2.new(0, PW, 0, PH)
	panel.Position = UDim2.new(0.5, -PW / 2, 0.5, -PH / 2)
	panel.BackgroundColor3 = Color3.fromRGB(8, 8, 12)
	panel.BorderSizePixel = 0
	panel.ZIndex = 150
	panel.Parent = screenGui
	Instance.new("UICorner", panel).CornerRadius = UDim.new(0, RADIUS)

	local stroke = Instance.new("UIStroke", panel)
	stroke.Color = Color3.fromRGB(210, 45, 55)
	stroke.Thickness = 1.6
	stroke.Transparency = 0.2

	----------------------------------------------------------------
	-- PAPEL DE PAREDE (chuva de 0 e 1 em vermelho, igual o estilo do hub)
	-- CanvasGroup + UICorner: tudo fica cortado na curva da borda
	----------------------------------------------------------------
	local wallpaper = Instance.new("CanvasGroup")
	wallpaper.Name = "Wallpaper"
	wallpaper.Size = UDim2.new(1, 0, 1, 0)
	wallpaper.BackgroundColor3 = Color3.fromRGB(8, 8, 12)
	wallpaper.BorderSizePixel = 0
	wallpaper.ZIndex = 150
	wallpaper.Parent = panel
	Instance.new("UICorner", wallpaper).CornerRadius = UDim.new(0, RADIUS)

	local baseGrad = Instance.new("UIGradient", wallpaper)
	baseGrad.Rotation = 125
	baseGrad.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(20, 8, 14)),
		ColorSequenceKeypoint.new(0.5, Color3.fromRGB(9, 8, 13)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(26, 8, 14)),
	})

	local COLS = 11
	local LINES = 22
	local LINE_H = 13
	local colH = LINES * LINE_H
	local function randDigits()
		local t = {}
		for i = 1, LINES do
			t[i] = randBit()
		end
		return table.concat(t, "\n")
	end

	local cols = {}
	local colStep = (PW - 34) / (COLS - 1)
	for i = 1, COLS do
		local l = Instance.new("TextLabel")
		l.BackgroundTransparency = 1
		l.Size = UDim2.new(0, 14, 0, colH)
		l.Font = Enum.Font.Code
		l.TextSize = 12
		l.TextYAlignment = Enum.TextYAlignment.Top
		l.Text = randDigits()
		l.TextColor3 = (i % 3 == 0) and Color3.fromRGB(235, 70, 80) or Color3.fromRGB(150, 25, 40)
		l.TextTransparency = (i % 3 == 0) and 0.72 or 0.78
		l.ZIndex = 151
		l.Parent = wallpaper

		local fade = Instance.new("UIGradient", l)
		fade.Rotation = 90
		fade.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.3, 0),
			NumberSequenceKeypoint.new(0.7, 0),
			NumberSequenceKeypoint.new(1, 1),
		})

		cols[i] = {
			label = l,
			x = 10 + (i - 1) * colStep,
			h = colH,
			speed = math.random(16, 40),
			off = math.random() * (PH + colH),
			nextFlick = os.clock() + math.random() * 0.6,
		}
	end

	-- brilho vermelho no rodapé
	local glow = Instance.new("Frame", wallpaper)
	glow.Size = UDim2.new(1, 0, 0, 130)
	glow.Position = UDim2.new(0, 0, 1, -130)
	glow.BackgroundColor3 = Color3.fromRGB(210, 35, 55)
	glow.BackgroundTransparency = 0
	glow.BorderSizePixel = 0
	glow.ZIndex = 152
	local glowGrad = Instance.new("UIGradient", glow)
	glowGrad.Rotation = 90
	glowGrad.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(1, 0.86),
	})

	-- brilho que desliza
	local shine = Instance.new("Frame", wallpaper)
	shine.Size = UDim2.new(0.5, 0, 1.4, 0)
	shine.Position = UDim2.new(-0.5, 0, -0.2, 0)
	shine.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	shine.BackgroundTransparency = 0.9
	shine.BorderSizePixel = 0
	shine.Rotation = 18
	shine.ZIndex = 153
	local shineGrad = Instance.new("UIGradient", shine)
	shineGrad.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.45, 0.55),
		NumberSequenceKeypoint.new(0.55, 0.55),
		NumberSequenceKeypoint.new(1, 1),
	})

	local animT0 = os.clock()
	local animConn
	animConn = RunService.RenderStepped:Connect(function()
		if not panel.Parent then
			animConn:Disconnect()
			return
		end
		local now = os.clock()
		local t = now - animT0
		for _, cd in ipairs(cols) do
			local y = ((t * cd.speed + cd.off) % (PH + cd.h)) - cd.h
			cd.label.Position = UDim2.new(0, cd.x, 0, y)
			if now >= cd.nextFlick then
				cd.nextFlick = now + 0.25 + math.random() * 0.6
				cd.label.Text = randDigits()
			end
		end
		shine.Position = UDim2.new(-0.5 + ((t * 0.08) % 1.6), 0, -0.2, 0)
		baseGrad.Rotation = 125 + math.sin(t * 0.15) * 12
	end)
	panel.Destroying:Connect(function()
		if animConn then animConn:Disconnect() end
	end)

	----------------------------------------------------------------
	-- HEADER
	----------------------------------------------------------------
	local header = Instance.new("Frame", panel)
	header.Size = UDim2.new(1, 0, 0, 46)
	header.BackgroundColor3 = Color3.fromRGB(12, 10, 18)
	header.BackgroundTransparency = 0.15
	header.BorderSizePixel = 0
	header.ZIndex = 155
	Instance.new("UICorner", header).CornerRadius = UDim.new(0, RADIUS)

	local headerBottom = Instance.new("Frame", header)
	headerBottom.Size = UDim2.new(1, 0, 0, 16)
	headerBottom.Position = UDim2.new(0, 0, 1, -16)
	headerBottom.BackgroundColor3 = Color3.fromRGB(12, 10, 18)
	headerBottom.BackgroundTransparency = 0.15
	headerBottom.BorderSizePixel = 0
	headerBottom.ZIndex = 155

	-- barrinha afastada da borda (não encosta mais na linha vermelha)
	local accent = Instance.new("Frame", header)
	accent.Size = UDim2.new(0, 3, 1, -20)
	accent.Position = UDim2.new(0, 9, 0, 10)
	accent.BackgroundColor3 = Color3.fromRGB(230, 55, 65)
	accent.BorderSizePixel = 0
	accent.ZIndex = 156
	Instance.new("UICorner", accent).CornerRadius = UDim.new(0, 2)

	local titleLbl = Instance.new("TextLabel", header)
	titleLbl.Size = UDim2.new(1, -60, 0, 20)
	titleLbl.Position = UDim2.new(0, 20, 0, 5)
	titleLbl.BackgroundTransparency = 1
	titleLbl.Text = "⚡  COMANDOS"
	titleLbl.TextColor3 = Color3.fromRGB(250, 248, 255)
	titleLbl.Font = Enum.Font.GothamBold
	titleLbl.TextSize = 14
	titleLbl.TextXAlignment = Enum.TextXAlignment.Left
	titleLbl.ZIndex = 156

	local subLbl = Instance.new("TextLabel", header)
	subLbl.Size = UDim2.new(1, -60, 0, 14)
	subLbl.Position = UDim2.new(0, 20, 0, 26)
	subLbl.BackgroundTransparency = 1
	subLbl.Text = "ITZNPC Hub  ·  ;prefix"
	subLbl.TextColor3 = Color3.fromRGB(150, 145, 165)
	subLbl.Font = Enum.Font.Gotham
	subLbl.TextSize = 11
	subLbl.TextXAlignment = Enum.TextXAlignment.Left
	subLbl.ZIndex = 156

	-- "X" normal (o ✕ não existe na fonte e aparecia como retângulo vazio)
	local closeBtn = Instance.new("TextButton", header)
	closeBtn.Size = UDim2.new(0, 26, 0, 26)
	closeBtn.Position = UDim2.new(1, -32, 0.5, -13)
	closeBtn.BackgroundColor3 = Color3.fromRGB(45, 18, 24)
	closeBtn.Text = "X"
	closeBtn.TextColor3 = Color3.fromRGB(255, 120, 130)
	closeBtn.Font = Enum.Font.GothamBold
	closeBtn.TextSize = 13
	closeBtn.BorderSizePixel = 0
	closeBtn.ZIndex = 156
	Instance.new("UICorner", closeBtn).CornerRadius = UDim.new(0, 7)
	closeBtn.MouseButton1Click:Connect(function()
		panel:Destroy()
	end)

	local divider = Instance.new("Frame", panel)
	divider.Size = UDim2.new(1, -20, 0, 1)
	divider.Position = UDim2.new(0, 10, 0, 46)
	divider.BackgroundColor3 = Color3.fromRGB(80, 35, 45)
	divider.BackgroundTransparency = 0.35
	divider.BorderSizePixel = 0
	divider.ZIndex = 156

	----------------------------------------------------------------
	-- LISTA (agora separada por seções)
	----------------------------------------------------------------
	local scroll = Instance.new("ScrollingFrame", panel)
	scroll.Size = UDim2.new(1, -10, 1, -56)
	scroll.Position = UDim2.new(0, 5, 0, 50)
	scroll.BackgroundTransparency = 1
	scroll.BorderSizePixel = 0
	scroll.ScrollBarThickness = 3
	scroll.ScrollBarImageColor3 = Color3.fromRGB(200, 55, 65)
	scroll.ZIndex = 155
	scroll.CanvasSize = UDim2.new(0, 0, 0, 0)
	scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y

	local listLayout = Instance.new("UIListLayout", scroll)
	listLayout.Padding = UDim.new(0, 3)
	listLayout.SortOrder = Enum.SortOrder.LayoutOrder

	local listPad = Instance.new("UIPadding", scroll)
	listPad.PaddingTop = UDim.new(0, 4)
	listPad.PaddingBottom = UDim.new(0, 10)
	listPad.PaddingLeft = UDim.new(0, 2)
	listPad.PaddingRight = UDim.new(0, 4)

	local groups = {
		{name = "HUB", items = {
			{cmd = ";title",                      desc = "Título de identificação ON/OFF"},
			{cmd = ";emotes",                     desc = "Vexro Emotes (parceria)"},
			{cmd = ";credits / ;info",            desc = "Créditos PT / EN"},
			{cmd = ";cmds / ;help",               desc = "Abre / fecha este painel"},
		}},
		{name = "MOVIMENTO", items = {
			{cmd = ";fly [vel]",                  desc = "Fly · ajusta velocidade"},
			{cmd = ";unfly",                      desc = "Desliga o fly"},
			{cmd = ";speed [n]",                  desc = "WalkSpeed"},
			{cmd = ";jp [n]",                     desc = "JumpPower"},
			{cmd = ";persist / ;unpersist",       desc = "Mantém speed/pulo no respawn"},
			{cmd = ";noclip / ;clip",             desc = "Atravessar paredes"},
			{cmd = ";antisit / ;normalsit",       desc = "Bloqueia sentar"},
			{cmd = ";infjump / ;uninfjump",       desc = "Pulo infinito"},
			{cmd = ";gravity [n]",                desc = "Gravidade (vazio = reset)"},
			{cmd = ";sit",                        desc = "Sentar / levantar"},
			{cmd = ";spin [vel]",                 desc = "Giro livre"},
			{cmd = ";unspin",                     desc = "Para o giro"},
		}},
		{name = "VISUAL", items = {
			{cmd = ";fov [n]",                    desc = "FOV (vazio = reset)"},
			{cmd = ";fullbright / ;unfullbright", desc = "Mapa sempre claro"},
			{cmd = ";freecam [vel] / ;unfreecam",  desc = "Câmera livre WASD+QE"},
			{cmd = ";esp",                        desc = "ESP nome + distância"},
		}},
		{name = "PLAYERS", items = {
			{cmd = ";to [player]",                desc = "TP até um player"},
			{cmd = ";tptool",                     desc = "Ferramenta de TP"},
			{cmd = ";view [player]",              desc = "Ver câmera de alguém"},
			{cmd = ";unview",                     desc = "Volta a câmera"},
		}},
		{name = "SISTEMA", items = {
			{cmd = ";antiafk / ;unantiafk",       desc = "Anti-AFK"},
			{cmd = ";rejoin",                     desc = "Reentra no server"},
			{cmd = ";reset",                      desc = "Reseta o personagem"},
			{cmd = ";killgui",                    desc = "Fecha e desliga tudo"},
			{cmd = ";exit",                       desc = "Sai do jogo"},
		}},
	}

	local order = 0
	for _, g in ipairs(groups) do
		order = order + 1
		local sec = Instance.new("Frame")
		sec.Size = UDim2.new(1, 0, 0, 22)
		sec.BackgroundTransparency = 1
		sec.BorderSizePixel = 0
		sec.ZIndex = 156
		sec.LayoutOrder = order
		sec.Parent = scroll

		local sl = Instance.new("TextLabel", sec)
		sl.Size = UDim2.new(1, -8, 0, 18)
		sl.Position = UDim2.new(0, 8, 0, 0)
		sl.BackgroundTransparency = 1
		sl.Text = g.name
		sl.TextColor3 = Color3.fromRGB(255, 95, 105)
		sl.Font = Enum.Font.GothamBold
		sl.TextSize = 11
		sl.TextXAlignment = Enum.TextXAlignment.Left
		sl.ZIndex = 157

		local sline = Instance.new("Frame", sec)
		sline.Size = UDim2.new(1, -16, 0, 1)
		sline.Position = UDim2.new(0, 8, 1, -3)
		sline.BackgroundColor3 = Color3.fromRGB(210, 55, 70)
		sline.BackgroundTransparency = 0.6
		sline.BorderSizePixel = 0
		sline.ZIndex = 157

		for _, c in ipairs(g.items) do
			order = order + 1
			local fr = Instance.new("Frame")
			fr.Size = UDim2.new(1, 0, 0, 36)
			fr.BackgroundColor3 = Color3.fromRGB(16, 14, 24)
			fr.BackgroundTransparency = 0.18
			fr.BorderSizePixel = 0
			fr.ZIndex = 156
			fr.LayoutOrder = order
			fr.Parent = scroll
			Instance.new("UICorner", fr).CornerRadius = UDim.new(0, 8)

			local side = Instance.new("Frame", fr)
			side.Size = UDim2.new(0, 2, 1, -8)
			side.Position = UDim2.new(0, 5, 0, 4)
			side.BackgroundColor3 = Color3.fromRGB(210, 55, 70)
			side.BackgroundTransparency = 0.25
			side.BorderSizePixel = 0
			side.ZIndex = 157
			Instance.new("UICorner", side).CornerRadius = UDim.new(0, 2)

			local cl = Instance.new("TextLabel", fr)
			cl.Size = UDim2.new(1, -18, 0, 16)
			cl.Position = UDim2.new(0, 12, 0, 2)
			cl.BackgroundTransparency = 1
			cl.Text = c.cmd
			cl.TextColor3 = Color3.fromRGB(255, 140, 150)
			cl.Font = Enum.Font.GothamBold
			cl.TextSize = 12
			cl.TextXAlignment = Enum.TextXAlignment.Left
			cl.TextTruncate = Enum.TextTruncate.AtEnd
			cl.ZIndex = 157

			local dl = Instance.new("TextLabel", fr)
			dl.Size = UDim2.new(1, -18, 0, 14)
			dl.Position = UDim2.new(0, 12, 0, 18)
			dl.BackgroundTransparency = 1
			dl.Text = c.desc
			dl.TextColor3 = Color3.fromRGB(155, 152, 170)
			dl.Font = Enum.Font.Gotham
			dl.TextSize = 10
			dl.TextXAlignment = Enum.TextXAlignment.Left
			dl.TextTruncate = Enum.TextTruncate.AtEnd
			dl.ZIndex = 157
		end
	end

	-- arrastar
	local dragging3, dragStart3, startPos3
	header.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			dragging3 = true
			dragStart3 = i.Position
			startPos3 = panel.Position
		end
	end)
	header.InputChanged:Connect(function(i)
		if dragging3 and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
			local d = i.Position - dragStart3
			panel.Position = UDim2.new(startPos3.X.Scale, startPos3.X.Offset + d.X, startPos3.Y.Scale, startPos3.Y.Offset + d.Y)
		end
	end)
	header.InputEnded:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			dragging3 = false
		end
	end)
end

---------------------------------------------------------------------
-- KILLGUI
---------------------------------------------------------------------
local function killGui()
	if killed then return end
	killed = true
	pcall(stopFlying)
	pcall(stopSpin)
	pcall(disableESP)
	pcall(disableNoclip)
	pcall(function() setAntisit(false) end)
	pcall(function() setInfjump(false) end)
	pcall(resetFov)
	pcall(resetGravity)
	pcall(fullbrightOff)
	pcall(function() setAntiAfk(false) end)
	pcall(freecamOff)
	pcall(unview)
	pcall(function()
		local t = LP.Backpack:FindFirstChild("TP Tool")
		if t then t:Destroy() end
		local c = LP.Character and LP.Character:FindFirstChild("TP Tool")
		if c then c:Destroy() end
	end)
	persistEnabled = false
	for _, c in ipairs(conns) do
		pcall(function() c:Disconnect() end)
	end
	table.clear(conns)
	pcall(function() screenGui:Destroy() end)
	pcall(deactivate)
end

---------------------------------------------------------------------
-- SISTEMA DE COMANDOS
---------------------------------------------------------------------
local prefix = ";"

track2(LP.Chatted:Connect(function(msg)
	if killed then return end
	if msg:sub(1, 1) ~= prefix then return end

	local args = {}
	for w in msg:sub(2):gmatch("%S+") do
		table.insert(args, w)
	end
	if not args[1] then return end
	local cmd = args[1]:lower()

	if cmd == "title" then
		if os.clock() < titleCooldown then
			return
		end
		if active then
			deactivate()
			notify("TITLE OFF")
		else
			activate()
			notify("TITLE ON  (identificação ativa)")
		end

	elseif cmd == "fly" then
		local s = tonumber(args[2])
		if s then flySpeed = s end
		if flying then
			notify("FLY  vel: " .. flySpeed)
		else
			startFlying()
			notify("FLY ON  vel: " .. flySpeed)
		end

	elseif cmd == "unfly" then
		stopFlying()
		notify("FLY OFF")

	elseif cmd == "speed" or cmd == "ws" then
		local s = tonumber(args[2])
		if s and LP.Character and LP.Character:FindFirstChild("Humanoid") then
			LP.Character.Humanoid.WalkSpeed = s
			savedSpeed = s
			notify("SPEED  " .. s)
		end

	elseif cmd == "jp" or cmd == "jumppower" then
		local j = tonumber(args[2])
		if j and LP.Character and LP.Character:FindFirstChild("Humanoid") then
			LP.Character.Humanoid.JumpPower = j
			savedJump = j
			notify("JUMP  " .. j)
		end

	elseif cmd == "sit" then
		if LP.Character and LP.Character:FindFirstChild("Humanoid") then
			local hum = LP.Character.Humanoid
			hum.Sit = not hum.Sit
			notify(hum.Sit and "SENTOU" or "LEVANTOU")
		end

	elseif cmd == "spin" then
		local s = tonumber(args[2])
		if s then
			spinSpeed = s
			updateSpinSpeed()
		end
		if not spinning then
			startSpin()
			notify("SPIN ON  vel: " .. spinSpeed)
		else
			notify("SPIN  vel: " .. spinSpeed)
		end

	elseif cmd == "unspin" then
		stopSpin()
		notify("SPIN OFF")

	elseif cmd == "to" then
		if args[2] then
			local n = tpTo(args[2])
			notify(n and ("TP -> " .. n) or "TP: não encontrado")
		end

	elseif cmd == "tptool" then
		tpTool()
		notify("TP Tool ativada")

	elseif cmd == "view" then
		if args[2] then
			local n = view(args[2])
			notify(n and ("VIEW -> " .. n) or "VIEW: não encontrado")
		end

	elseif cmd == "unview" then
		unview()
		notify("UNVIEW")

	elseif cmd == "esp" then
		if espEnabled then
			disableESP()
			notify("ESP OFF")
		else
			enableESP()
			notify("ESP ON  nome + distância")
		end

	elseif cmd == "persist" then
		persistEnabled = true
		notify("PERSIST ON  speed e pulo mantidos")

	elseif cmd == "unpersist" then
		persistEnabled = false
		notify("PERSIST OFF")

	elseif cmd == "noclip" then
		enableNoclip()
		notify("NOCLIP ON")

	elseif cmd == "clip" or cmd == "unnoclip" then
		disableNoclip()
		notify("NOCLIP OFF")

	elseif cmd == "antisit" then
		setAntisit(true)
		notify("ANTISIT ON")

	elseif cmd == "normalsit" then
		setAntisit(false)
		notify("ANTISIT OFF")

	elseif cmd == "infjump" then
		setInfjump(true)
		notify("INFJUMP ON")

	elseif cmd == "uninfjump" then
		setInfjump(false)
		notify("INFJUMP OFF")

	elseif cmd == "fov" then
		local n = tonumber(args[2])
		if n then
			n = math.clamp(n, 1, 120)
			setFov(n)
			notify("FOV  " .. n)
		else
			resetFov()
			notify("FOV resetado")
		end

	elseif cmd == "gravity" then
		local n = tonumber(args[2])
		if n then
			setGravity(math.max(n, 0))
			notify("GRAVITY  " .. n)
		else
			resetGravity()
			notify("GRAVITY resetada")
		end

	elseif cmd == "ungravity" then
		resetGravity()
		notify("GRAVITY resetada")

	elseif cmd == "fullbright" then
		fullbrightOn()
		notify("FULLBRIGHT ON")

	elseif cmd == "unfullbright" then
		fullbrightOff()
		notify("FULLBRIGHT OFF")

	elseif cmd == "antiafk" then
		setAntiAfk(true)
		notify("ANTIAFK ON")

	elseif cmd == "unantiafk" then
		setAntiAfk(false)
		notify("ANTIAFK OFF")

	elseif cmd == "freecam" then
		if freecamOn(tonumber(args[2])) then
			notify("FREECAM ON  WASD+QE ou analógico")
		end

	elseif cmd == "unfreecam" then
		freecamOff()
		notify("FREECAM OFF")

	elseif cmd == "rejoin" or cmd == "rj" then
		notify("REJOIN: reconectando...")
		rejoin()

	elseif cmd == "reset" or cmd == "re" then
		resetChar()

	elseif cmd == "credits" or cmd == "info" then
		showCreditsPanel()

	elseif cmd == "emotes" then
		notify("Carregando Vexro Emotes...")
		task.spawn(function()
			local ok, err = pcall(function()
				loadstring(game:HttpGet("https://vexroscripts.com.tr/vexroemotes.luau"))()
			end)
			if ok then
				notify("Vexro Emotes carregado!")
			else
				notify("Erro ao carregar emotes")
				warn("[Admin Hub] Emotes error:", err)
			end
		end)

	elseif cmd == "exit" then
		LP:Kick("Saindo via ;exit")

	elseif cmd == "killgui" then
		killGui()

	elseif cmd == "cmds" or cmd == "help" then
		showCommandsPanel()
	end
end))

---------------------------------------------------------------------
-- LIMPEZA E INÍCIO
---------------------------------------------------------------------
env.__ADMIN_SUDITO_CLEANUP = function()
	active = false
	pcall(Fly.stop)
	if frozenNow then pcall(setFrozen, false) end
	alive = false
	for _, c in ipairs(connections) do
		pcall(function() c:Disconnect() end)
	end
	if tagLoop then tagLoop:Disconnect() tagLoop = nil end
	for _, tag in pairs(tags) do
		destroyTag(tag)
	end
	pcall(killGui)
	env.__ADMIN_SUDITO_CLEANUP = nil
end

-- Título começa DESLIGADO – só por comando
playIntro()
wait(0.5)
notify("Admin Hub x Vexro  •  v1.4 + Title")
wait(0.85)
notify("Digite ;title para ativar a identificação")
wait(0.85)
notify("Digite ;cmds para ver todos os comandos")
print("[Admin Hub x Vexro + Title System] Ativo! (título desligado – use ;title)")
