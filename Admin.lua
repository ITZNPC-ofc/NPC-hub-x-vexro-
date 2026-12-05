--[[
    ADMIN HUB — OWNER (REI)
    Script do dono: controla os súditos que usam o Admin Hub (súdito)
    e mostra a tag OWNER.

    Compatível com o súdito que usa:
      ;title   → avisa que está ativo
      ;off     → desativou
      ;owner on / ;owner off
      ;kick / ;kill / ;fly / ;unfly / ;bring / ;freeze / ;unfreeze  [nome]

    O hub mostra a lista de súditos ativos, permite selecionar e mandar ordens.
    Botão TITULO liga a tag OWNER (os súditos ativos veem ela em cima de você).

    Só roda se o seu UserId estiver em KING_IDS.
]]

local Players          = game:GetService("Players")
local RunService       = game:GetService("RunService")
local TweenService     = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local TextService      = game:GetService("TextService")
local TextChatService  = game:GetService("TextChatService")
local ReplicatedStorage= game:GetService("ReplicatedStorage")

local LP  = Players.LocalPlayer
local env = (getgenv and getgenv()) or _G

if env.__ADMIN_REI_CLEANUP then
	pcall(env.__ADMIN_REI_CLEANUP)
end

---------------------------------------------------------------------
-- IDs que podem mandar nos súditos (os mesmos do script de súdito)
---------------------------------------------------------------------
local KING_IDS = {
	[3957366350] = true,
	[3800853483] = true,
}

if not KING_IDS[LP.UserId] then
	print("[Admin Hub OWNER] Seu ID não está em KING_IDS.")
	return
end

---------------------------------------------------------------------
-- CONFIG VISUAL DAS TAGS
---------------------------------------------------------------------
local TITLE_SCALE   = 1
local STUDS_PER_PX  = 0.017
local MIN_SCALE     = 0.2
local MAX_SCALE     = 1.6
local OWNER_HEIGHT  = 2.7
local LITE_HEIGHT   = 2.3

local FONT          = Enum.Font.SourceSansBold
local OWNER_TEXT    = "OWNER"
local OWNER_SIZE    = 66
local LETTER_H      = 76
local RAIN_LINES    = 7
local LITE_TEXT     = "ADMIN HUB"
local LITE_GLITCH   = "4DM1N HU8"
local LITE_SIZE     = 34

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
			obj.Parent = game:GetService("CoreGui")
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
-- CHAT (TextChatService + chat antigo)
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
	local tag = (kind == "owner") and newOwnerTag(plr) or newLiteTag(plr)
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

local function commonCleanup()
	alive = false
	for _, c in ipairs(connections) do
		pcall(function() c:Disconnect() end)
	end
	if tagLoop then
		tagLoop:Disconnect()
		tagLoop = nil
	end
	for _, tag in pairs(tags) do
		destroyTag(tag)
	end
end

---------------------------------------------------------------------
-- ESTADO DO REI
---------------------------------------------------------------------
local peers = {}              -- [userId] = { player = plr }
local frozen = {}             -- [userId] = true
local titleActive = false
local lastOwnerAnnounce = 0
local selectedUid = nil

---------------------------------------------------------------------
-- HUB GUI (OWNER)
---------------------------------------------------------------------
local HEAD_H = 30
local FULL_H = 236

local gui = Instance.new("ScreenGui")
gui.Name = "AdminHubOwner"
gui.ResetOnSpawn = false
gui.DisplayOrder = 50
putGui(gui)

local function addStroke(obj, thickness)
	local s = Instance.new("UIStroke")
	s.Color = RED
	s.Thickness = thickness
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = obj
	return s
end

local function mkBtn(parent, text, pos, size, bg)
	local b = Instance.new("TextButton")
	b.Position = pos
	b.Size = size
	b.BackgroundColor3 = bg or BLACK
	b.BorderSizePixel = 0
	b.AutoButtonColor = true
	b.Font = Enum.Font.SourceSansBold
	b.TextSize = 14
	b.TextColor3 = WHITE
	b.Text = text
	b.Parent = parent
	addStroke(b, 2)
	return b
end

