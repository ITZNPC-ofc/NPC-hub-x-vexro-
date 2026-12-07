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

---------------------------------------------------------------------
-- FX KIT  (efeitos compartilhados do hub inteiro)
--   decode de texto, borda giratória, chuva de bits, glitch RGB,
--   ripple, rastro de dígitos e janela animada (abre / fecha)
---------------------------------------------------------------------
local FX = { windows = {} }
local fxTasks, fxConn = {}, nil

local function fxChars(s)
	local out = {}
	local ok = pcall(function()
		for _, cp in utf8.codes(s) do
			out[#out + 1] = utf8.char(cp)
		end
	end)
	if not ok then
		out = {}
		for i = 1, #s do
			out[i] = s:sub(i, i)
		end
	end
	return out
end

-- um único RenderStepped roda todos os efeitos (cada um devolve false pra sair)
function FX.add(fn)
	fxTasks[#fxTasks + 1] = fn
	if fxConn then return end
	fxConn = RunService.RenderStepped:Connect(function(dt)
		local now = os.clock()
		for i = #fxTasks, 1, -1 do
			local f = fxTasks[i]
			if f then
				local ok, keep = pcall(f, now, dt)
				if not ok or keep == false then
					table.remove(fxTasks, i)
				end
			end
		end
	end)
	track2(fxConn)
end

-- texto "decodifica" de 0 e 1 até virar o texto final
function FX.decode(label, final, dur, delay)
	local cs = fxChars(final)
	local n = #cs
	local t0 = os.clock() + (delay or 0)
	dur = dur or 0.6
	label.Text = ""
	FX.add(function(now)
		if not label.Parent then return false end
		local p = (now - t0) / dur
		if p < 0 then return end
		if p >= 1 then
			label.Text = final
			return false
		end
		local k = math.floor(p * n)
		local buf = {}
		for i = 1, n do
			local c = cs[i]
			if i <= k or c == " " then
				buf[i] = c
			else
				buf[i] = randBit()
			end
		end
		label.Text = table.concat(buf)
	end)
end

-- borda com brilho que gira (cometa vermelho/branco)
local BORDER_SEQ = ColorSequence.new({
	ColorSequenceKeypoint.new(0,    Color3.fromRGB(70, 8, 16)),
	ColorSequenceKeypoint.new(0.30, Color3.fromRGB(150, 20, 36)),
	ColorSequenceKeypoint.new(0.48, Color3.fromRGB(255, 70, 88)),
	ColorSequenceKeypoint.new(0.56, Color3.fromRGB(255, 235, 240)),
	ColorSequenceKeypoint.new(0.64, Color3.fromRGB(255, 70, 88)),
	ColorSequenceKeypoint.new(0.82, Color3.fromRGB(150, 20, 36)),
	ColorSequenceKeypoint.new(1,    Color3.fromRGB(70, 8, 16)),
})

function FX.spinStroke(stroke, speed)
	local g = Instance.new("UIGradient")
	g.Color = BORDER_SEQ
	g.Parent = stroke
	local base = math.random() * 360
	FX.add(function(now)
		if not g.Parent then return false end
		g.Rotation = (base + now * (speed or 80)) % 360
	end)
	return g
end

-- brilho metálico passando pelo texto
function FX.foil(label, speed)
	local g = Instance.new("UIGradient")
	g.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0,    Color3.fromRGB(235, 235, 245)),
		ColorSequenceKeypoint.new(0.42, Color3.fromRGB(235, 235, 245)),
		ColorSequenceKeypoint.new(0.50, Color3.fromRGB(255, 105, 120)),
		ColorSequenceKeypoint.new(0.58, Color3.fromRGB(235, 235, 245)),
		ColorSequenceKeypoint.new(1,    Color3.fromRGB(235, 235, 245)),
	})
	g.Parent = label
	FX.add(function(now)
		if not g.Parent then return false end
		g.Offset = Vector2.new((now * (speed or 0.35)) % 2 - 1, 0)
	end)
end

-- chuva de 0 e 1 (colunas caindo)
function FX.rain(parent, w, h, cols, z, o)
	o = o or {}
	local size = o.size or 12
	local lines = o.lines or 22
	local colH = lines * (size + 1)
	local pad = o.pad or 24
	local function digits()
		local t = {}
		for i = 1, lines do
			t[i] = randBit()
		end
		return table.concat(t, "\n")
	end
	local list = {}
	local step = (w - pad) / math.max(cols - 1, 1)
	for i = 1, cols do
		local l = Instance.new("TextLabel")
		l.BackgroundTransparency = 1
		l.Size = UDim2.new(0, size + 2, 0, colH)
		l.Font = Enum.Font.Code
		l.TextSize = size
		l.TextYAlignment = Enum.TextYAlignment.Top
		l.Text = digits()
		local hi = (i % 3 == 0)
		l.TextColor3 = hi and Color3.fromRGB(235, 70, 80) or Color3.fromRGB(150, 25, 40)
		l.TextTransparency = hi and (o.hiA or 0.72) or (o.loA or 0.8)
		l.ZIndex = z
		l.Parent = parent
		local fade = Instance.new("UIGradient")
		fade.Rotation = 90
		fade.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.3, 0),
			NumberSequenceKeypoint.new(0.7, 0),
			NumberSequenceKeypoint.new(1, 1),
		})
		fade.Parent = l
		list[i] = {
			label = l,
			x = pad / 2 + (i - 1) * step,
			speed = (o.vmin or 16) + math.random() * ((o.vmax or 40) - (o.vmin or 16)),
			off = math.random() * (h + colH),
			nextFlick = os.clock() + math.random() * 0.6,
		}
	end
	FX.add(function(now)
		if not parent.Parent then return false end
		for _, c in ipairs(list) do
			if c.label.Parent then
				local y = ((now * c.speed + c.off) % (h + colH)) - colH
				c.label.Position = UDim2.new(0, c.x, 0, y)
				if now >= c.nextFlick then
					c.nextFlick = now + 0.25 + math.random() * 0.6
					c.label.Text = digits()
				end
			end
		end
	end)
	return list
end

-- glitch RGB (vermelho / ciano) de tempos em tempos no texto
function FX.glitchText(main, final, minGap, maxGap)
	minGap = minGap or 2.5
	maxGap = maxGap or 6
	local function copy(color)
		local c = main:Clone()
		c.Name = main.Name .. "_fx"
		c.TextColor3 = color
		c.TextTransparency = 1
		c.ZIndex = main.ZIndex - 1
		c.Parent = main.Parent
		return c
	end
	local red = copy(Color3.fromRGB(255, 45, 75))
	local cyan = copy(Color3.fromRGB(0, 225, 255))
	local base = main.Position
	local cs = fxChars(final)
	local untilAt, nextAt = 0, os.clock() + 2 + math.random() * 2
	FX.add(function(now)
		if not main.Parent then
			red:Destroy()
			cyan:Destroy()
			return false
		end
		if now < untilAt then
			local dx = math.random(-3, 3)
			red.Position = UDim2.new(base.X.Scale, base.X.Offset - 2 + dx, base.Y.Scale, base.Y.Offset)
			cyan.Position = UDim2.new(base.X.Scale, base.X.Offset + 2 - dx, base.Y.Scale, base.Y.Offset + math.random(-1, 1))
			main.Position = UDim2.new(base.X.Scale, base.X.Offset + math.random(-2, 2), base.Y.Scale, base.Y.Offset)
			local buf = {}
			for i, c in ipairs(cs) do
				if c ~= " " and math.random() < 0.18 then
					buf[i] = randBit()
				else
					buf[i] = c
				end
			end
			local t = table.concat(buf)
			main.Text = t
			red.Text = t
			cyan.Text = t
			red.TextTransparency = 0.2
			cyan.TextTransparency = 0.2
		elseif untilAt ~= 0 then
			untilAt = 0
			main.Position = base
			red.Position = base
			cyan.Position = base
			main.Text = final
			red.Text = final
			cyan.Text = final
			red.TextTransparency = 1
			cyan.TextTransparency = 1
			nextAt = now + minGap + math.random() * (maxGap - minGap)
		elseif now >= nextAt then
			untilAt = now + 0.18
		end
	end)
end