local frame = Instance.new("Frame")
frame.Size = UDim2.new(0, 236, 0, FULL_H)
frame.Position = UDim2.new(0, 12, 0.18, 0)
frame.BackgroundColor3 = BLACK
frame.BorderSizePixel = 0
frame.Active = true
frame.Parent = gui
addStroke(frame, 3)

local header = Instance.new("Frame")
header.Size = UDim2.new(1, 0, 0, HEAD_H)
header.BackgroundColor3 = BLACK
header.BorderSizePixel = 0
header.Parent = frame

local headerLine = Instance.new("Frame")
headerLine.Size = UDim2.new(1, 0, 0, 3)
headerLine.Position = UDim2.new(0, 0, 1, 0)
headerLine.BackgroundColor3 = RED
headerLine.BorderSizePixel = 0
headerLine.Parent = header

local title = Instance.new("TextLabel")
title.BackgroundTransparency = 1
title.Position = UDim2.new(0, 10, 0, 0)
title.Size = UDim2.new(1, -50, 1, 0)
title.Font = Enum.Font.SourceSansBold
title.Text = "ADMIN HUB  ·  OWNER"
title.TextSize = 15
title.TextColor3 = WHITE
title.TextXAlignment = Enum.TextXAlignment.Left
title.Parent = header

local minBtn = mkBtn(header, "-", UDim2.new(1, -32, 0, 4), UDim2.new(0, 26, 0, 22))
minBtn.TextSize = 16

local body = Instance.new("Frame")
body.BackgroundTransparency = 1
body.Position = UDim2.new(0, 0, 0, HEAD_H + 3)
body.Size = UDim2.new(1, 0, 1, -(HEAD_H + 3))
body.Parent = frame

local titleBtn = mkBtn(body, "", UDim2.new(0, 8, 0, 4), UDim2.new(1, -48, 0, 28))
titleBtn.TextSize = 13
local refreshBtn = mkBtn(body, "R", UDim2.new(1, -36, 0, 4), UDim2.new(0, 28, 0, 28))

local listFrame = Instance.new("ScrollingFrame")
listFrame.Position = UDim2.new(0, 8, 0, 38)
listFrame.Size = UDim2.new(1, -16, 0, 74)
listFrame.BackgroundColor3 = BLACK
listFrame.BorderSizePixel = 0
listFrame.ScrollBarThickness = 3
listFrame.ScrollBarImageColor3 = RED
listFrame.CanvasSize = UDim2.new(0, 0, 0, 0)
listFrame.AutomaticCanvasSize = Enum.AutomaticSize.Y
listFrame.Parent = body
addStroke(listFrame, 2)

local listLayout = Instance.new("UIListLayout")
listLayout.Padding = UDim.new(0, 3)
listLayout.SortOrder = Enum.SortOrder.LayoutOrder
listLayout.Parent = listFrame

local listPad = Instance.new("UIPadding")
listPad.PaddingLeft = UDim.new(0, 3)
listPad.PaddingRight = UDim.new(0, 3)
listPad.PaddingTop = UDim.new(0, 3)
listPad.PaddingBottom = UDim.new(0, 3)
listPad.Parent = listFrame

local emptyLbl = Instance.new("TextLabel")
emptyLbl.BackgroundTransparency = 1
emptyLbl.Position = UDim2.new(0, 8, 0, 38)
emptyLbl.Size = UDim2.new(1, -16, 0, 74)
emptyLbl.Font = Enum.Font.SourceSans
emptyLbl.TextSize = 13
emptyLbl.TextColor3 = MUTED
emptyLbl.TextWrapped = true
emptyLbl.Text = "nenhum súdito ativo\n(toca no R pra procurar)"
emptyLbl.ZIndex = 3
emptyLbl.Parent = body

local targetLbl = Instance.new("TextLabel")
targetLbl.BackgroundTransparency = 1
targetLbl.Position = UDim2.new(0, 10, 0, 116)
targetLbl.Size = UDim2.new(1, -20, 0, 16)
targetLbl.Font = Enum.Font.SourceSans
targetLbl.TextSize = 13
targetLbl.TextXAlignment = Enum.TextXAlignment.Left
targetLbl.Parent = body