-- onda que nasce no ponto do toque
function FX.ripple(host, x, y, z)
	local r = Instance.new("Frame")
	r.AnchorPoint = Vector2.new(0.5, 0.5)
	r.Position = UDim2.fromOffset(x, y)
	r.Size = UDim2.fromOffset(0, 0)
	r.BackgroundColor3 = Color3.fromRGB(255, 90, 100)
	r.BackgroundTransparency = 0.72
	r.BorderSizePixel = 0
	r.ZIndex = z or host.ZIndex
	Instance.new("UICorner", r).CornerRadius = UDim.new(1, 0)
	r.Parent = host
	TweenService:Create(r, TweenInfo.new(0.55, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {
		Size = UDim2.fromOffset(240, 240),
		BackgroundTransparency = 1,
	}):Play()
	task.delay(0.6, function()
		r:Destroy()
	end)
end

-- arrastar a janela pelo header (compensa o UIScale de ajuste de tela)
function FX.drag(win)
	local panel, handle, fit = win.panel, win.header, win.fit
	local dragging, startIn, startPos = false, nil, nil
	handle.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			startIn = i.Position
			startPos = panel.Position
			i.Changed:Connect(function()
				if i.UserInputState == Enum.UserInputState.End then
					dragging = false
				end
			end)
		end
	end)
	local c = UserInputService.InputChanged:Connect(function(i)
		if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
			local k = math.max(fit.Scale, 0.01)
			local dx = (i.Position.X - startIn.X) / k
			local dy = (i.Position.Y - startIn.Y) / k
			panel.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + dx, startPos.Y.Scale, startPos.Y.Offset + dy)
		end
	end)
	panel.Destroying:Connect(function()
		c:Disconnect()
	end)
end

-- brilho que segue o dedo + rastro de dígitos 0/1
function FX.pointer(win)
	local card, W, H, z = win.card, win.w, win.h, win.z
	local glows = {}
	for i, s in ipairs({ { 176, 0.955 }, { 116, 0.93 }, { 66, 0.9 } }) do
		local g = Instance.new("Frame")
		g.AnchorPoint = Vector2.new(0.5, 0.5)
		g.Size = UDim2.fromOffset(s[1], s[1])
		g.BackgroundColor3 = Color3.fromRGB(255, 50, 70)
		g.BackgroundTransparency = 1
		g.BorderSizePixel = 0
		g.ZIndex = z + 3
		g.Visible = false
		Instance.new("UICorner", g).CornerRadius = UDim.new(1, 0)
		g.Parent = card
		glows[i] = { frame = g, a = s[2] }
	end
	local active, lastDigit, alive = false, 0, 0

	local function rel()
		local m = UserInputService:GetMouseLocation()
		local ap, as = card.AbsolutePosition, card.AbsoluteSize
		local k = as.X / W
		if k <= 0 then k = 1 end
		return Vector2.new((m.X - ap.X) / k, (m.Y - ap.Y) / k)
	end
	local function inside(p)
		return p.X >= 0 and p.Y >= 0 and p.X <= W and p.Y <= H
	end
	local function place(p)
		for _, g in ipairs(glows) do
			g.frame.Position = UDim2.fromOffset(p.X, p.Y)
		end
	end
	local function show(on)
		for _, g in ipairs(glows) do
			if on then g.frame.Visible = true end
			TweenService:Create(g.frame, TweenInfo.new(on and 0.15 or 0.35, Enum.EasingStyle.Quad), {
				BackgroundTransparency = on and g.a or 1,
			}):Play()
		end
		if not on then
			task.delay(0.38, function()
				if not active then
					for _, g in ipairs(glows) do
						g.frame.Visible = false
					end
				end
			end)
		end
	end
	local function digit(p)
		local l = Instance.new("TextLabel")
		l.BackgroundTransparency = 1
		l.AnchorPoint = Vector2.new(0.5, 0.5)
		l.Size = UDim2.fromOffset(14, 14)
		local px = p.X + math.random(-10, 10)
		local py = p.Y + math.random(-6, 6)
		l.Position = UDim2.fromOffset(px, py)
		l.Font = Enum.Font.Code
		l.Text = randBit()
		l.TextSize = math.random(11, 15)
		l.TextColor3 = (math.random() < 0.3) and Color3.new(1, 1, 1) or Color3.fromRGB(255, 92, 100)
		l.TextTransparency = 0.15
		l.ZIndex = z + 30
		l.Parent = card
		alive = alive + 1
		TweenService:Create(l, TweenInfo.new(0.75, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Position = UDim2.fromOffset(px, py - math.random(24, 44)),
			TextTransparency = 1,
		}):Play()
		task.delay(0.8, function()
			l:Destroy()
			alive = alive - 1
		end)
	end

	local function isDown(input)
		local t = input.UserInputType
		return t == Enum.UserInputType.Touch or t == Enum.UserInputType.MouseButton1
	end
	local function isMove(input)
		local t = input.UserInputType
		return t == Enum.UserInputType.Touch or t == Enum.UserInputType.MouseMovement
	end

	local c1 = UserInputService.InputBegan:Connect(function(input)
		if not card.Parent then return end
		if isDown(input) then
			local p = rel()
			if inside(p) then
				active = true
				place(p)
				show(true)
			end
		end
	end)
	local c2 = UserInputService.InputChanged:Connect(function(input)
		if not active or not card.Parent then return end
		if isMove(input) then
			local p = rel()
			place(p)
			local now = os.clock()
			if inside(p) and now - lastDigit > 0.05 and alive < 22 then
				lastDigit = now
				digit(p)
			end
		end
	end)
	local c3 = UserInputService.InputEnded:Connect(function(input)
		if active and isDown(input) then
			active = false
			show(false)
		end
	end)
	card.Destroying:Connect(function()
		c1:Disconnect()
		c2:Disconnect()
		c3:Disconnect()
	end)
end

-- papel de parede da janela: degradê + chuva de bits + brilho no rodapé + reflexo que desliza
function FX.wallpaper(win, cols)
	local card, W, H, z = win.card, win.w, win.h, win.z

	local bg = Instance.new("Frame")
	bg.Name = "Bg"
	bg.Size = UDim2.new(1, 0, 1, 0)
	bg.BackgroundColor3 = Color3.new(1, 1, 1)
	bg.BorderSizePixel = 0
	bg.ZIndex = z
	bg.Parent = card
	local bgGrad = Instance.new("UIGradient")
	bgGrad.Rotation = 125
	bgGrad.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0,   Color3.fromRGB(24, 9, 17)),
		ColorSequenceKeypoint.new(0.5, Color3.fromRGB(9, 8, 13)),
		ColorSequenceKeypoint.new(1,   Color3.fromRGB(30, 9, 17)),
	})
	bgGrad.Parent = bg

	local layer = Instance.new("Frame")
	layer.Name = "Rain"
	layer.BackgroundTransparency = 1
	layer.Size = UDim2.new(1, 0, 1, 0)
	layer.ZIndex = z + 1
	layer.Parent = card
	FX.rain(layer, W, H, cols or 11, z + 1)

	local glow = Instance.new("Frame")
	glow.Size = UDim2.new(1, 0, 0, 130)
	glow.Position = UDim2.new(0, 0, 1, -130)
	glow.BackgroundColor3 = Color3.fromRGB(210, 35, 55)
	glow.BorderSizePixel = 0
	glow.ZIndex = z + 2
	glow.Parent = card
	local glowGrad = Instance.new("UIGradient")
	glowGrad.Rotation = 90
	glowGrad.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(1, 0.86),
	})
	glowGrad.Parent = glow

	local shine = Instance.new("Frame")
	shine.Size = UDim2.new(0.5, 0, 1.4, 0)
	shine.Position = UDim2.new(-0.5, 0, -0.2, 0)
	shine.BackgroundColor3 = Color3.new(1, 1, 1)
	shine.BackgroundTransparency = 0.9
	shine.BorderSizePixel = 0
	shine.Rotation = 18
	shine.ZIndex = z + 3
	shine.Parent = card
	local shineGrad = Instance.new("UIGradient")
	shineGrad.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.45, 0.55),
		NumberSequenceKeypoint.new(0.55, 0.55),
		NumberSequenceKeypoint.new(1, 1),
	})
	shineGrad.Parent = shine

	FX.add(function(now)
		if not bg.Parent then return false end
		bgGrad.Rotation = 125 + math.sin(now * 0.15) * 12
		shine.Position = UDim2.new(-0.5 + ((now * 0.08) % 1.6), 0, -0.2, 0)
	end)
end