local actions = Instance.new("Frame")
actions.BackgroundTransparency = 1
actions.Position = UDim2.new(0, 8, 0, 134)
actions.Size = UDim2.new(1, -16, 0, 58)
actions.Parent = body

local function row1(i, text, bg)
	return mkBtn(actions, text, UDim2.new((i - 1) * 0.25, 2, 0, 0), UDim2.new(0.25, -4, 0, 26), bg)
end
local function row2(i, text, bg)
	return mkBtn(actions, text, UDim2.new((i - 1) / 3, 2, 0, 30), UDim2.new(1 / 3, -4, 0, 26), bg)
end

local kickBtn   = row1(1, "Kick", DARK_RED)
local killBtn   = row1(2, "Kill", DARK_RED)
local bringBtn  = row1(3, "Trazer")
local goBtn     = row1(4, "Ir")
local flyBtn    = row2(1, "Fly")
local unflyBtn  = row2(2, "Unfly")
local freezeBtn = row2(3, "Freeze")

---------------------------------------------------------------------
-- LÓGICA DO HUB
---------------------------------------------------------------------
local function refreshTitleBtn()
	if titleActive then
		titleBtn.Text = "TÍTULO OWNER: LIGADO"
		titleBtn.BackgroundColor3 = DARK_RED
	else
		titleBtn.Text = "TÍTULO OWNER: DESLIGADO"
		titleBtn.BackgroundColor3 = BLACK
	end
end

local function selected()
	local peer = selectedUid and peers[selectedUid]
	if peer and peer.player.Parent then
		return peer.player
	end
	return nil
end

local function refreshTarget()
	local plr = selected()
	if plr then
		targetLbl.Text = "alvo: " .. plr.Name
		targetLbl.TextColor3 = WHITE
		freezeBtn.Text = frozen[plr.UserId] and "Unfreeze" or "Freeze"
	else
		targetLbl.Text = "alvo: nenhum (toca num nome)"
		targetLbl.TextColor3 = MUTED
		freezeBtn.Text = "Freeze"
	end
end

local function refreshList()
	if selectedUid and not peers[selectedUid] then
		selectedUid = nil
	end
	for _, c in ipairs(listFrame:GetChildren()) do
		if c:IsA("TextButton") then
			c:Destroy()
		end
	end

	local arr = {}
	for uid, peer in pairs(peers) do
		arr[#arr + 1] = { uid = uid, player = peer.player }
	end
	table.sort(arr, function(a, b)
		return a.player.Name:lower() < b.player.Name:lower()
	end)

	for i, item in ipairs(arr) do
		local b = mkBtn(listFrame, item.player.Name, UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 0, 24),
			(item.uid == selectedUid) and DARK_RED or BLACK)
		b.LayoutOrder = i
		b.TextSize = 13
		b.TextXAlignment = Enum.TextXAlignment.Left
		local pad = Instance.new("UIPadding")
		pad.PaddingLeft = UDim.new(0, 8)
		pad.Parent = b
		b.Activated:Connect(function()
			selectedUid = item.uid
			refreshList()
		end)
	end

	emptyLbl.Visible = (#arr == 0)
	refreshTarget()
end

local function needTarget()
	local plr = selected()
	if not plr then
		targetLbl.Text = "escolhe um súdito na lista"
		targetLbl.TextColor3 = LIGHT_RED
	end
	return plr
end

local function sendTo(cmd)
	local plr = needTarget()
	if plr then
		Chat.send(";" .. cmd .. " " .. plr.Name:lower())
	end
end

-- botão perigoso: toca duas vezes
local function confirmable(btn, label, action)
	local armedAt = 0
	btn.Activated:Connect(function()
		local now = os.clock()
		if now - armedAt < 2 then
			armedAt = 0
			btn.Text = label
			action()
		else
			armedAt = now
			btn.Text = "Certeza?"
			task.delay(2, function()
				if armedAt == now then
					armedAt = 0
					btn.Text = label
				end
			end)
		end
	end)
end

confirmable(kickBtn, "Kick", function()
	sendTo("kick")
end)
confirmable(killBtn, "Kill", function()
	sendTo("kill")
end)

bringBtn.Activated:Connect(function()
	sendTo("bring")
end)

goBtn.Activated:Connect(function()
	local plr = needTarget()
	if not plr then return end
	local mine = LP.Character and LP.Character:FindFirstChild("HumanoidRootPart")
	local theirs = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
	if mine and theirs then
		mine.CFrame = theirs.CFrame * CFrame.new(0, 0, 3)
	end
end)

flyBtn.Activated:Connect(function()
	sendTo("fly")
end)
unflyBtn.Activated:Connect(function()
	sendTo("unfly")
end)

freezeBtn.Activated:Connect(function()
	local plr = needTarget()
	if not plr then return end
	local on = not frozen[plr.UserId]
	frozen[plr.UserId] = on or nil
	Chat.send((on and ";freeze " or ";unfreeze ") .. plr.Name:lower())
	refreshTarget()
end)

-- liga / desliga a tag OWNER
titleBtn.Activated:Connect(function()
	titleActive = not titleActive
	refreshTitleBtn()
	if titleActive then
		setTag(LP, "owner")
		lastOwnerAnnounce = os.clock()
		Chat.send(";owner on")
	else
		dropTag(LP.UserId, true)
		Chat.send(";owner off")
	end
end)

-- R: limpa quem saiu e pede pros súditos avisarem de novo
refreshBtn.Activated:Connect(function()
	for uid, peer in pairs(peers) do
		if not peer.player.Parent then
			peers[uid] = nil
			dropTag(uid, false)
		end
	end
	refreshList()
	Chat.send(";ping")
end)

-- minimizar
local minimized = false
minBtn.Activated:Connect(function()
	minimized = not minimized
	body.Visible = not minimized
	frame.Size = UDim2.new(0, 236, 0, minimized and (HEAD_H + 3) or FULL_H)
	minBtn.Text = minimized and "+" or "-"
end)

-- arrastar
local dragging, dragStart, startPos
track(header.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1
		or input.UserInputType == Enum.UserInputType.Touch then
		dragging = true
		dragStart = input.Position
		startPos = frame.Position
		input.Changed:Connect(function()
			if input.UserInputState == Enum.UserInputState.End then
				dragging = false
			end
		end)
	end
end))

track(UserInputService.InputChanged:Connect(function(input)
	if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement
		or input.UserInputType == Enum.UserInputType.Touch) then
		local d = input.Position - dragStart
		frame.Position = UDim2.new(
			startPos.X.Scale, startPos.X.Offset + d.X,
			startPos.Y.Scale, startPos.Y.Offset + d.Y
		)
	end
end))

---------------------------------------------------------------------
-- MENSAGENS DOS SÚDITOS (;title / ;hub / ;off)
---------------------------------------------------------------------
Chat.onMessage(function(plr, text)
	if plr == LP then return end
	local cmd = text:lower():match("^;(%a+)")

	-- súdito avisando que está ativo (protocolo novo ;title + antigo ;hub)
	if cmd == "title" or cmd == "hub" then
		if not peers[plr.UserId] then
			peers[plr.UserId] = { player = plr }
			setTag(plr, "lite")
			refreshList()
		end
		-- se o título OWNER está ligado, avisa o súdito novo
		if titleActive and os.clock() - lastOwnerAnnounce > 6 then
			lastOwnerAnnounce = os.clock()
			Chat.send(";owner on")
		end
	elseif cmd == "off" then
		if peers[plr.UserId] then
			peers[plr.UserId] = nil
			frozen[plr.UserId] = nil
			dropTag(plr.UserId, true)
			refreshList()
		end
	end
end)

track(Players.PlayerRemoving:Connect(function(plr)
	frozen[plr.UserId] = nil
	peers[plr.UserId] = nil
	dropTag(plr.UserId, false)
	refreshList()
end))

---------------------------------------------------------------------
-- INÍCIO
---------------------------------------------------------------------
refreshTitleBtn()
refreshList()

task.delay(3, function()
	if alive then
		Chat.send(";ping")
	end
end)

env.__ADMIN_REI_CLEANUP = function()
	commonCleanup()
	if gui then
		gui:Destroy()
	end
	env.__ADMIN_REI_CLEANUP = nil
end

print("[Admin Hub OWNER] ativo")