-- janela padrão do hub: aura, borda giratória, header com glitch + foil,
-- abre com scan e fecha com fade (card é CanvasGroup: tudo corta na curva da borda)
function FX.window(o)
	local W, H, R = o.w, o.h, 14
	local z = o.z or 150
	local win = { w = W, h = H, z = z, name = o.name }

	local panel = Instance.new("Frame")
	panel.Name = o.name
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Position = UDim2.new(0.5, 0, 0.5, 0)
	panel.Size = UDim2.fromOffset(W, H)
	panel.BackgroundTransparency = 1
	panel.BorderSizePixel = 0
	panel.ZIndex = z
	panel.Parent = screenGui

	-- ajuste automático pro tamanho da tela
	local fit = Instance.new("UIScale")
	fit.Parent = panel
	local function refit()
		local cam = workspace.CurrentCamera
		local vp = (cam and cam.ViewportSize) or Vector2.new(1280, 720)
		fit.Scale = math.clamp(math.min(vp.X * 0.94 / W, vp.Y * 0.9 / H), 0.5, 1)
	end
	refit()
	local camConn = nil
	do
		local cam = workspace.CurrentCamera
		if cam then
			camConn = cam:GetPropertyChangedSignal("ViewportSize"):Connect(refit)
		end
	end

	-- aura (brilho externo em 3 camadas, respira devagar)
	local aura, auraA = {}, { 0.93, 0.955, 0.975 }
	for i, d in ipairs({ 4, 9, 16 }) do
		local a = Instance.new("Frame")
		a.AnchorPoint = Vector2.new(0.5, 0.5)
		a.Position = UDim2.new(0.5, 0, 0.5, 0)
		a.Size = UDim2.new(1, d * 2, 1, d * 2)
		a.BackgroundColor3 = Color3.fromRGB(255, 40, 60)
		a.BackgroundTransparency = 1
		a.BorderSizePixel = 0
		a.ZIndex = z - 1
		Instance.new("UICorner", a).CornerRadius = UDim.new(0, R + d)
		a.Parent = panel
		aura[i] = a
	end

	local card = Instance.new("CanvasGroup")
	card.Name = "Card"
	card.AnchorPoint = Vector2.new(0.5, 0.5)
	card.Position = UDim2.new(0.5, 0, 0.5, 0)
	card.Size = UDim2.new(1, 0, 1, 0)
	card.BackgroundColor3 = Color3.fromRGB(8, 8, 12)
	card.BorderSizePixel = 0
	card.GroupTransparency = 1
	card.Active = true
	card.ZIndex = z
	card.Parent = panel
	Instance.new("UICorner", card).CornerRadius = UDim.new(0, R)
	local anim = Instance.new("UIScale")
	anim.Scale = 0.86
	anim.Parent = card
	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.new(1, 1, 1)
	stroke.Thickness = 1.8
	stroke.Transparency = 1
	stroke.Parent = card
	FX.spinStroke(stroke, 70)

	-- header
	local header = Instance.new("Frame")
	header.Name = "Header"
	header.Size = UDim2.new(1, 0, 0, 46)
	header.BackgroundColor3 = Color3.fromRGB(12, 10, 18)
	header.BackgroundTransparency = 0.25
	header.BorderSizePixel = 0
	header.ZIndex = z + 5
	header.Parent = card

	local accent = Instance.new("Frame")
	accent.Size = UDim2.new(0, 3, 1, -20)
	accent.Position = UDim2.new(0, 9, 0, 10)
	accent.BackgroundColor3 = Color3.fromRGB(230, 55, 65)
	accent.BorderSizePixel = 0
	accent.ZIndex = z + 6
	Instance.new("UICorner", accent).CornerRadius = UDim.new(0, 2)
	accent.Parent = header
	FX.add(function(now)
		if not accent.Parent then return false end
		accent.BackgroundTransparency = 0.05 + (math.sin(now * 3) * 0.5 + 0.5) * 0.35
	end)

	local titleLbl = Instance.new("TextLabel")
	titleLbl.Name = "Title"
	titleLbl.Size = UDim2.new(1, -150, 0, 20)
	titleLbl.Position = UDim2.new(0, 20, 0, o.sub and 5 or 13)
	titleLbl.BackgroundTransparency = 1
	titleLbl.Text = ""
	titleLbl.TextColor3 = Color3.fromRGB(250, 248, 255)
	titleLbl.Font = Enum.Font.GothamBold
	titleLbl.TextSize = 14
	titleLbl.TextXAlignment = Enum.TextXAlignment.Left
	titleLbl.ZIndex = z + 6
	titleLbl.Parent = header
	FX.glitchText(titleLbl, o.title)
	FX.foil(titleLbl)

	local subLbl = nil
	if o.sub then
		subLbl = Instance.new("TextLabel")
		subLbl.Name = "Sub"
		subLbl.Size = UDim2.new(1, -150, 0, 14)
		subLbl.Position = UDim2.new(0, 20, 0, 26)
		subLbl.BackgroundTransparency = 1
		subLbl.Text = ""
		subLbl.TextColor3 = Color3.fromRGB(150, 145, 165)
		subLbl.Font = Enum.Font.Gotham
		subLbl.TextSize = 11
		subLbl.TextXAlignment = Enum.TextXAlignment.Left
		subLbl.ZIndex = z + 6
		subLbl.Parent = header
	end

	local closeBtn = Instance.new("TextButton")
	closeBtn.Size = UDim2.new(0, 26, 0, 26)
	closeBtn.Position = UDim2.new(1, -34, 0.5, -13)
	closeBtn.BackgroundColor3 = Color3.fromRGB(45, 18, 24)
	closeBtn.Text = "X"
	closeBtn.TextColor3 = Color3.fromRGB(255, 120, 130)
	closeBtn.Font = Enum.Font.GothamBold
	closeBtn.TextSize = 13
	closeBtn.BorderSizePixel = 0
	closeBtn.ZIndex = z + 8
	Instance.new("UICorner", closeBtn).CornerRadius = UDim.new(0, 7)
	closeBtn.Parent = header
	closeBtn.MouseButton1Click:Connect(function()
		win.close()
	end)

	local divider = Instance.new("Frame")
	divider.Size = UDim2.new(1, -20, 0, 1)
	divider.Position = UDim2.new(0, 10, 0, 46)
	divider.BackgroundColor3 = Color3.fromRGB(80, 35, 45)
	divider.BackgroundTransparency = 0.35
	divider.BorderSizePixel = 0
	divider.ZIndex = z + 6
	divider.Parent = card

	-- aura respirando
	FX.add(function(now)
		if not panel.Parent then return false end
		if win.closing then return end
		for i, a in ipairs(aura) do
			if win.opened then
				a.BackgroundTransparency = auraA[i] + math.sin(now * 1.6 + i) * 0.012
			end
		end
	end)

	local function scanSweep()
		local s = Instance.new("Frame")
		s.Size = UDim2.new(1, 0, 0, 70)
		s.Position = UDim2.new(0, 0, 0, -70)
		s.BackgroundColor3 = Color3.fromRGB(255, 70, 90)
		s.BorderSizePixel = 0
		s.ZIndex = z + 40
		s.Parent = card
		local g = Instance.new("UIGradient")
		g.Rotation = 90
		g.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.85, 0.82),
			NumberSequenceKeypoint.new(1, 0.45),
		})
		g.Parent = s
		TweenService:Create(s, TweenInfo.new(0.75, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut), {
			Position = UDim2.new(0, 0, 1, 0),
		}):Play()
		task.delay(0.8, function()
			s:Destroy()
		end)
	end

	function win.open()
		TweenService:Create(card, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { GroupTransparency = 0 }):Play()
		TweenService:Create(anim, TweenInfo.new(0.55, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
		TweenService:Create(stroke, TweenInfo.new(0.4, Enum.EasingStyle.Quad), { Transparency = 0.1 }):Play()
		for i, a in ipairs(aura) do
			TweenService:Create(a, TweenInfo.new(0.7, Enum.EasingStyle.Quad), { BackgroundTransparency = auraA[i] }):Play()
		end
		task.delay(0.7, function()
			win.opened = true
		end)
		scanSweep()
		FX.decode(titleLbl, o.title, 0.6, 0.12)
		if subLbl then
			FX.decode(subLbl, o.sub, 0.7, 0.3)
		end
	end

	win.closing = false
	function win.close()
		if win.closing then return end
		win.closing = true
		TweenService:Create(card, TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { GroupTransparency = 1 }):Play()
		TweenService:Create(anim, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.In), { Scale = 0.9 }):Play()
		TweenService:Create(stroke, TweenInfo.new(0.2), { Transparency = 1 }):Play()
		for _, a in ipairs(aura) do
			TweenService:Create(a, TweenInfo.new(0.2), { BackgroundTransparency = 1 }):Play()
		end
		task.delay(0.25, function()
			panel:Destroy()
		end)
	end

	-- k = escala real atual (UIScale de ajuste x UIScale da animação)
	function win.scaleK()
		local k = card.AbsoluteSize.X / W
		if k <= 0 then k = 1 end
		return k
	end

	panel.Destroying:Connect(function()
		FX.windows[o.name] = nil
		if camConn then camConn:Disconnect() end
	end)

	win.panel, win.card, win.header, win.fit = panel, card, header, fit
	win.titleLbl, win.subLbl, win.stroke = titleLbl, subLbl, stroke
	FX.windows[o.name] = win
	return win
end

---------------------------------------------------------------------
-- NOTIFICAÇÕES  (toast holográfico: decode + brilho + borda giratória + barra de tempo)
---------------------------------------------------------------------
local toastHolder = nil
local toastList = {}

local function getToastHolder()
	if toastHolder and toastHolder.Parent then return toastHolder end
	local h = Instance.new("Frame")
	h.Name = "Toasts"
	h.BackgroundTransparency = 1
	h.AnchorPoint = Vector2.new(0.5, 0)
	h.Position = UDim2.new(0.5, 0, 0, 14)
	h.Size = UDim2.new(0, 330, 0, 0)
	h.AutomaticSize = Enum.AutomaticSize.Y
	h.ZIndex = 400
	h.Parent = screenGui
	local lay = Instance.new("UIListLayout")
	lay.Padding = UDim.new(0, 6)
	lay.SortOrder = Enum.SortOrder.LayoutOrder
	lay.HorizontalAlignment = Enum.HorizontalAlignment.Center
	lay.Parent = h
	toastHolder = h
	return h
end

local function notify(text)
	text = tostring(text)
	task.spawn(function()
		if killed or not screenGui.Parent then return end
		local holder = getToastHolder()
		while #toastList >= 4 do
			local old = table.remove(toastList, 1)
			pcall(old)
		end
		local DUR = 3.2

		local wrap = Instance.new("Frame")
		wrap.BackgroundTransparency = 1
		wrap.BorderSizePixel = 0
		wrap.Size = UDim2.new(1, 0, 0, 48)
		wrap.ZIndex = 400
		wrap.Parent = holder

		local card = Instance.new("Frame")
		card.Size = UDim2.new(1, 0, 1, 0)
		card.Position = UDim2.new(0, 46, 0, 0)
		card.BackgroundColor3 = Color3.fromRGB(10, 9, 15)
		card.BackgroundTransparency = 1
		card.BorderSizePixel = 0
		card.ClipsDescendants = true
		card.ZIndex = 401
		Instance.new("UICorner", card).CornerRadius = UDim.new(0, 10)
		card.Parent = wrap

		local st = Instance.new("UIStroke")
		st.Color = Color3.new(1, 1, 1)
		st.Thickness = 1.5
		st.Transparency = 1
		st.Parent = card
		FX.spinStroke(st, 120)

		local bar = Instance.new("Frame")
		bar.Size = UDim2.new(0, 3, 1, -16)
		bar.Position = UDim2.new(0, 8, 0, 8)
		bar.BackgroundColor3 = Color3.fromRGB(255, 60, 75)
		bar.BorderSizePixel = 0
		bar.ZIndex = 402
		Instance.new("UICorner", bar).CornerRadius = UDim.new(0, 2)
		bar.Parent = card
		FX.add(function(now)
			if not bar.Parent then return false end
			bar.BackgroundTransparency = 0.05 + (math.sin(now * 5) * 0.5 + 0.5) * 0.4
		end)

		local lbl = Instance.new("TextLabel")
		lbl.Size = UDim2.new(1, -34, 1, -6)
		lbl.Position = UDim2.new(0, 22, 0, 3)
		lbl.BackgroundTransparency = 1
		lbl.Text = ""
		lbl.TextColor3 = Color3.fromRGB(245, 245, 250)
		lbl.Font = Enum.Font.GothamBold
		lbl.TextSize = 13
		lbl.TextXAlignment = Enum.TextXAlignment.Left
		lbl.TextWrapped = true
		lbl.TextTransparency = 1
		lbl.ZIndex = 402
		lbl.Parent = card

		local low = string.lower(text)
		local accent = Color3.fromRGB(255, 60, 75)
		if low:find("erro", 1, true) or low:find("não encontrado", 1, true) then
			accent = Color3.fromRGB(255, 200, 60)
		elseif low:find(" on", 1, true) or low:find("carregado", 1, true) then
			accent = Color3.fromRGB(80, 255, 150)
		elseif low:find(" off", 1, true) or low:find("resetad", 1, true) then
			accent = Color3.fromRGB(140, 150, 190)
		end
		bar.BackgroundColor3 = accent

		local timer = Instance.new("Frame")
		timer.Size = UDim2.new(1, 0, 0, 2)
		timer.Position = UDim2.new(0, 0, 1, -2)
		timer.BackgroundColor3 = accent
		timer.BorderSizePixel = 0
		timer.ZIndex = 403
		timer.Parent = card

		local sweep = Instance.new("Frame")
		sweep.Size = UDim2.new(0, 46, 1.6, 0)
		sweep.Position = UDim2.new(0, -60, -0.3, 0)
		sweep.Rotation = 18
		sweep.BackgroundColor3 = Color3.new(1, 1, 1)
		sweep.BackgroundTransparency = 0.82
		sweep.BorderSizePixel = 0
		sweep.ZIndex = 403
		local sg = Instance.new("UIGradient")
		sg.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.5, 0.2),
			NumberSequenceKeypoint.new(1, 1),
		})
		sg.Parent = sweep
		sweep.Parent = card

		TweenService:Create(card, TweenInfo.new(0.38, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {
			Position = UDim2.new(0, 0, 0, 0),
			BackgroundTransparency = 0.06,
		}):Play()
		TweenService:Create(st, TweenInfo.new(0.3), { Transparency = 0.1 }):Play()
		TweenService:Create(lbl, TweenInfo.new(0.2), { TextTransparency = 0 }):Play()
		TweenService:Create(sweep, TweenInfo.new(0.7, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Position = UDim2.new(0, 360, -0.3, 0),
		}):Play()
		TweenService:Create(timer, TweenInfo.new(DUR, Enum.EasingStyle.Linear), { Size = UDim2.new(0, 0, 0, 2) }):Play()
		FX.decode(lbl, text, 0.45, 0.08)

		local gone = false
		local function dismiss()
			if gone then return end
			gone = true
			local ti = TweenInfo.new(0.28, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			TweenService:Create(card, ti, { Position = UDim2.new(0, 46, 0, 0), BackgroundTransparency = 1 }):Play()
			TweenService:Create(st, ti, { Transparency = 1 }):Play()
			TweenService:Create(lbl, ti, { TextTransparency = 1 }):Play()
			TweenService:Create(bar, ti, { BackgroundTransparency = 1 }):Play()
			TweenService:Create(timer, ti, { BackgroundTransparency = 1 }):Play()
			task.delay(0.26, function()
				if wrap.Parent then
					TweenService:Create(wrap, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
						Size = UDim2.new(1, 0, 0, 0),
					}):Play()
					task.delay(0.2, function()
						wrap:Destroy()
					end)
				end
			end)
		end
		toastList[#toastList + 1] = dismiss
		task.delay(DUR, function()
			local idx = table.find(toastList, dismiss)
			if idx then table.remove(toastList, idx) end
			dismiss()
		end)
	end)
end

---------------------------------------------------------------------
-- ABERTURA  (boot cinematográfico: chuva de bits, letras que travam,
-- log de boot, barra de progresso, onda de choque e porta que abre)
---------------------------------------------------------------------
local function playIntro(onDone)
	local cam = workspace.CurrentCamera
	local vp = (cam and cam.ViewportSize) or Vector2.new(1280, 720)
	local W, H = vp.X, vp.Y
	local skipped, finished = false, false
	local t0 = os.clock()

	local ov = Instance.new("Frame")
	ov.Name = "Intro"
	ov.Size = UDim2.new(1, 0, 1, 0)
	ov.BackgroundTransparency = 1
	ov.BorderSizePixel = 0
	ov.ZIndex = 500
	ov.ClipsDescendants = true
	ov.Parent = screenGui

	-- fundo em duas metades (abre igual porta no final)
	local function half(y)
		local f = Instance.new("Frame")
		f.Size = UDim2.new(1, 0, 0.5, 0)
		f.Position = UDim2.new(0, 0, y, 0)
		f.BackgroundColor3 = Color3.new(1, 1, 1)
		f.BorderSizePixel = 0
		f.ZIndex = 500
		f.Parent = ov
		local g = Instance.new("UIGradient")
		g.Rotation = 90
		g.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(4, 4, 7)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(12, 5, 9)),
		})
		g.Parent = f
		return f
	end
	local top, bot = half(0), half(0.5)

	-- chuva de bits em tela cheia
	local rainHost = Instance.new("Frame")
	rainHost.BackgroundTransparency = 1
	rainHost.Size = UDim2.new(1, 0, 1, 0)
	rainHost.ZIndex = 501
	rainHost.ClipsDescendants = true
	rainHost.Parent = ov
	local rain = FX.rain(rainHost, W, H, math.clamp(math.floor(W / 46), 10, 36), 501, {
		size = 14, lines = math.ceil(H / 15) + 4, hiA = 0.55, loA = 0.76, vmin = 70, vmax = 170, pad = 30,
	})

	-- faixa de scan que desce a tela inteira
	local scanBand = Instance.new("Frame")
	scanBand.Size = UDim2.new(1, 0, 0, 110)
	scanBand.BackgroundColor3 = Color3.fromRGB(255, 60, 80)
	scanBand.BorderSizePixel = 0
	scanBand.ZIndex = 503
	scanBand.Parent = ov
	local sbg = Instance.new("UIGradient")
	sbg.Rotation = 90
	sbg.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.5, 0.93),
		NumberSequenceKeypoint.new(1, 1),
	})
	sbg.Parent = scanBand
	FX.add(function(now)
		if not scanBand.Parent then return false end
		scanBand.Position = UDim2.new(0, 0, 0, ((now - t0) * 220) % (H + 220) - 110)
	end)

	-- barras de cinema
	local barH = math.floor(H * 0.1)
	local function cineBar(y)
		local b = Instance.new("Frame")
		b.Size = UDim2.new(1, 0, 0, barH)
		b.BackgroundColor3 = Color3.new(0, 0, 0)
		b.BorderSizePixel = 0
		b.ZIndex = 540
		b.AnchorPoint = Vector2.new(0, y)
		b.Position = UDim2.new(0, 0, y, (y == 0) and -barH or barH)
		b.Parent = ov
		local edge = Instance.new("Frame")
		edge.Size = UDim2.new(1, 0, 0, 1)
		edge.Position = UDim2.new(0, 0, y == 0 and 1 or 0, y == 0 and -1 or 0)
		edge.BackgroundColor3 = Color3.fromRGB(255, 70, 85)
		edge.BackgroundTransparency = 0.5
		edge.BorderSizePixel = 0
		edge.ZIndex = 541
		edge.Parent = b
		TweenService:Create(b, TweenInfo.new(0.7, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {
			Position = UDim2.new(0, 0, y, 0),
		}):Play()
		return b
	end
	local barTop, barBot = cineBar(0), cineBar(1)

	-- grupo central (logo + subtítulos)
	local cy = 0.44
	local center = Instance.new("Frame")
	center.AnchorPoint = Vector2.new(0.5, 0.5)
	center.Position = UDim2.new(0.5, 0, cy, 0)
	center.Size = UDim2.fromOffset(520, 220)
	center.BackgroundTransparency = 1
	center.ZIndex = 510
	center.Parent = ov
	local cs = Instance.new("UIScale")
	cs.Scale = math.clamp(math.min(W / 640, H / 380), 0.55, 1.5)
	cs.Parent = center

	-- letras do logo: caem, embaralham 0/1 e travam com flash
	local LOGO = "ADMIN HUB"
	local PITCH = 46
	local letters = {}
	local function slam(L, i, startAt, dur)
		local locked, nextScr = false, 0
		FX.add(function(now)
			if not L.label.Parent then return false end
			local p = (now - startAt) / dur
			if p < 0 then return end
			if p < 1 then
				L.label.TextTransparency = 1 - math.clamp(p * 2.4, 0, 1)
				L.label.Position = UDim2.new(0, L.x, 0, 52 + (1 - easeOutBack(p)) * -48)
				if now >= nextScr then
					nextScr = now + 0.045
					L.label.Text = randBit()
				end
			else
				if not locked then
					locked = true
					L.label.Text = L.ch
					L.label.TextTransparency = 0
					L.stroke.Color = WHITE
					TweenService:Create(L.stroke, TweenInfo.new(0.4), { Color = Color3.fromRGB(110, 0, 20) }):Play()
					L.ui.Scale = 1.4
					TweenService:Create(L.ui, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
				end
				L.label.Position = UDim2.new(0, L.x, 0, 52 + math.sin(now * 2 + i * 0.7) * 2)
				L.grad.Offset = Vector2.new(((now - startAt) * 1.1 - i * 0.09) % 2.6 - 1.3, 0)
			end
		end)
	end
	for i = 1, #LOGO do
		local ch = LOGO:sub(i, i)
		if ch ~= " " then
			local l = Instance.new("TextLabel")
			l.AnchorPoint = Vector2.new(0.5, 0.5)
			l.Size = UDim2.fromOffset(44, 70)
			l.BackgroundTransparency = 1
			l.Font = Enum.Font.GothamBlack
			l.TextSize = 54
			l.Text = randBit()
			l.TextColor3 = Color3.new(1, 1, 1)
			l.TextTransparency = 1
			l.ZIndex = 512
			local x = 260 + (i - 5) * PITCH
			l.Position = UDim2.new(0, x, 0, 4)
			l.Parent = center
			local ui = Instance.new("UIScale")
			ui.Parent = l
			local g = Instance.new("UIGradient")
			g.Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0,   Color3.fromRGB(255, 70, 85)),
				ColorSequenceKeypoint.new(0.4, Color3.fromRGB(255, 70, 85)),
				ColorSequenceKeypoint.new(0.5, Color3.new(1, 1, 1)),
				ColorSequenceKeypoint.new(0.6, Color3.fromRGB(255, 70, 85)),
				ColorSequenceKeypoint.new(1,   Color3.fromRGB(255, 70, 85)),
			})
			g.Parent = l
			local st = Instance.new("UIStroke")
			st.Thickness = 2.5
			st.Color = Color3.fromRGB(110, 0, 20)
			st.Parent = l
			local L = { label = l, x = x, ch = ch, ui = ui, grad = g, stroke = st }
			letters[#letters + 1] = L
			slam(L, i, t0 + 0.3 + (i - 1) * 0.09, 0.42)
		end
	end

	-- linha sob o logo
	local line = Instance.new("Frame")
	line.AnchorPoint = Vector2.new(0.5, 0.5)
	line.Position = UDim2.new(0.5, 0, 0, 100)
	line.Size = UDim2.fromOffset(0, 2)
	line.BackgroundColor3 = Color3.new(1, 1, 1)
	line.BorderSizePixel = 0
	line.ZIndex = 511
	line.Parent = center
	local lg = Instance.new("UIGradient")
	lg.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0,   Color3.fromRGB(255, 60, 80)),
		ColorSequenceKeypoint.new(0.5, Color3.new(1, 1, 1)),
		ColorSequenceKeypoint.new(1,   Color3.fromRGB(255, 60, 80)),
	})
	lg.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.25, 0),
		NumberSequenceKeypoint.new(0.75, 0),
		NumberSequenceKeypoint.new(1, 1),
	})
	lg.Parent = line

	local function subLabel(text, y, size, color, font)
		local l = Instance.new("TextLabel")
		l.AnchorPoint = Vector2.new(0.5, 0.5)
		l.Position = UDim2.new(0.5, 0, 0, y)
		l.Size = UDim2.fromOffset(520, size + 8)
		l.BackgroundTransparency = 1
		l.Text = ""
		l.TextColor3 = color
		l.Font = font
		l.TextSize = size
		l.ZIndex = 511
		l.Parent = center
		return l
	end
	local sub1 = subLabel("", 124, 19, Color3.fromRGB(255, 150, 160), Enum.Font.GothamBold)
	local sub2 = subLabel("", 150, 12, Color3.fromRGB(155, 155, 170), Enum.Font.Gotham)
	local sub3 = subLabel("", 170, 11, Color3.fromRGB(115, 115, 130), Enum.Font.Code)
	local sub4 = subLabel("", 192, 11, Color3.fromRGB(105, 105, 120), Enum.Font.Code)

	-- log de boot (canto inferior esquerdo)
	local logBox = Instance.new("Frame")
	logBox.BackgroundTransparency = 1
	logBox.Position = UDim2.new(0, 22, 1, -(barH + 100))
	logBox.Size = UDim2.fromOffset(380, 84)
	logBox.ZIndex = 520
	logBox.Parent = ov
	local LOG = {
		"> boot sequence ............ ok",
		"> injecting title system ... ok",
		"> mounting command parser .. ok",
		"> linking vexro emotes ..... ok",
		"> access ................... granted",
	}
	local function logLine(i)
		local l = Instance.new("TextLabel")
		l.BackgroundTransparency = 1
		l.Position = UDim2.new(0, 0, 0, (i - 1) * 16)
		l.Size = UDim2.new(1, 0, 0, 16)
		l.Font = Enum.Font.Code
		l.TextSize = 12
		l.TextXAlignment = Enum.TextXAlignment.Left
		l.TextColor3 = (i == #LOG) and Color3.fromRGB(120, 255, 170) or Color3.fromRGB(190, 195, 210)
		l.ZIndex = 521
		l.Parent = logBox
		FX.decode(l, LOG[i], 0.35)
	end

	-- barra de progresso
	local progBox = Instance.new("Frame")
	progBox.AnchorPoint = Vector2.new(0.5, 1)
	progBox.BackgroundTransparency = 1
	progBox.Position = UDim2.new(0.5, 0, 1, -(barH + 18))
	progBox.Size = UDim2.fromOffset(300, 16)
	progBox.ZIndex = 520
	progBox.Parent = ov
	local track = Instance.new("Frame")
	track.AnchorPoint = Vector2.new(0, 0.5)
	track.Position = UDim2.new(0, 0, 0.5, 0)
	track.Size = UDim2.fromOffset(250, 4)
	track.BackgroundColor3 = Color3.fromRGB(34, 22, 28)
	track.BorderSizePixel = 0
	track.ZIndex = 521
	Instance.new("UICorner", track).CornerRadius = UDim.new(1, 0)
	track.Parent = progBox
	local fill = Instance.new("Frame")
	fill.Size = UDim2.new(0, 0, 1, 0)
	fill.BackgroundColor3 = Color3.new(1, 1, 1)
	fill.BorderSizePixel = 0
	fill.ZIndex = 522
	Instance.new("UICorner", fill).CornerRadius = UDim.new(1, 0)
	fill.Parent = track
	local fg = Instance.new("UIGradient")
	fg.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0,   Color3.fromRGB(180, 25, 45)),
		ColorSequenceKeypoint.new(0.6, Color3.fromRGB(255, 70, 90)),
		ColorSequenceKeypoint.new(0.8, Color3.new(1, 1, 1)),
		ColorSequenceKeypoint.new(1,   Color3.fromRGB(255, 70, 90)),
	})
	fg.Parent = fill
	local pct = Instance.new("TextLabel")
	pct.BackgroundTransparency = 1
	pct.Position = UDim2.new(0, 258, 0, 0)
	pct.Size = UDim2.fromOffset(42, 16)
	pct.Font = Enum.Font.Code
	pct.TextSize = 11
	pct.TextXAlignment = Enum.TextXAlignment.Left
	pct.TextColor3 = Color3.fromRGB(200, 200, 215)
	pct.Text = "000%"
	pct.ZIndex = 522
	pct.Parent = progBox
	FX.add(function(now)
		if not fill.Parent then return false end
		local p = math.clamp((now - (t0 + 0.8)) / 2.4, 0, 1)
		p = easeOutCubic(p)
		if skipped then p = 1 end
		fill.Size = UDim2.new(p, 0, 1, 0)
		fg.Offset = Vector2.new(math.sin((now - t0) * 3) * 0.15, 0)
		pct.Text = string.format("%03d%%", math.floor(p * 100))
	end)

	-- "toque pra pular"
	local hint = Instance.new("TextLabel")
	hint.AnchorPoint = Vector2.new(1, 1)
	hint.BackgroundTransparency = 1
	hint.Position = UDim2.new(1, -16, 1, -(barH + 12))
	hint.Size = UDim2.fromOffset(180, 14)
	hint.Font = Enum.Font.Code
	hint.TextSize = 10
	hint.TextXAlignment = Enum.TextXAlignment.Right
	hint.TextColor3 = Color3.fromRGB(110, 110, 125)
	hint.Text = ""
	hint.ZIndex = 520
	hint.Parent = ov
	FX.decode(hint, "toque pra pular", 0.5, 0.9)

	local skipBtn = Instance.new("TextButton")
	skipBtn.Size = UDim2.new(1, 0, 1, 0)
	skipBtn.BackgroundTransparency = 1
	skipBtn.Text = ""
	skipBtn.AutoButtonColor = false
	skipBtn.ZIndex = 700
	skipBtn.Parent = ov
	skipBtn.MouseButton1Click:Connect(function()
		skipped = true
	end)

	-- saída: logo estoura, branco, ondas de choque e a porta abre
	local function exitSeq()
		if finished or not ov.Parent then return end
		finished = true
		skipBtn.Visible = false

		TweenService:Create(cs, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Scale = cs.Scale * 1.25 }):Play()
		for _, L in ipairs(letters) do
			TweenService:Create(L.stroke, TweenInfo.new(0.2), { Color = WHITE, Thickness = 6 }):Play()
		end
		task.wait(0.2)
		if not ov.Parent then return end

		local flash = Instance.new("Frame")
		flash.Size = UDim2.new(1, 0, 1, 0)
		flash.BackgroundColor3 = Color3.new(1, 1, 1)
		flash.BackgroundTransparency = 0.12
		flash.BorderSizePixel = 0
		flash.ZIndex = 590
		flash.Parent = ov
		center:Destroy()
		logBox:Destroy()
		progBox:Destroy()
		hint:Destroy()
		rainHost:Destroy()
		scanBand:Destroy()
		TweenService:Create(flash, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { BackgroundTransparency = 1 }):Play()

		local function ring(delay, thick)
			task.delay(delay, function()
				if not ov.Parent then return end
				local r = Instance.new("Frame")
				r.AnchorPoint = Vector2.new(0.5, 0.5)
				r.Position = UDim2.new(0.5, 0, cy, 0)
				r.Size = UDim2.fromOffset(40, 40)
				r.BackgroundTransparency = 1
				r.BorderSizePixel = 0
				r.ZIndex = 560
				Instance.new("UICorner", r).CornerRadius = UDim.new(1, 0)
				r.Parent = ov
				local rs = Instance.new("UIStroke")
				rs.Color = Color3.fromRGB(255, 90, 105)
				rs.Thickness = thick
				rs.Parent = r
				local big = math.max(W, H) * 1.9
				TweenService:Create(r, TweenInfo.new(0.85, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
					Size = UDim2.fromOffset(big, big),
				}):Play()
				TweenService:Create(rs, TweenInfo.new(0.85, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
					Transparency = 1, Thickness = 1,
				}):Play()
			end)
		end
		ring(0, 7)
		ring(0.12, 4)

		task.wait(0.3)
		if not ov.Parent then return end
		local seam = Instance.new("Frame")
		seam.AnchorPoint = Vector2.new(0.5, 0.5)
		seam.Position = UDim2.new(0.5, 0, 0.5, 0)
		seam.Size = UDim2.new(0, 0, 0, 3)
		seam.BackgroundColor3 = Color3.fromRGB(255, 80, 95)
		seam.BorderSizePixel = 0
		seam.ZIndex = 600
		seam.Parent = ov
		TweenService:Create(seam, TweenInfo.new(0.25, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {
			Size = UDim2.new(1.2, 0, 0, 3),
		}):Play()
		TweenService:Create(barTop, TweenInfo.new(0.5, Enum.EasingStyle.Quart, Enum.EasingDirection.In), {
			Position = UDim2.new(0, 0, 0, -barH),
		}):Play()
		TweenService:Create(barBot, TweenInfo.new(0.5, Enum.EasingStyle.Quart, Enum.EasingDirection.In), {
			Position = UDim2.new(0, 0, 1, barH),
		}):Play()
		task.wait(0.3)
		if not ov.Parent then return end
		local ti = TweenInfo.new(0.8, Enum.EasingStyle.Quart, Enum.EasingDirection.InOut)
		TweenService:Create(top, ti, { Position = UDim2.new(0, 0, -0.5, 0) }):Play()
		TweenService:Create(bot, ti, { Position = UDim2.new(0, 0, 1, 0) }):Play()
		TweenService:Create(seam, TweenInfo.new(0.5, Enum.EasingStyle.Quad), { BackgroundTransparency = 1 }):Play()
		task.wait(0.85)
		if ov.Parent then ov:Destroy() end
		if onDone then onDone() end
	end

	-- linha do tempo
	task.spawn(function()
		local function untilT(t)
			while os.clock() - t0 < t do
				if skipped or not ov.Parent then return false end
				task.wait()
			end
			return not skipped and ov.Parent ~= nil
		end
		if untilT(1.2) then
			TweenService:Create(line, TweenInfo.new(0.6, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {
				Size = UDim2.fromOffset(380, 2),
			}):Play()
			FX.decode(sub1, "x   V E X R O", 0.7)
		end
		if untilT(1.5) then
			FX.decode(sub2, "MOBILE HUB   •   EMOTES PARTNERSHIP", 0.8)
		end
		if untilT(1.75) then
			FX.decode(sub3, "v1.4   |   TITLE SYSTEM", 0.6)
		end
		if untilT(2.0) then
			FX.decode(sub4, ";cmds   •   ;emotes   •   ;title   •   ;credits", 0.8)
		end
		for i = 1, #LOG do
			if not untilT(0.95 + (i - 1) * 0.38) then break end
			logLine(i)
		end
		untilT(3.25)
		exitSeq()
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
	local ex = FX.windows["CreditsPanel"]
	if ex and ex.panel.Parent then
		ex.close()
		return
	end

	local win = FX.window({ name = "CreditsPanel", w = 400, h = 560, z = 300, title = "CRÉDITOS" })
	local card, Z = win.card, win.z
	FX.wallpaper(win, 15)
	FX.pointer(win)

	local langBtn = Instance.new("TextButton")
	langBtn.Size = UDim2.new(0, 95, 0, 28)
	langBtn.Position = UDim2.new(1, -140, 0.5, -14)
	langBtn.BackgroundColor3 = Color3.fromRGB(28, 24, 48)
	langBtn.Text = creditsData[creditsLang].btnSwitch
	langBtn.TextColor3 = Color3.fromRGB(255, 195, 195)
	langBtn.Font = Enum.Font.GothamBold
	langBtn.TextSize = 11
	langBtn.BorderSizePixel = 0
	langBtn.ZIndex = Z + 8
	Instance.new("UICorner", langBtn).CornerRadius = UDim.new(0, 7)
	local lst = Instance.new("UIStroke")
	lst.Color = Color3.fromRGB(255, 90, 105)
	lst.Thickness = 1
	lst.Transparency = 0.55
	lst.Parent = langBtn
	langBtn.Parent = win.header

	local scroll = Instance.new("ScrollingFrame")
	scroll.Size = UDim2.new(1, -16, 1, -60)
	scroll.Position = UDim2.new(0, 8, 0, 54)
	scroll.BackgroundTransparency = 1
	scroll.BorderSizePixel = 0
	scroll.ScrollBarThickness = 3
	scroll.ScrollBarImageColor3 = Color3.fromRGB(200, 55, 65)
	scroll.ZIndex = Z + 5
	scroll.CanvasSize = UDim2.new(0, 0, 0, 0)
	scroll.Parent = card

	local function rebuildContent(lang)
		for _, c in ipairs(scroll:GetChildren()) do
			if c:IsA("GuiObject") then c:Destroy() end
		end
		local d = creditsData[lang]
		local y = 10
		local n = 0

		-- cada linha aparece em sequência (fade escalonado)
		local function addText(text, sz, col, bold, decode)
			local l = Instance.new("TextLabel")
			l.Size = UDim2.new(1, -8, 0, sz + 10)
			l.Position = UDim2.new(0, 4, 0, y)
			l.BackgroundTransparency = 1
			l.Text = text
			l.TextColor3 = col
			l.Font = bold and Enum.Font.GothamBold or Enum.Font.Gotham
			l.TextSize = sz
			l.TextXAlignment = Enum.TextXAlignment.Center
			l.TextWrapped = true
			l.ZIndex = Z + 6
			l.Parent = scroll
			n = n + 1
			if decode then
				FX.decode(l, text, 0.55, 0.15)
			else
				l.TextTransparency = 1
				task.delay(math.min(n * 0.03, 0.8), function()
					if l.Parent then
						TweenService:Create(l, TweenInfo.new(0.35, Enum.EasingStyle.Quad), { TextTransparency = 0 }):Play()
					end
				end)
			end
			y = y + sz + 12
		end

		local function addSep()
			local s = Instance.new("Frame")
			s.Size = UDim2.new(0, 0, 0, 1)
			s.AnchorPoint = Vector2.new(0.5, 0)
			s.Position = UDim2.new(0.5, 0, 0, y)
			s.BackgroundColor3 = Color3.fromRGB(210, 55, 70)
			s.BackgroundTransparency = 0.5
			s.BorderSizePixel = 0
			s.ZIndex = Z + 6
			s.Parent = scroll
			TweenService:Create(s, TweenInfo.new(0.6, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {
				Size = UDim2.new(0.88, 0, 0, 1),
			}):Play()
			y = y + 14
		end

		addText(d.title, 17, Color3.fromRGB(255, 255, 255), true, true)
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
		FX.decode(langBtn, creditsData[creditsLang].btnSwitch, 0.35)
		scroll.CanvasPosition = Vector2.new(0, 0)
		rebuildContent(creditsLang)
	end)

	FX.drag(win)
	win.open()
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
		FX.add(function(now)
			if not h.Parent then return false end
			h.FillTransparency = 0.55 + math.sin(now * 3) * 0.12
		end)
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
		FX.decode(nameLbl, p.DisplayName, 0.5)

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
	local ex = FX.windows["CommandsPanel"]
	if ex and ex.panel.Parent then
		ex.close()
		return
	end

	local PW, PH = 300, 410
	local win = FX.window({ name = "CommandsPanel", w = PW, h = PH, z = 150,
		title = "⚡  COMANDOS", sub = "ITZNPC Hub  ·  ;prefix" })
	local card, Z = win.card, win.z
	FX.wallpaper(win, 11)
	FX.pointer(win)

	----------------------------------------------------------------
	-- BUSCA (filtra os comandos ao digitar)
	----------------------------------------------------------------
	local sf = Instance.new("Frame")
	sf.Name = "Search"
	sf.Size = UDim2.new(1, -20, 0, 26)
	sf.Position = UDim2.new(0, 10, 0, 52)
	sf.BackgroundColor3 = Color3.fromRGB(16, 12, 24)
	sf.BackgroundTransparency = 0.2
	sf.BorderSizePixel = 0
	sf.ZIndex = Z + 5
	Instance.new("UICorner", sf).CornerRadius = UDim.new(0, 8)
	sf.Parent = card
	local sst = Instance.new("UIStroke")
	sst.Color = Color3.fromRGB(210, 55, 70)
	sst.Thickness = 1
	sst.Transparency = 0.6
	sst.Parent = sf

	local prompt = Instance.new("TextLabel")
	prompt.Size = UDim2.new(0, 26, 1, 0)
	prompt.Position = UDim2.new(0, 8, 0, 0)
	prompt.BackgroundTransparency = 1
	prompt.Text = ">_"
	prompt.Font = Enum.Font.Code
	prompt.TextSize = 13
	prompt.TextColor3 = Color3.fromRGB(255, 90, 105)
	prompt.TextXAlignment = Enum.TextXAlignment.Left
	prompt.ZIndex = Z + 6
	prompt.Parent = sf
	local blinkOn = true
	FX.add(function(now)
		if not prompt.Parent then return false end
		local on = (math.floor(now * 2) % 2 == 0)
		if on ~= blinkOn then
			blinkOn = on
			prompt.Text = on and ">_" or "> "
		end
	end)

	local box = Instance.new("TextBox")
	box.Size = UDim2.new(1, -44, 1, 0)
	box.Position = UDim2.new(0, 34, 0, 0)
	box.BackgroundTransparency = 1
	box.Text = ""
	box.PlaceholderText = "buscar comando..."
	box.PlaceholderColor3 = Color3.fromRGB(120, 115, 135)
	box.TextColor3 = Color3.fromRGB(240, 238, 250)
	box.Font = Enum.Font.Gotham
	box.TextSize = 12
	box.TextXAlignment = Enum.TextXAlignment.Left
	box.ClearTextOnFocus = false
	box.ZIndex = Z + 6
	box.Parent = sf
	box.Focused:Connect(function()
		TweenService:Create(sst, TweenInfo.new(0.2), { Transparency = 0, Thickness = 1.6 }):Play()
	end)
	box.FocusLost:Connect(function()
		TweenService:Create(sst, TweenInfo.new(0.25), { Transparency = 0.6, Thickness = 1 }):Play()
	end)

	----------------------------------------------------------------
	-- LISTA (por seções)
	----------------------------------------------------------------
	local LIST_Y = 84
	local scroll = Instance.new("ScrollingFrame")
	scroll.Size = UDim2.new(1, -10, 1, -(LIST_Y + 8))
	scroll.Position = UDim2.new(0, 5, 0, LIST_Y)
	scroll.BackgroundTransparency = 1
	scroll.BorderSizePixel = 0
	scroll.ScrollBarThickness = 3
	scroll.ScrollBarImageColor3 = Color3.fromRGB(200, 55, 65)
	scroll.ZIndex = Z + 5
	scroll.CanvasSize = UDim2.new(0, 0, 0, 0)
	scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	scroll.Parent = card

	local listLayout = Instance.new("UIListLayout")
	listLayout.Padding = UDim.new(0, 3)
	listLayout.SortOrder = Enum.SortOrder.LayoutOrder
	listLayout.Parent = scroll

	local listPad = Instance.new("UIPadding")
	listPad.PaddingTop = UDim.new(0, 4)
	listPad.PaddingBottom = UDim.new(0, 10)
	listPad.PaddingLeft = UDim.new(0, 2)
	listPad.PaddingRight = UDim.new(0, 4)
	listPad.Parent = scroll

	-- esfumaçado no topo e no rodapé da lista (some o corte seco)
	local function edgeFade(y, isTop)
		local f = Instance.new("Frame")
		f.Size = UDim2.new(1, -10, 0, 16)
		f.Position = UDim2.new(0, 5, 0, y)
		f.BackgroundColor3 = Color3.fromRGB(10, 8, 14)
		f.BorderSizePixel = 0
		f.ZIndex = Z + 9
		f.Parent = card
		local g = Instance.new("UIGradient")
		g.Rotation = 90
		if isTop then
			g.Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0.15),
				NumberSequenceKeypoint.new(1, 1),
			})
		else
			g.Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 1),
				NumberSequenceKeypoint.new(1, 0.15),
			})
		end
		g.Parent = f
	end
	edgeFade(LIST_Y, true)
	edgeFade(PH - 8 - 16, false)

	local emptyLbl = Instance.new("TextLabel")
	emptyLbl.Size = UDim2.new(1, -20, 0, 30)
	emptyLbl.Position = UDim2.new(0, 10, 0, LIST_Y + 24)
	emptyLbl.BackgroundTransparency = 1
	emptyLbl.Text = "nenhum comando encontrado"
	emptyLbl.Font = Enum.Font.Code
	emptyLbl.TextSize = 12
	emptyLbl.TextColor3 = Color3.fromRGB(150, 145, 165)
	emptyLbl.Visible = false
	emptyLbl.ZIndex = Z + 8
	emptyLbl.Parent = card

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

	local secs = {}
	local order, rowIdx = 0, 0
	for gi, g in ipairs(groups) do
		order = order + 1
		local sec = Instance.new("Frame")
		sec.Size = UDim2.new(1, 0, 0, 22)
		sec.BackgroundTransparency = 1
		sec.BorderSizePixel = 0
		sec.ZIndex = Z + 6
		sec.LayoutOrder = order
		sec.Parent = scroll

		local sl = Instance.new("TextLabel")
		sl.Size = UDim2.new(1, -8, 0, 18)
		sl.Position = UDim2.new(0, 8, 0, 0)
		sl.BackgroundTransparency = 1
		sl.Text = ""
		sl.TextColor3 = Color3.fromRGB(255, 95, 105)
		sl.Font = Enum.Font.GothamBold
		sl.TextSize = 11
		sl.TextXAlignment = Enum.TextXAlignment.Left
		sl.ZIndex = Z + 7
		sl.Parent = sec
		FX.decode(sl, g.name, 0.45, 0.2 + gi * 0.06)

		local sline = Instance.new("Frame")
		sline.Size = UDim2.new(0, 0, 0, 1)
		sline.Position = UDim2.new(0, 8, 1, -3)
		sline.BackgroundColor3 = Color3.fromRGB(210, 55, 70)
		sline.BackgroundTransparency = 0.6
		sline.BorderSizePixel = 0
		sline.ZIndex = Z + 7
		sline.Parent = sec
		task.delay(0.25 + gi * 0.06, function()
			if sline.Parent then
				TweenService:Create(sline, TweenInfo.new(0.7, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {
					Size = UDim2.new(1, -16, 0, 1),
				}):Play()
			end
		end)

		local srec = { wrap = sec, rows = {} }
		secs[gi] = srec

		for _, c in ipairs(g.items) do
			order = order + 1
			rowIdx = rowIdx + 1

			local wrap = Instance.new("Frame")
			wrap.Size = UDim2.new(1, 0, 0, 36)
			wrap.BackgroundTransparency = 1
			wrap.BorderSizePixel = 0
			wrap.LayoutOrder = order
			wrap.ZIndex = Z + 6
			wrap.Parent = scroll

			local fr = Instance.new("Frame")
			fr.Size = UDim2.new(1, 0, 1, 0)
			fr.BackgroundColor3 = Color3.fromRGB(16, 14, 24)
			fr.BackgroundTransparency = 0.18
			fr.BorderSizePixel = 0
			fr.ClipsDescendants = true
			fr.ZIndex = Z + 6
			Instance.new("UICorner", fr).CornerRadius = UDim.new(0, 8)
			fr.Parent = wrap

			local side = Instance.new("Frame")
			side.Size = UDim2.new(0, 2, 1, -8)
			side.Position = UDim2.new(0, 5, 0, 4)
			side.BackgroundColor3 = Color3.fromRGB(210, 55, 70)
			side.BackgroundTransparency = 0.25
			side.BorderSizePixel = 0
			side.ZIndex = Z + 8
			Instance.new("UICorner", side).CornerRadius = UDim.new(0, 2)
			side.Parent = fr

			local cl = Instance.new("TextLabel")
			cl.Size = UDim2.new(1, -18, 0, 16)
			cl.Position = UDim2.new(0, 12, 0, 2)
			cl.BackgroundTransparency = 1
			cl.Text = c.cmd
			cl.TextColor3 = Color3.fromRGB(255, 140, 150)
			cl.Font = Enum.Font.GothamBold
			cl.TextSize = 12
			cl.TextXAlignment = Enum.TextXAlignment.Left
			cl.TextTruncate = Enum.TextTruncate.AtEnd
			cl.ZIndex = Z + 8
			cl.Parent = fr

			local dl = Instance.new("TextLabel")
			dl.Size = UDim2.new(1, -18, 0, 14)
			dl.Position = UDim2.new(0, 12, 0, 18)
			dl.BackgroundTransparency = 1
			dl.Text = c.desc
			dl.TextColor3 = Color3.fromRGB(155, 152, 170)
			dl.Font = Enum.Font.Gotham
			dl.TextSize = 10
			dl.TextXAlignment = Enum.TextXAlignment.Left
			dl.TextTruncate = Enum.TextTruncate.AtEnd
			dl.ZIndex = Z + 8
			dl.Parent = fr

			srec.rows[#srec.rows + 1] = { wrap = wrap, text = (c.cmd .. " " .. c.desc):lower() }

			-- entrada em cascata (só as primeiras linhas, que aparecem na tela)
			if rowIdx <= 14 then
				fr.Position = UDim2.new(0, -26, 0, 0)
				fr.BackgroundTransparency = 1
				side.BackgroundTransparency = 1
				cl.TextTransparency = 1
				dl.TextTransparency = 1
				task.delay(0.3 + rowIdx * 0.035, function()
					if not fr.Parent then return end
					local ti = TweenInfo.new(0.4, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
					TweenService:Create(fr, ti, { Position = UDim2.new(0, 0, 0, 0), BackgroundTransparency = 0.18 }):Play()
					TweenService:Create(side, ti, { BackgroundTransparency = 0.25 }):Play()
					TweenService:Create(cl, ti, { TextTransparency = 0 }):Play()
					TweenService:Create(dl, ti, { TextTransparency = 0 }):Play()
				end)
			end

			-- toque na linha: ripple + comando "re-decodifica" + barrinha acende
			local busy = 0
			fr.InputBegan:Connect(function(i)
				if i.UserInputType ~= Enum.UserInputType.MouseButton1 and i.UserInputType ~= Enum.UserInputType.Touch then
					return
				end
				local m = UserInputService:GetMouseLocation()
				local ap = fr.AbsolutePosition
				local k = win.scaleK()
				FX.ripple(fr, (m.X - ap.X) / k, (m.Y - ap.Y) / k, Z + 7)
				if os.clock() > busy then
					busy = os.clock() + 0.45
					FX.decode(cl, c.cmd, 0.3)
					TweenService:Create(side, TweenInfo.new(0.12), { BackgroundTransparency = 0 }):Play()
					task.delay(0.35, function()
						if side.Parent then
							TweenService:Create(side, TweenInfo.new(0.3), { BackgroundTransparency = 0.25 }):Play()
						end
					end)
				end
			end)
		end
	end

	-- filtro da busca
	local function applyFilter()
		local q = string.lower(box.Text):match("^%s*(.-)%s*$")
		local total = 0
		for _, s in ipairs(secs) do
			local n = 0
			for _, r in ipairs(s.rows) do
				local ok = (q == "" or r.text:find(q, 1, true) ~= nil)
				r.wrap.Visible = ok
				if ok then n = n + 1 end
			end
			s.wrap.Visible = (n > 0)
			total = total + n
		end
		emptyLbl.Visible = (total == 0)
	end
	box:GetPropertyChangedSignal("Text"):Connect(applyFilter)

	FX.drag(win)
	win.open()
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
playIntro(function()
	notify("Admin Hub x Vexro  •  v1.4 + Title")
	task.wait(0.85)
	notify("Digite ;title para ativar a identificação")
	task.wait(0.85)
	notify("Digite ;cmds para ver todos os comandos")
end)
print("[Admin Hub x Vexro + Title System] Ativo! (título desligado – use ;title)")
