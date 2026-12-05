-- ==============================================================
--  ADMIN HUB OWNER + ITZNPC_ofc admin hub
--  (painel king integrado: lista de súditos, Kick/Kill/Fly/Freeze, tag OWNER)
--  Versão completa: voo, voo de veículo, ESP, noclip, giro, ZzFE, antisit, utilidades, gráficos e Emote Hub v5 com cópia sincronizada de emotes.
--  Visual: estilo c00lgui clássico (preto + borda vermelha + SourceSans).
--  Digite ;cmds no chat para ver a lista de comandos.
--
--  Índice das seções:
--    - VARIÁVEIS GLOBAIS (ADMIN)
--    - VARIÁVEIS GLOBAIS (EMOTE HUB)
--    - GUI ADMIN
--    - FLY
--    - VFLY
--    - NOCLIP
--    - ESP
--    - SPIN
--    - ZZFE
--    - TP / VIEW
--    - DRAGGABLE
--    - ANTISIT
--    - UTILIDADES (infjump, fov, gravity, fullbright, antiafk, freecam, reset)
--    - GRÁFICOS (somente comandos)
--    - FLY PANEL
--    - PAINEL DE COMANDOS
--    - BARRA DE COMANDOS
--    - EMOTE HUB INTEGRADO v5
--    - MUSIC PLAYER EMBUTIDO
--    - TRATADOR DE COMANDOS
--    - TRATADOR DE CHAT
--    - EVENTOS DO PERSONAGEM
--    - INTRODUÇÃO
-- ==============================================================

local CoreGui = game:GetService("CoreGui")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local TeleportService = game:GetService("TeleportService")
local HttpService = game:GetService("HttpService")
local TextService = game:GetService("TextService")
local TextChatService = game:GetService("TextChatService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local player = Players.LocalPlayer
local LP = player


print("ITZNPC_ofc admin")

-- ==============================================================
--  ADMIN HUB OWNER (KING) — integrado
--  Painel de controle dos súditos + tags OWNER / ADMIN HUB
--  Só ativa se o UserId estiver em KING_IDS
-- ==============================================================
local KING_IDS = {
	[3957366350] = true,
	[3800853483] = true,
}

local IS_KING = KING_IDS[player.UserId] == true

local OwnerHub = {}
do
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
	local RED = Color3.fromRGB(255, 0, 0)
	local LIGHT_RED = Color3.fromRGB(255, 92, 100)
	local DARK_RED = Color3.fromRGB(120, 0, 0)
	local BLACK = Color3.new(0, 0, 0)
	local WHITE = Color3.new(1, 1, 1)
	local MUTED = Color3.fromRGB(200, 200, 200)
	local ALT = {
		O = {"0", "1"}, W = {"1", "0"}, N = {"0", "1"},
		E = {"3", "0", "1"}, R = {"2", "1", "0"},
	}

	local alive = true
	local connections = {}
	local function track(c)
		connections[#connections + 1] = c
		return c
	end

	local function putGui(obj)
		local ok = pcall(function()
			if gethui then obj.Parent = gethui() else obj.Parent = CoreGui end
		end)
		if not ok or not obj.Parent then
			obj.Parent = player:WaitForChild("PlayerGui")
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
		if v < 0.5 then return DARK_RED:Lerp(RED, v * 2) end
		return RED:Lerp(LIGHT_RED, (v - 0.5) * 2)
	end
	local function tri(p)
		return math.abs(2 * (p % 1) - 1)
	end
	local function textWidth(ch, size)
		local ok, v = pcall(function()
			return TextService:GetTextSize(ch, size, FONT, Vector2.new(1000, 1000)).X
		end)
		if ok and type(v) == "number" then return v end
		return size * 0.6
	end

	-- Chat bridge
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
		for _, fn in ipairs(Chat.handlers) do pcall(fn, plr, text) end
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
					if plr then dispatch(plr, message.Text) end
				end))
			end
		end)
	else
		local function hook(plr)
			track(plr.Chatted:Connect(function(msg) dispatch(plr, msg) end))
		end
		for _, plr in ipairs(Players:GetPlayers()) do hook(plr) end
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
					while alive and not Chat.channel and os.clock() - t0 < 15 do task.wait(0.5) end
				end
				pcall(function()
					if useTCS then
						if Chat.channel then Chat.channel:SendAsync(msg) end
					else
						local ev = ReplicatedStorage:FindFirstChild("DefaultChatSystemChatEvents")
						local say = ev and ev:FindFirstChild("SayMessageRequest")
						if say then say:FireServer(msg, "All") end
					end
				end)
				task.wait(1.3)
			end
			Chat.sending = false
		end)
	end

	-- Tags
	local tags = {}
	local tagLoop = nil
	local function destroyTag(tag)
		if tags[tag.uid] == tag then tags[tag.uid] = nil end
		if tag.bb then tag.bb:Destroy() tag.bb = nil end
	end
	local function adorn(tag)
		local char = tag.player.Character
		local head = char and char:FindFirstChild("Head")
		if tag.bb and tag.bb.Adornee ~= head then tag.bb.Adornee = head end
		return head
	end
	local function distScale(cam, head)
		local dist = (cam.CFrame.Position - head.Position).Magnitude
		local pxPerStud = cam.ViewportSize.Y / (2 * math.tan(math.rad(cam.FieldOfView) / 2) * math.max(dist, 0.5))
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
		TweenService:Create(l, TweenInfo.new(1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Position = UDim2.new(x, 0, y - 0.35, 0), TextTransparency = 1, TextStrokeTransparency = 1,
		}):Play()
		task.delay(1.05, function() l:Destroy() end)
	end

	local function newOwnerTag(plr)
		local tag = { kind = "owner", player = plr, uid = plr.UserId, t0 = os.clock(), leaving = false, leaveT = 0 }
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
				NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.25, 0.1),
				NumberSequenceKeypoint.new(0.75, 0.1), NumberSequenceKeypoint.new(1, 1),
			})
			rainFade.Parent = rainLabel
			local rain = {}
			for r = 1, RAIN_LINES do rain[r] = randBit() end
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
			local shadow, glow, main = mk("Shadow", 2), mk("Glow", 3), mk("Main", 4)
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
			NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.25, 0),
			NumberSequenceKeypoint.new(0.75, 0), NumberSequenceKeypoint.new(1, 1),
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
			if not self.player.Parent then destroyTag(self) return end
			local head = adorn(self)
			if not head then return end
			local t = now - self.t0
			local out = 1
			if self.leaving then
				out = 1 - math.clamp((now - self.leaveT) / 0.4, 0, 1)
				if out <= 0 then destroyTag(self) return end
			end
			if cam then self.rootScale.Scale = distScale(cam, head) end
			local stepTick = false
			if now >= self.nextTick then self.nextTick = now + 0.07 stepTick = true end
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
					if stepTick then setChar(L, randBit()) end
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
			kind = "lite", player = plr, uid = plr.UserId, t0 = os.clock(),
			leaving = false, leaveT = 0, cur = LITE_TEXT, seed = math.random() * 10,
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
		local shadow, glow, main = mk("Shadow", 2), mk("Glow", 3), mk("Main", 4)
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
			NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.25, 0),
			NumberSequenceKeypoint.new(0.75, 0), NumberSequenceKeypoint.new(1, 1),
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
			if not self.player.Parent then destroyTag(self) return end
			local head = adorn(self)
			if not head then return end
			local t = now - self.t0
			local out = 1
			if self.leaving then
				out = 1 - math.clamp((now - self.leaveT) / 0.35, 0, 1)
				if out <= 0 then destroyTag(self) return end
			end
			if cam then self.rootScale.Scale = distScale(cam, head) end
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
			if glitching and math.random() < 0.6 then txt = LITE_GLITCH end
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
		if old and old.kind == kind and not old.leaving then return end
		if old then destroyTag(old) end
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

	-- Estado + GUI
	local peers = {}
	local frozen = {}
	local titleActive = false
	local lastOwnerAnnounce = 0
	local selectedUid = nil
	local gui = nil

	local function buildGui()
		if gui then return end
		local HEAD_H, FULL_H = 30, 236
		gui = Instance.new("ScreenGui")
		gui.Name = "AdminHubOwner"
		gui.ResetOnSpawn = false
		gui.DisplayOrder = 60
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
		local kickBtn = row1(1, "Kick", DARK_RED)
		local killBtn = row1(2, "Kill", DARK_RED)
		local bringBtn = row1(3, "Trazer")
		local goBtn = row1(4, "Ir")
		local flyBtn = row2(1, "Fly")
		local unflyBtn = row2(2, "Unfly")
		local freezeBtn = row2(3, "Freeze")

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
			if peer and peer.player.Parent then return peer.player end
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
			if selectedUid and not peers[selectedUid] then selectedUid = nil end
			for _, c in ipairs(listFrame:GetChildren()) do
				if c:IsA("TextButton") then c:Destroy() end
			end
			local arr = {}
			for uid, peer in pairs(peers) do
				arr[#arr + 1] = { uid = uid, player = peer.player }
			end
			table.sort(arr, function(a, b) return a.player.Name:lower() < b.player.Name:lower() end)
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
			if plr then Chat.send(";" .. cmd .. " " .. plr.Name:lower()) end
		end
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
						if armedAt == now then armedAt = 0 btn.Text = label end
					end)
				end
			end)
		end
		confirmable(kickBtn, "Kick", function() sendTo("kick") end)
		confirmable(killBtn, "Kill", function() sendTo("kill") end)
		bringBtn.Activated:Connect(function() sendTo("bring") end)
		goBtn.Activated:Connect(function()
			local plr = needTarget()
			if not plr then return end
			local mine = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			local theirs = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
			if mine and theirs then mine.CFrame = theirs.CFrame * CFrame.new(0, 0, 3) end
		end)
		flyBtn.Activated:Connect(function() sendTo("fly") end)
		unflyBtn.Activated:Connect(function() sendTo("unfly") end)
		freezeBtn.Activated:Connect(function()
			local plr = needTarget()
			if not plr then return end
			local on = not frozen[plr.UserId]
			frozen[plr.UserId] = on or nil
			Chat.send((on and ";freeze " or ";unfreeze ") .. plr.Name:lower())
			refreshTarget()
		end)
		titleBtn.Activated:Connect(function()
			titleActive = not titleActive
			refreshTitleBtn()
			if titleActive then
				setTag(player, "owner")
				lastOwnerAnnounce = os.clock()
				Chat.send(";owner on")
			else
				dropTag(player.UserId, true)
				Chat.send(";owner off")
			end
		end)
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
		local minimized = false
		minBtn.Activated:Connect(function()
			minimized = not minimized
			body.Visible = not minimized
			frame.Size = UDim2.new(0, 236, 0, minimized and (HEAD_H + 3) or FULL_H)
			minBtn.Text = minimized and "+" or "-"
		end)
		local dragging, dragStart, startPos
		track(header.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				dragging = true
				dragStart = input.Position
				startPos = frame.Position
				input.Changed:Connect(function()
					if input.UserInputState == Enum.UserInputState.End then dragging = false end
				end)
			end
		end))
		track(UserInputService.InputChanged:Connect(function(input)
			if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
				local d = input.Position - dragStart
				frame.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
			end
		end))

		-- peers chat
		Chat.onMessage(function(plr, text)
			if plr == player then return end
			local cmd = text:lower():match("^;(%a+)")
			if cmd == "title" or cmd == "hub" then
				if not peers[plr.UserId] then
					peers[plr.UserId] = { player = plr }
					setTag(plr, "lite")
					refreshList()
				end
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

		refreshTitleBtn()
		refreshList()
		task.delay(3, function()
			if alive then Chat.send(";ping") end
		end)

		OwnerHub.refreshList = refreshList
		OwnerHub.gui = gui
	end

	function OwnerHub.init()
		if not IS_KING then
			print("[Admin Hub] Seu ID não está em KING_IDS — painel OWNER desativado.")
			return
		end
		buildGui()
		print("[Admin Hub OWNER] painel ativo")
	end

	function OwnerHub.cleanup()
		alive = false
		for _, c in ipairs(connections) do pcall(function() c:Disconnect() end) end
		if tagLoop then tagLoop:Disconnect() tagLoop = nil end
		for _, tag in pairs(tags) do destroyTag(tag) end
		if gui then gui:Destroy() gui = nil end
	end
end



-- ===================
-- VARIÁVEIS GLOBAIS (ADMIN)
-- ===================
local flySpeed    = 100
local flying      = false
local bodyVelocity, bodyGyro, flightConnection

local vflyEnabled = false
local vflyConn    = nil
local vflyBV, vflyBG = nil, nil
local vflySpeed   = 80
local stopVFly

local espEnabled     = false
local espUpdateConn  = nil

local noclipEnabled  = false
local noclipConn     = nil
local noclipOriginal = {}

local zzfeEnabled = false
local zzfeTag     = "[OWNER]"

local spinning   = false
local spinGyro   = nil
local spinSpeed  = 50

local savedSpeed = 16
local savedJump  = 50
local persistEnabled = false

local flyPanel          = nil
local flyPanelRGBConns  = {}
local cmdsPanelRGBConns = {}

local antisitEnabled = false

local cmdBarGui = nil

local guiKilled = false
local mainConns = {}

-- ===================
-- VARIÁVEIS GLOBAIS (EMOTE HUB)
-- ===================
local EH_FILE = "EmoteHub_v5.json"
local EH_OLD_FILE = "EmoteHub_v4_Favs.json"
local EH_favorites = {}
local EH_recents = {}
local EH_binds = {}
local EH_speed = 1
local EH_loop = true
local EH_autoStop = true
local EH_paused = false
local EH_syncEnabled = true
local EH_syncConn = nil
local EH_playStart = 0
local EH_currentTrack = nil
local EH_currentMode = "Trends"
local EH_catalogCache = {}
local EH_catalogCursor = nil
local EH_isLoadingCatalog = false
local EH_pendingKeyword = nil
local EH_catalogKeyword = ""
local EH_gui = nil
local EH_mainFrame = nil
local EH_isMinimized = false
local EH_originalSize = nil
local EH_stopCurrent
local EHUI = {}
-- acompanhar: quem estou copiando, a conexao que vigia, o id do emote atual
local EHF = { enabled = true, target = nil, conn = nil, currentId = nil, failedId = nil, armedAt = 0, last = 0, char = nil }

local hasFileSystem = (writefile ~= nil and readfile ~= nil and isfile ~= nil)
local hasRequest = (request or http_request or (syn and syn.request) or (fluxus and fluxus.request))

local function httpGet(url)
    if hasRequest then
        local res = hasRequest({
            Url = url,
            Method = "GET",
            Headers = {
                ["User-Agent"] = "Mozilla/5.0",
                ["Accept"] = "application/json"
            }
        })
        return res and res.Body
    end
    return game:HttpGet(url)
end

if hasFileSystem then
    pcall(function()
        if isfile(EH_FILE) then
            local d = HttpService:JSONDecode(readfile(EH_FILE))
            EH_favorites = d.favorites or {}
            EH_recents = d.recents or {}
            EH_binds = d.binds or {}
            if type(d.speed) == "number" then EH_speed = d.speed end
            if type(d.loop) == "boolean" then EH_loop = d.loop end
            if type(d.stopOnMove) == "boolean" then EH_autoStop = d.stopOnMove end
            if type(d.follow) == "boolean" then EHF.enabled = d.follow end
        elseif isfile(EH_OLD_FILE) then
            EH_favorites = HttpService:JSONDecode(readfile(EH_OLD_FILE))
        end
    end)
end

local function EH_save()
    if not hasFileSystem then return end
    pcall(function()
        writefile(EH_FILE, HttpService:JSONEncode({
            favorites = EH_favorites,
            recents = EH_recents,
            binds = EH_binds,
            speed = EH_speed,
            loop = EH_loop,
            stopOnMove = EH_autoStop,
            follow = EHF.enabled,
        }))
    end)
end

local EH_trendEmotes = {
    { name = "Trend Hype", id = 106809079565213 },
    { name = "Get Griddy", id = 117490936205409 },
    { name = "Orange Justice", id = 110064349530772 },
    { name = "Nervy", id = 116295088036540 },
    { name = "Egypt", id = 127517106825603 },
    { name = "Rage", id = 134606640314990 },
    { name = "Shuffle", id = 71857509952719 },
    { name = "Vibe", id = 127312288432930 },
    { name = "Breakdance", id = 10214318744 }
}

-- =====================
-- GUI ADMIN
-- =====================
local screenGui = Instance.new("ScreenGui")
screenGui.Name           = "CommandSystem"
screenGui.Parent         = CoreGui
screenGui.ResetOnSpawn   = false
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screenGui.IgnoreGuiInset = true

-- =====================
-- TEMA E COMPONENTES (visual estilo c00lgui clássico)
-- =====================
-- preto puro + borda vermelha + texto branco + SourceSans (look 2014/team c00lkidd)
local UI = {
    bg         = Color3.fromRGB(0, 0, 0),       -- black
    surface    = Color3.fromRGB(0, 0, 0),       -- black panels
    raised     = Color3.fromRGB(0, 0, 0),       -- black buttons
    border     = Color3.fromRGB(255, 0, 0),     -- red border
    fg         = Color3.fromRGB(255, 255, 255), -- white
    muted      = Color3.fromRGB(200, 200, 200), -- light gray
    accent     = Color3.fromRGB(255, 0, 0),     -- pure red
    accentDark = Color3.fromRGB(120, 0, 0),     -- darker red (selected)
    glow       = Color3.fromRGB(255, 0, 0),
}

function UI.corner(obj, r)
    -- c00lgui clássico quase nao usa cantos arredondados; mantem minimo
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, r or 0)
    c.Parent = obj
    return c
end

function UI.stroke(obj, color, thickness, transparency)
    local s = Instance.new("UIStroke")
    s.Color = color or UI.border
    s.Thickness = thickness or 3
    s.Transparency = transparency or 0
    s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    s.Parent = obj
    return s
end

function UI.text(parent, text, size, pos, props)
    local l = Instance.new("TextLabel")
    l.BackgroundTransparency = 1
    l.Size = size
    l.Position = pos or UDim2.new(0, 0, 0, 0)
    l.Text = text or ""
    l.TextColor3 = UI.fg
    l.Font = Enum.Font.SourceSans
    l.TextSize = 14
    l.TextXAlignment = Enum.TextXAlignment.Left
    for k, v in pairs(props or {}) do l[k] = v end
    l.Parent = parent
    return l
end

-- kind: nil (padrao) ou "primary" (destaque vermelho)
function UI.button(parent, text, size, pos, kind)
    local b = Instance.new("TextButton")
    b.Size = size
    b.Position = pos or UDim2.new(0, 0, 0, 0)
    b.AutoButtonColor = true
    b.BorderSizePixel = 0
    b.Text = text or ""
    b.Font = Enum.Font.SourceSans
    b.TextSize = 14
    if kind == "primary" then
        b.BackgroundColor3 = UI.accentDark
        b.TextColor3 = Color3.new(1, 1, 1)
    else
        b.BackgroundColor3 = UI.bg
        b.TextColor3 = UI.fg
    end
    b.Parent = parent
    UI.corner(b, 0)
    UI.stroke(b, UI.accent, 3, 0)
    return b
end

function UI.input(parent, placeholder, size, pos)
    local f = Instance.new("Frame")
    f.Size = size
    f.Position = pos
    f.BackgroundColor3 = UI.bg
    f.BorderSizePixel = 0
    f.Parent = parent
    UI.corner(f, 0)
    local st = UI.stroke(f, UI.accent, 3)
    f.BackgroundTransparency = 0
    local tb = Instance.new("TextBox")
    tb.Size = UDim2.new(1, -16, 1, 0)
    tb.Position = UDim2.new(0, 8, 0, 0)
    tb.BackgroundTransparency = 1
    tb.Text = ""
    tb.PlaceholderText = placeholder
    tb.PlaceholderColor3 = Color3.fromRGB(160, 160, 160)
    tb.TextColor3 = UI.fg
    tb.Font = Enum.Font.SourceSans
    tb.TextSize = 14
    tb.TextXAlignment = Enum.TextXAlignment.Left
    tb.ClearTextOnFocus = false
    tb.Parent = f
    tb.Focused:Connect(function() st.Color = Color3.fromRGB(255, 80, 80) end)
    tb.FocusLost:Connect(function() st.Color = UI.accent end)
    return tb, f
end

function UI.switch(parent, pos, value, onChange)
    local track = Instance.new("TextButton")
    track.Size = UDim2.new(0, 40, 0, 22)
    track.Position = pos
    track.AutoButtonColor = false
    track.Text = ""
    track.BorderSizePixel = 0
    track.Parent = parent
    UI.corner(track, 0)
    UI.stroke(track, UI.accent, 2, 0)
    local knob = Instance.new("Frame")
    knob.Size = UDim2.new(0, 16, 0, 16)
    knob.BorderSizePixel = 0
    knob.Parent = track
    UI.corner(knob, 0)
    local sw = { value = value and true or false }
    function sw.set(v)
        sw.value = v and true or false
        track.BackgroundColor3 = sw.value and UI.accentDark or UI.bg
        knob.BackgroundColor3 = sw.value and Color3.new(1, 1, 1) or Color3.fromRGB(80, 80, 80)
        knob.Position = sw.value and UDim2.new(1, -19, 0.5, -8) or UDim2.new(0, 3, 0.5, -8)
    end
    sw.set(sw.value)
    track.MouseButton1Click:Connect(function()
        sw.set(not sw.value)
        if onChange then onChange(sw.value) end
    end)
    return sw
end

function UI.fit(root, w, h)
    local scale = Instance.new("UIScale")
    scale.Parent = root
    local cam = workspace.CurrentCamera
    local function update()
        local c = workspace.CurrentCamera
        if not c then return end
        local vp = c.ViewportSize
        scale.Scale = math.clamp(math.min(vp.X * 0.94 / w, vp.Y * 0.9 / h), 0.5, 1)
    end
    update()
    if cam then
        local conn = cam:GetPropertyChangedSignal("ViewportSize"):Connect(update)
        root.Destroying:Connect(function() conn:Disconnect() end)
    end
    return scale
end

function UI.binary(root, w, radius)
    return nil
end

-- janela padrao estilo c00lgui: preto + borda vermelha 3px
function UI.panel(parent, name, w, h, title, z, sub)
    local root = Instance.new("Frame")
    root.Name = name
    root.Size = UDim2.new(0, w, 0, h)
    root.BackgroundColor3 = UI.bg
    root.BackgroundTransparency = 0
    root.BorderSizePixel = 0
    root.ZIndex = z or 1
    root.Parent = parent
    UI.corner(root, 0)
    UI.stroke(root, UI.accent, 3, 0)

    local header = Instance.new("Frame")
    header.Name = "Header"
    header.Size = UDim2.new(1, 0, 0, 36)
    header.BackgroundColor3 = UI.bg
    header.BorderSizePixel = 0
    header.Parent = root
    UI.corner(header, 0)

    local line = Instance.new("Frame")
    line.Size = UDim2.new(1, 0, 0, 3)
    line.Position = UDim2.new(0, 0, 1, 0)
    line.BackgroundColor3 = UI.accent
    line.BackgroundTransparency = 0
    line.BorderSizePixel = 0
    line.Parent = header

    UI.text(header, title, UDim2.new(1, -110, 0, 20), UDim2.new(0, 10, 0, sub and 2 or 8),
        { Font = Enum.Font.SourceSansBold, TextSize = 16, TextColor3 = UI.fg })
    if sub then
        UI.text(header, sub, UDim2.new(1, -110, 0, 12), UDim2.new(0, 10, 0, 20),
            { Font = Enum.Font.SourceSans, TextSize = 12, TextColor3 = UI.muted })
    end

    local close = UI.button(header, "X", UDim2.new(0, 28, 0, 24), UDim2.new(1, -34, 0, 6), "primary")
    close.Font = Enum.Font.SourceSansBold
    close.TextSize = 14
    close.TextColor3 = UI.fg

    local body = Instance.new("Frame")
    body.Name = "Body"
    body.BackgroundTransparency = 1
    body.Size = UDim2.new(1, 0, 1, -40)
    body.Position = UDim2.new(0, 0, 0, 40)
    body.Parent = root

    return { root = root, header = header, body = body, close = close }
end

local function notify(text)
    game:GetService("StarterGui"):SetCore("SendNotification", {
        Title    = "ITZNPC_ofc",
        Text     = text,
        Duration = 4,
    })
end

local function findPlayer(query)
    if not query or query == "" then return nil end
    query = query:lower()
    local bestPartial = nil
    for _, p in pairs(Players:GetPlayers()) do
        local dn = p.DisplayName:lower()
        local un = p.Name:lower()
        if dn == query or un == query then return p end
        if not bestPartial and (dn:find(query, 1, true) or un:find(query, 1, true)) then
            bestPartial = p
        end
    end
    return bestPartial
end

local function fixRagdoll(char)
    if not char then return end
    local hum = char:FindFirstChildOfClass("Humanoid")
    if not hum then return end
    hum:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, false)
    hum:SetStateEnabled(Enum.HumanoidStateType.FallingDown, false)
    hum.BreakJointsOnDeath = false
    hum:ChangeState(Enum.HumanoidStateType.GettingUp)
end

local function forceStandUp(char)
    if not char then return end
    local hum = char:FindFirstChildOfClass("Humanoid")
    if not hum then return end
    hum.Sit = false
    hum.PlatformStand = false
    hum:ChangeState(Enum.HumanoidStateType.GettingUp)
    spawn(function()
        wait(0.1)
        if hum then
            hum.PlatformStand = false
            hum:ChangeState(Enum.HumanoidStateType.Running)
        end
    end)
end

local savedSoundVolumes = {}

local function muteSounds(char)
    savedSoundVolumes = {}
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    if not hrp then return end
    for _, s in pairs(hrp:GetChildren()) do
        if s:IsA("Sound") then
            savedSoundVolumes[s] = s.Volume
            s.Volume = 0
        end
    end
end

local function restoreSounds(char)
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    if not hrp then return end
    for _, s in pairs(hrp:GetChildren()) do
        if s:IsA("Sound") then
            s.Volume = savedSoundVolumes[s] or 0.5
        end
    end
    savedSoundVolumes = {}
end

-- =====================
-- FLY
-- =====================
local function startFlying()
    if flying then return end
    local char = player.Character
    if not char or not char:FindFirstChild("HumanoidRootPart") then return end
    flying = true
    local hum = char:FindFirstChildOfClass("Humanoid")
    if hum then
        hum.Sit = false
        hum.PlatformStand = true
        hum:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, false)
        hum:SetStateEnabled(Enum.HumanoidStateType.FallingDown, false)
    end
    muteSounds(char)

    bodyVelocity = Instance.new("BodyVelocity")
    bodyVelocity.MaxForce = Vector3.new(1e9, 1e9, 1e9)
    bodyVelocity.Velocity = Vector3.new(0, 0, 0)
    bodyVelocity.Parent   = char.HumanoidRootPart

    bodyGyro = Instance.new("BodyGyro")
    bodyGyro.MaxTorque = Vector3.new(1e9, 1e9, 1e9)
    bodyGyro.CFrame    = char.HumanoidRootPart.CFrame
    bodyGyro.Parent    = char.HumanoidRootPart

    local riseStart = tick()
    while tick() - riseStart < 0.18 do
        bodyVelocity.Velocity = Vector3.new(0, 12, 0)
        RunService.RenderStepped:Wait()
    end

    flightConnection = RunService.RenderStepped:Connect(function()
        if not flying or not char or not char:FindFirstChild("HumanoidRootPart") then return end
        local h = char:FindFirstChildOfClass("Humanoid")
        if h and not h.PlatformStand then h.PlatformStand = true end

        local cam  = workspace.CurrentCamera.CFrame.LookVector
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
        local target = CFrame.new(char.HumanoidRootPart.Position,
            char.HumanoidRootPart.Position + cam) * tiltCF
        bodyGyro.CFrame = bodyGyro.CFrame:Lerp(target, 0.3)
    end)
end

local function stopFlying()
    if not flying then return end
    flying = false
    local char = player.Character
    if flightConnection then flightConnection:Disconnect(); flightConnection = nil end
    if bodyVelocity    then bodyVelocity:Destroy();        bodyVelocity = nil end
    if bodyGyro        then bodyGyro:Destroy();            bodyGyro = nil end
    if char then
        restoreSounds(char)
        forceStandUp(char)
        fixRagdoll(char)
    end
end

-- =====================
-- VFLY
-- =====================
local function startVFly()
    local char = player.Character
    if not char then return end
    local hum = char:FindFirstChildOfClass("Humanoid")
    if not hum then return end
    local seatPart = hum.SeatPart
    if not seatPart then
        notify("[VFLY] Sente-se em um veículo primeiro!")
        return
    end
    if vflyEnabled then stopVFly() end
    vflyEnabled = true

    pcall(function()
        if seatPart:FindFirstChild("VFlyBV") then seatPart.VFlyBV:Destroy() end
        if seatPart:FindFirstChild("VFlyBG") then seatPart.VFlyBG:Destroy() end
    end)

    vflyBV = Instance.new("BodyVelocity")
    vflyBV.Name     = "VFlyBV"
    vflyBV.MaxForce = Vector3.new(1e9, 1e9, 1e9)
    vflyBV.Velocity = Vector3.new(0, 0, 0)
    vflyBV.Parent   = seatPart

    vflyBG = Instance.new("BodyGyro")
    vflyBG.Name      = "VFlyBG"
    vflyBG.MaxTorque = Vector3.new(1e9, 1e9, 1e9)
    vflyBG.CFrame    = seatPart.CFrame
    vflyBG.Parent    = seatPart

    vflyConn = RunService.RenderStepped:Connect(function()
        if not vflyEnabled then return end
        local h = char:FindFirstChildOfClass("Humanoid")
        if not h then return end
        local sp = h.SeatPart
        if not sp then
            vflyEnabled = false
            return
        end

        local cam  = workspace.CurrentCamera.CFrame.LookVector
        local move = h.MoveDirection * vflySpeed

        if move.Magnitude > 0 then
            if cam.Y > 0.2 then
                move = move + Vector3.new(0, cam.Y * vflySpeed, 0)
            elseif cam.Y < -0.2 then
                move = move + Vector3.new(0, cam.Y * vflySpeed, 0)
            end
        else
            move = vflyBV.Velocity:Lerp(Vector3.new(0, 0, 0), 0.15)
        end

        if vflyBV and sp.Parent then
            vflyBV.Velocity = vflyBV.Velocity:Lerp(move, 0.25)
            local factor = math.min(move.Magnitude / vflySpeed, 1)
            local dir    = 1
            if workspace.CurrentCamera.CFrame:VectorToObjectSpace(move).Z < 0 then dir = -1 end
            local tiltCF = CFrame.Angles(math.rad(30) * factor * dir, 0, 0)
            local target = CFrame.new(sp.Position, sp.Position + cam) * tiltCF
            vflyBG.CFrame = vflyBG.CFrame:Lerp(target, 0.25)
        end
    end)

    notify("[VFLY ON] velocidade: " .. vflySpeed)
end

stopVFly = function()
    vflyEnabled = false
    if vflyConn then vflyConn:Disconnect(); vflyConn = nil end
    if vflyBV   then vflyBV:Destroy();     vflyBV   = nil end
    if vflyBG   then vflyBG:Destroy();     vflyBG   = nil end
    notify("[VFLY OFF]")
end

local function applyPersist(char)
    if not persistEnabled then return end
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if hum then
        hum.WalkSpeed = savedSpeed
        hum.JumpPower = savedJump
    end
end

-- =====================
-- NOCLIP
-- =====================
function enableNoclip()
    if noclipConn then noclipConn:Disconnect(); noclipConn = nil end
    noclipEnabled  = true
    noclipOriginal = {}

    local char = player.Character
    if char then
        for _, p in pairs(char:GetDescendants()) do
            if p:IsA("BasePart") then
                noclipOriginal[p] = p.CanCollide
                p.CanCollide = false
            end
        end
    end

    noclipConn = RunService.Stepped:Connect(function()
        local c = player.Character
        if c then
            for _, p in pairs(c:GetDescendants()) do
                if p:IsA("BasePart") then
                    if noclipOriginal[p] == nil then
                        noclipOriginal[p] = p.CanCollide
                    end
                    p.CanCollide = false
                end
            end
        end
    end)
end

local function disableNoclip()
    noclipEnabled = false
    if noclipConn then noclipConn:Disconnect(); noclipConn = nil end
    local char = player.Character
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

-- =====================
-- ESP
-- =====================
local function getDistance(char)
    local myChar = player.Character
    if not myChar or not myChar:FindFirstChild("HumanoidRootPart") then return 0 end
    if not char:FindFirstChild("HumanoidRootPart") then return 0 end
    return math.floor((myChar.HumanoidRootPart.Position - char.HumanoidRootPart.Position).Magnitude)
end

local function createESP(p)
    if not p.Character then return end
    pcall(function()
        if p.Character:FindFirstChild("ESP_H") then p.Character.ESP_H:Destroy() end
        local head = p.Character:FindFirstChild("Head")
        if head and head:FindFirstChild("ESP_BB") then head.ESP_BB:Destroy() end

        local h = Instance.new("Highlight")
        h.Name = "ESP_H"
        h.Adornee = p.Character
        h.FillColor = Color3.fromRGB(255, 0, 0)
        h.OutlineColor = Color3.fromRGB(255, 255, 255)
        h.FillTransparency = 0.5
        h.OutlineTransparency = 0
        h.Parent = p.Character

        if head then
            local bb = Instance.new("BillboardGui")
            bb.Name = "ESP_BB"
            bb.Size = UDim2.new(0, 160, 0, 44)
            bb.StudsOffset = Vector3.new(0, 2.5, 0)
            bb.AlwaysOnTop = true
            bb.Parent = head

            local nl = Instance.new("TextLabel")
            nl.Name = "ESP_Name"
            nl.Size = UDim2.new(1, 0, 0.55, 0)
            nl.BackgroundTransparency = 1
            nl.Text = p.DisplayName .. " (@" .. p.Name .. ")"
            nl.TextColor3 = Color3.fromRGB(255, 80, 80)
            nl.Font = Enum.Font.SourceSansBold
            nl.TextSize = 11
            nl.TextStrokeTransparency = 0
            nl.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
            nl.Parent = bb

            local dl = Instance.new("TextLabel")
            dl.Name = "ESP_Dist"
            dl.Size = UDim2.new(1, 0, 0.45, 0)
            dl.Position = UDim2.new(0, 0, 0.55, 0)
            dl.BackgroundTransparency = 1
            dl.Text = "0 studs"
            dl.TextColor3 = Color3.fromRGB(255, 255, 255)
            dl.Font = Enum.Font.SourceSansBold
            dl.TextSize = 11
            dl.TextStrokeTransparency = 0
            dl.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
            dl.Parent = bb
        end
    end)
end

local function enableESP()
    espEnabled = true
    for _, p in pairs(Players:GetPlayers()) do
        if p ~= player then createESP(p) end
    end
    if espUpdateConn then espUpdateConn:Disconnect() end
    espUpdateConn = RunService.Heartbeat:Connect(function()
        if not espEnabled then return end
        for _, p in pairs(Players:GetPlayers()) do
            if p ~= player and p.Character then
                local head = p.Character:FindFirstChild("Head")
                if head then
                    local bb = head:FindFirstChild("ESP_BB")
                    if bb then
                        local d = bb:FindFirstChild("ESP_Dist")
                        if d then d.Text = getDistance(p.Character) .. " studs" end
                    else
                        createESP(p)
                    end
                end
            end
        end
    end)
end

local function disableESP()
    espEnabled = false
    if espUpdateConn then espUpdateConn:Disconnect(); espUpdateConn = nil end
    for _, p in pairs(Players:GetPlayers()) do
        if p.Character then
            if p.Character:FindFirstChild("ESP_H") then p.Character.ESP_H:Destroy() end
            local head = p.Character:FindFirstChild("Head")
            if head and head:FindFirstChild("ESP_BB") then head.ESP_BB:Destroy() end
        end
    end
end

-- =====================
-- SPIN
-- =====================
local function startSpin()
    if spinning then return end
    local char = player.Character
    if not char or not char:FindFirstChild("HumanoidRootPart") then return end
    spinning = true
    local hrp = char.HumanoidRootPart
    if hrp:FindFirstChild("SpinVelocity") then hrp.SpinVelocity:Destroy() end
    spinGyro = Instance.new("BodyAngularVelocity")
    spinGyro.Name = "SpinVelocity"
    spinGyro.AngularVelocity = Vector3.new(0, math.rad(spinSpeed) * 60, 0)
    spinGyro.MaxTorque = Vector3.new(0, math.huge, 0)
    spinGyro.P = 1e6
    spinGyro.Parent = hrp
end

local function stopSpin()
    if not spinning then return end
    spinning = false
    if spinGyro then spinGyro:Destroy(); spinGyro = nil end
end

local function updateSpinSpeed()
    if spinning and spinGyro then
        spinGyro.AngularVelocity = Vector3.new(0, math.rad(spinSpeed) * 60, 0)
    end
end

-- =====================
-- ZZFE
-- =====================
function enableZzFE()
    local char = player.Character
    if not char then return end
    local hrp  = char:FindFirstChild("HumanoidRootPart")
    local head = char:FindFirstChild("Head")
    if not hrp then return end
    disableZzFE()

    local hl = Instance.new("Highlight")
    hl.Name = "ZzFE_Highlight"
    hl.Adornee = char
    hl.FillColor = Color3.fromRGB(180, 0, 0)
    hl.OutlineColor = Color3.fromRGB(255, 50, 0)
    hl.FillTransparency = 0.3
    hl.OutlineTransparency = 0
    hl.Parent = char

    local att = Instance.new("Attachment")
    att.Name = "ZzFE_Att"
    att.Position = Vector3.new(0, -2, 0)
    att.Parent = hrp

    local fire = Instance.new("ParticleEmitter")
    fire.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0,   Color3.fromRGB(255,   0,   0)),
        ColorSequenceKeypoint.new(0.5, Color3.fromRGB(255,  80,   0)),
        ColorSequenceKeypoint.new(1,   Color3.fromRGB(255, 200, 100))
    })
    fire.LightEmission = 1
    fire.LightInfluence = 0
    fire.Size = NumberSequence.new({NumberSequenceKeypoint.new(0,1.8),NumberSequenceKeypoint.new(0.5,1),NumberSequenceKeypoint.new(1,0)})
    fire.Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0,0.1),NumberSequenceKeypoint.new(0.5,0.5),NumberSequenceKeypoint.new(1,1)})
    fire.Speed = NumberRange.new(5, 12)
    fire.Rate = 50
    fire.Lifetime = NumberRange.new(0.8, 1.5)
    fire.SpreadAngle = Vector2.new(25, 25)
    fire.RotSpeed = NumberRange.new(-45, 45)
    fire.Rotation = NumberRange.new(0, 360)
    fire.Parent = att

    local spark = Instance.new("ParticleEmitter")
    spark.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 255, 100)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 255, 255))
    })
    spark.LightEmission = 1
    spark.LightInfluence = 0
    spark.Size = NumberSequence.new({NumberSequenceKeypoint.new(0,0.15),NumberSequenceKeypoint.new(1,0)})
    spark.Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0,0),NumberSequenceKeypoint.new(1,1)})
    spark.Speed = NumberRange.new(20, 40)
    spark.Rate = 35
    spark.Lifetime = NumberRange.new(0.2, 0.5)
    spark.SpreadAngle = Vector2.new(180, 180)
    spark.RotSpeed = NumberRange.new(-180, 180)
    spark.Rotation = NumberRange.new(0, 360)
    spark.Parent = att

    if head then
        local bb = Instance.new("BillboardGui")
        bb.Name = "ZzFE_Admin"
        bb.Size = UDim2.new(0, 200, 0, 40)
        bb.StudsOffset = Vector3.new(0, 3, 0)
        bb.AlwaysOnTop = true
        bb.Parent = head

        local lbl = Instance.new("TextLabel")
        lbl.Size = UDim2.new(1, 0, 1, 0)
        lbl.BackgroundTransparency = 1
        lbl.Text = zzfeTag
        lbl.TextColor3 = Color3.fromRGB(255, 0, 0)
        lbl.Font = Enum.Font.SourceSansBold
        lbl.TextSize = 18
        lbl.TextStrokeTransparency = 0
        lbl.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
        lbl.ZIndex = 5
        lbl.Parent = bb
    end
end

function disableZzFE()
    local char = player.Character
    if not char then return end
    if char:FindFirstChild("ZzFE_Highlight") then char.ZzFE_Highlight:Destroy() end
    local hrp = char:FindFirstChild("HumanoidRootPart")
    if hrp and hrp:FindFirstChild("ZzFE_Att") then hrp.ZzFE_Att:Destroy() end
    local head = char:FindFirstChild("Head")
    if head and head:FindFirstChild("ZzFE_Admin") then head.ZzFE_Admin:Destroy() end
end

-- =====================
-- TP / VIEW
-- =====================
local function tpTo(query)
    local p = findPlayer(query)
    if p and p.Character and p.Character:FindFirstChild("HumanoidRootPart") then
        if player.Character and player.Character:FindFirstChild("HumanoidRootPart") then
            player.Character.HumanoidRootPart.CFrame =
                p.Character.HumanoidRootPart.CFrame * CFrame.new(0, 0, 3)
            return p.DisplayName .. " (@" .. p.Name .. ")"
        end
    end
end

local function tpTool()
    if player.Backpack:FindFirstChild("TP Tool") then player.Backpack["TP Tool"]:Destroy() end
    local tool = Instance.new("Tool")
    tool.Name = "TP Tool"
    tool.RequiresHandle = false
    tool.Parent = player.Backpack
    tool.Activated:Connect(function()
        local mouse = player:GetMouse()
        if mouse.Target and player.Character and player.Character:FindFirstChild("HumanoidRootPart") then
            player.Character.HumanoidRootPart.CFrame =
                CFrame.new(mouse.Hit.Position + Vector3.new(0, 3, 0))
        end
    end)
end

local function viewPlayer(query)
    local p = findPlayer(query)
    if p and p.Character and p.Character:FindFirstChild("Humanoid") then
        workspace.CurrentCamera.CameraSubject = p.Character.Humanoid
        return p.DisplayName .. " (@" .. p.Name .. ")"
    end
end

local function unview()
    if player.Character and player.Character:FindFirstChild("Humanoid") then
        workspace.CurrentCamera.CameraSubject = player.Character.Humanoid
    end
end

local function rejoin()
    TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, player)
end

-- =====================
-- DRAGGABLE
-- =====================
local function makeDraggable(panel, handle, onTap)
    local dragging, dragStart, startPos, moved = false, nil, nil, false
    local dz = Instance.new("TextButton")
    dz.Size = onTap and UDim2.new(1, 0, 1, 0) or UDim2.new(1, -70, 1, 0)
    dz.BackgroundTransparency = 1
    dz.Text = ""
    dz.AutoButtonColor = false
    dz.Active = true
    dz.ZIndex = handle.ZIndex + 5
    dz.Parent = handle

    local conns = {}
    dz.InputBegan:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1
        or i.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            moved = false
            dragStart = i.Position
            startPos = panel.Position
        end
    end)
    conns[#conns + 1] = UserInputService.InputChanged:Connect(function(i)
        if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement
        or i.UserInputType == Enum.UserInputType.Touch) then
            local sc = panel:FindFirstChildOfClass("UIScale")
            local k = (sc and sc.Scale) or 1
            local d = (i.Position - dragStart) / k
            if not moved and (math.abs(d.X) + math.abs(d.Y)) * k > 8 then moved = true end
            if moved then
                panel.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X,
                                           startPos.Y.Scale, startPos.Y.Offset + d.Y)
            end
        end
    end)
    conns[#conns + 1] = UserInputService.InputEnded:Connect(function(i)
        if dragging and (i.UserInputType == Enum.UserInputType.MouseButton1
        or i.UserInputType == Enum.UserInputType.Touch) then
            dragging = false
            if onTap and not moved then onTap() end
        end
    end)
    panel.Destroying:Connect(function()
        for _, c in ipairs(conns) do c:Disconnect() end
    end)
end

-- =====================
-- ANTISIT
-- =====================
local AS = { conns = {}, charConn = nil }

local function AS_clear()
    for _, c in ipairs(AS.conns) do
        c:Disconnect()
    end
    table.clear(AS.conns)
end

local function AS_unseat(hum)
    local seat = hum.SeatPart
    if seat then
        local weld = seat:FindFirstChild("SeatWeld")
        if weld then
            weld:Destroy()
        end
    end
    hum.Sit = false
    hum:ChangeState(Enum.HumanoidStateType.Jumping)
end

local function AS_apply(hum)
    AS_clear()
    hum:SetStateEnabled(Enum.HumanoidStateType.Seated, false)
    hum.Sit = false

    table.insert(AS.conns, hum:GetPropertyChangedSignal("Sit"):Connect(function()
        if antisitEnabled and hum.Sit then
            AS_unseat(hum)
        end
    end))

    table.insert(AS.conns, hum.Seated:Connect(function(active)
        if antisitEnabled and active then
            AS_unseat(hum)
        end
    end))

    table.insert(AS.conns, hum:GetPropertyChangedSignal("SeatPart"):Connect(function()
        if antisitEnabled and hum.SeatPart then
            AS_unseat(hum)
        end
    end))
end

local function AS_set(state)
    antisitEnabled = state
    AS_clear()

    local char = player.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if hum then
        if state then
            AS_apply(hum)
        else
            hum:SetStateEnabled(Enum.HumanoidStateType.Seated, true)
        end
    end
end

local function enableAntisit()
    if not AS.charConn then
        AS.charConn = player.CharacterAdded:Connect(function(char)
            local hum = char:WaitForChild("Humanoid", 10)
            if hum and antisitEnabled then
                AS_apply(hum)
            end
        end)
    end
    AS_set(true)
end

local function disableAntisit()
    AS_set(false)
    if AS.charConn then
        AS.charConn:Disconnect()
        AS.charConn = nil
    end
end

-- =====================
-- UTILIDADES (infjump, fov, gravity, fullbright, antiafk, freecam, reset)
-- =====================
local UT = {
    infjumpConn = nil,
    defaultFov = nil,
    defaultGravity = nil,
    fbConn = nil,
    fbSaved = nil,
    afkConn = nil,
    fc = nil,
}

function UT.infjumpOn()
    if UT.infjumpConn then return end
    UT.infjumpConn = UserInputService.JumpRequest:Connect(function()
        local char = player.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        if hum then
            hum:ChangeState(Enum.HumanoidStateType.Jumping)
        end
    end)
end

function UT.infjumpOff()
    if UT.infjumpConn then
        UT.infjumpConn:Disconnect()
        UT.infjumpConn = nil
    end
end

function UT.setFov(n)
    local cam = workspace.CurrentCamera
    if not cam then return end
    if not UT.defaultFov then UT.defaultFov = cam.FieldOfView end
    cam.FieldOfView = n
end

function UT.resetFov()
    local cam = workspace.CurrentCamera
    if cam and UT.defaultFov then
        cam.FieldOfView = UT.defaultFov
    end
    UT.defaultFov = nil
end

function UT.setGravity(n)
    if not UT.defaultGravity then UT.defaultGravity = workspace.Gravity end
    workspace.Gravity = n
end

function UT.resetGravity()
    if UT.defaultGravity then
        workspace.Gravity = UT.defaultGravity
        UT.defaultGravity = nil
    end
end

function UT.fullbrightOn()
    if UT.fbConn then return end
    local L = game:GetService("Lighting")
    UT.fbSaved = {
        Brightness = L.Brightness,
        ClockTime = L.ClockTime,
        FogEnd = L.FogEnd,
        GlobalShadows = L.GlobalShadows,
        Ambient = L.Ambient,
        OutdoorAmbient = L.OutdoorAmbient,
    }
    UT.fbConn = RunService.RenderStepped:Connect(function()
        L.Brightness = 2
        L.ClockTime = 14
        L.FogEnd = 100000
        L.GlobalShadows = false
        L.Ambient = Color3.fromRGB(178, 178, 178)
        L.OutdoorAmbient = Color3.fromRGB(178, 178, 178)
    end)
end

function UT.fullbrightOff()
    if UT.fbConn then
        UT.fbConn:Disconnect()
        UT.fbConn = nil
    end
    if UT.fbSaved then
        local L = game:GetService("Lighting")
        for k, v in pairs(UT.fbSaved) do
            pcall(function() L[k] = v end)
        end
        UT.fbSaved = nil
    end
end

function UT.antiAfkOn()
    if UT.afkConn then return end
    UT.afkConn = player.Idled:Connect(function()
        pcall(function()
            local vu = game:GetService("VirtualUser")
            vu:CaptureController()
            vu:ClickButton2(Vector2.new(0, 0))
        end)
    end)
end

function UT.antiAfkOff()
    if UT.afkConn then
        UT.afkConn:Disconnect()
        UT.afkConn = nil
    end
end

function UT.freecamOff()
    local fc = UT.fc
    if not fc then return end
    UT.fc = nil
    if fc.renderConn then fc.renderConn:Disconnect() end
    if fc.inputConn then fc.inputConn:Disconnect() end
    local cam = workspace.CurrentCamera
    local char = player.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    if hrp then hrp.Anchored = fc.wasAnchored end
    if cam then
        cam.CameraType = fc.camType or Enum.CameraType.Custom
        if hum then cam.CameraSubject = hum end
    end
end

function UT.freecamOn(speed)
    if UT.fc then UT.freecamOff() end
    local cam = workspace.CurrentCamera
    local char = player.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if not cam or not hrp or not hum then
        notify("[FREECAM] Personagem não encontrado")
        return
    end

    local rx, ry = cam.CFrame:ToOrientation()
    local fc = {
        speed = speed or 60,
        wasAnchored = hrp.Anchored,
        camType = cam.CameraType,
        pitch = rx,
        yaw = ry,
        pos = cam.CFrame.Position,
    }
    UT.fc = fc

    hrp.Anchored = true
    cam.CameraType = Enum.CameraType.Scriptable

    fc.inputConn = UserInputService.InputChanged:Connect(function(input, gp)
        if gp then return end
        local t = input.UserInputType
        local look = false
        if t == Enum.UserInputType.MouseMovement then
            look = UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton2)
        elseif t == Enum.UserInputType.Touch then
            look = true
        end
        if look then
            fc.yaw = fc.yaw - input.Delta.X * 0.005
            fc.pitch = math.clamp(fc.pitch - input.Delta.Y * 0.005, -1.4, 1.4)
        end
    end)

    fc.renderConn = RunService.RenderStepped:Connect(function(dt)
        local c = player.Character
        local h = c and c:FindFirstChildOfClass("Humanoid")
        local r = c and c:FindFirstChild("HumanoidRootPart")
        local cm = workspace.CurrentCamera
        if not h or not r or not cm then
            UT.freecamOff()
            return
        end

        local rot = CFrame.Angles(0, fc.yaw, 0) * CFrame.Angles(fc.pitch, 0, 0)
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

        local sp = fc.speed
        if UserInputService:IsKeyDown(Enum.KeyCode.LeftShift) then sp = sp * 3 end
        if move.Magnitude > 0 then
            fc.pos = fc.pos + move * sp * dt
        end

        cm.CameraType = Enum.CameraType.Scriptable
        cm.CFrame = CFrame.new(fc.pos) * rot
    end)
end

function UT.resetChar()
    local char = player.Character
    if not char then return end
    pcall(function() char:BreakJoints() end)
    local hum = char:FindFirstChildOfClass("Humanoid")
    if hum then
        pcall(function() hum.Health = 0 end)
    end
end

function UT.cleanup()
    UT.infjumpOff()
    UT.resetFov()
    UT.resetGravity()
    UT.fullbrightOff()
    UT.antiAfkOff()
    UT.freecamOff()
end

-- =====================
-- GRÁFICOS (somente comandos)
-- =====================
local GFX = { level = 5, min = 1, max = 10 }

-- procura o item do enum pelo valor numérico (0 = automático, 1 a 21 = níveis)
local function gfxItem(value)
    for _, item in ipairs(Enum.QualityLevel:GetEnumItems()) do
        if item.Value == value then
            return item
        end
    end
    return nil
end

function GFX.setAuto()
    local item = gfxItem(0)
    if item then
        pcall(function() settings().Rendering.QualityLevel = item end)
    end
end

function GFX.setLevel(n)
    GFX.level = math.clamp(math.floor(n), GFX.min, GFX.max)
    local value = math.clamp(math.floor((GFX.level - 1) * 20 / 9) + 1, 1, 21)
    local item = gfxItem(value)
    if item then
        pcall(function() settings().Rendering.QualityLevel = item end)
    end
end

function GFX.current()
    local ok, name = pcall(function()
        return settings().Rendering.QualityLevel.Name
    end)
    if ok and name then return name end
    return "?"
end

local function killGui()
    guiKilled = true

    for _, c in ipairs(mainConns) do
        pcall(function() c:Disconnect() end)
    end
    table.clear(mainConns)

    pcall(stopFlying)
    if vflyEnabled then pcall(stopVFly) end
    pcall(disableESP)
    pcall(disableNoclip)
    pcall(stopSpin)
    pcall(disableAntisit)
    pcall(disableZzFE)
    pcall(unview)
    pcall(UT.cleanup)
    pcall(EH_stopCurrent)
    pcall(function()
        local t = player.Backpack:FindFirstChild("TP Tool")
        if t then t:Destroy() end
    end)
    pcall(function() if EH_gui then EH_gui:Destroy() end end)
    persistEnabled = false
    zzfeEnabled    = false
    for _, c in pairs(flyPanelRGBConns)  do pcall(function() c:Disconnect() end) end
    for _, c in pairs(cmdsPanelRGBConns) do pcall(function() c:Disconnect() end) end
    flyPanelRGBConns  = {}
    cmdsPanelRGBConns = {}
    pcall(function() screenGui:Destroy() end)
end

-- =====================
-- FLY PANEL
-- =====================
local function showFlyPanel()
    if flyPanel then
        flyPanel:Destroy()
        flyPanel = nil
        for _, c in pairs(flyPanelRGBConns) do c:Disconnect() end
        flyPanelRGBConns = {}
        return
    end

    local P = UI.panel(screenGui, "FlyPanel", 280, 196, "Voo", 200, "Painel de controle do fly")
    local panel = P.root
    panel.AnchorPoint = Vector2.new(0.5, 1)
    panel.Position = UDim2.new(0.5, 0, 1, -24)
    UI.fit(panel, 280, 196)
    flyPanel = panel
    makeDraggable(panel, P.header)
    P.close.MouseButton1Click:Connect(function()
        for _, c in pairs(flyPanelRGBConns) do c:Disconnect() end
        flyPanelRGBConns = {}
        panel:Destroy()
        flyPanel = nil
    end)

    -- liga / desliga o voo
    local fb = UI.button(P.body, "", UDim2.new(1, -24, 0, 50), UDim2.new(0, 12, 0, 12))
    fb.Font = Enum.Font.SourceSansBold
    fb.TextSize = 15
    local function paintFly()
        if flying then
            fb.Text = "Voo ligado"
            fb.BackgroundColor3 = UI.accentDark
            fb.TextColor3 = Color3.new(1, 1, 1)
        else
            fb.Text = "Voo desligado"
            fb.BackgroundColor3 = UI.bg
            fb.TextColor3 = UI.muted
        end
    end
    paintFly()
    fb.MouseButton1Click:Connect(function()
        if flying then
            stopFlying()
        else
            startFlying()
        end
        paintFly()
    end)

    -- velocidade
    local sl = UI.text(P.body, "Velocidade: " .. flySpeed, UDim2.new(1, -24, 0, 16), UDim2.new(0, 14, 0, 76),
        { TextColor3 = UI.muted })
    local si = UI.input(P.body, "Velocidade...", UDim2.new(1, -24, 0, 38), UDim2.new(0, 12, 0, 98))
    si.Text = tostring(flySpeed)
    si.Font = Enum.Font.SourceSansBold
    si.TextSize = 14
    si.FocusLost:Connect(function()
        local v = tonumber(si.Text)
        if v and v > 0 then
            flySpeed = v
            sl.Text = "Velocidade: " .. flySpeed
        else
            si.Text = tostring(flySpeed)
        end
    end)
end

-- =====================
-- PAINEL DE COMANDOS
-- =====================
local function showCommandsPanel()
    local existing = screenGui:FindFirstChild("CommandsPanel")
    if existing then
        existing:Destroy()
        for _, c in pairs(cmdsPanelRGBConns) do c:Disconnect() end
        cmdsPanelRGBConns = {}
        return
    end

    -- painel menor e visual formal
    local W, H = 320, 400
    local P = UI.panel(screenGui, "CommandsPanel", W, H, "Comandos", 150, "lista de comandos")
    local panel = P.root
    panel.AnchorPoint = Vector2.new(0.5, 0.5)
    panel.Position = UDim2.new(0.5, 0, 0.5, 0)
    UI.fit(panel, W, H)
    makeDraggable(panel, P.header)
    P.close.MouseButton1Click:Connect(function()
        for _, c in pairs(cmdsPanelRGBConns) do c:Disconnect() end
        cmdsPanelRGBConns = {}
        panel:Destroy()
    end)

    local scroll = Instance.new("ScrollingFrame")
    scroll.Size = UDim2.new(1, -10, 1, -8)
    scroll.Position = UDim2.new(0, 5, 0, 4)
    scroll.BackgroundTransparency = 1
    scroll.BorderSizePixel = 0
    scroll.ScrollBarThickness = 3
    scroll.ScrollBarImageColor3 = Color3.fromRGB(180, 40, 40)
    scroll.CanvasSize = UDim2.new(0, 0, 0, 0)
    scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
    scroll.Parent = P.body

    local layout = Instance.new("UIListLayout")
    layout.Padding = UDim.new(0, 4)
    layout.SortOrder = Enum.SortOrder.LayoutOrder
    layout.Parent = scroll

    local pad = Instance.new("UIPadding")
    pad.PaddingLeft = UDim.new(0, 4)
    pad.PaddingRight = UDim.new(0, 8)
    pad.PaddingTop = UDim.new(0, 2)
    pad.PaddingBottom = UDim.new(0, 6)
    pad.Parent = scroll

    local groups = {
        { "◆  Movimento", {
            { ";fly [vel]  /  ;unfly",           "Voar | ex: ;fly 200" },
            { ";vfly [vel]  /  ;unvfly",         "Voo em veículo" },
            { ";noclip  /  ;clip",               "Atravessar paredes" },
            { ";spin [vel]  /  ;unspin",         "Girar no lugar" },
            { ";speed [n]  ·  ;ws",              "Velocidade de caminhada" },
            { ";jp [n]  ·  ;jumppower",          "Altura do pulo" },
            { ";persist  /  ;unpersist",         "Manter speed/pulo no respawn" },
            { ";infjump  /  ;uninfjump",         "Pulo infinito" },
            { ";freecam [vel]  /  ;unfreecam",   "Câmera livre (WASD + QE)" },
            { ";sit  /  ;unsit",                 "Sentar / levantar" },
            { ";antisit  /  ;normalsit",         "Bloquear sentar" },
            { ";tptool",                         "TP por clique" },
            { ";to [nome]",                      "Teleportar até jogador" },
        } },
        { "◇  Visão e mundo", {
            { ";esp  /  ;unesp",                 "ESP com nome e distância" },
            { ";zzfe  /  ;unzzfe",               "Aura e tag na cabeça" },
            { ";tag [texto]",                    "Alterar tag do ZzFE" },
            { ";view [player]  /  ;unview",      "Câmera de outro jogador" },
            { ";fov [n]",                        "Campo de visão" },
            { ";gravity [n]  /  ;ungravity",     "Gravidade" },
            { ";fullbright  /  ;unfullbright",   "Remover escuridão" },
            { ";auto",                           "Gráficos automáticos" },
            { ";gajust [1-10]",                  "Nível de gráficos" },
        } },
        { "○  Emotes", {
            { ";emotes",                         "Abrir / fechar Emote Hub" },
            { ";emote [nome/id]  /  ;unemote",   "Executar emote" },
            { ";copyemote [player]",             "Copiar emote de um jogador" },
            { ";followemote [on/off]",           "Acompanhar emotes" },
            { ";syncemote [on/off]",             "Sincronizar emote copiado" },
            { ";autostop [on/off]",              "Parar emote ao andar" },
        } },
        { "▷  Extras", {
            { ";music",                          "Music Player YouTube" },
            { ";exe",                            "Sonic.EXE (FE)" },
        } },
        { "■  Sistema", {
            { ";cmdbar",                         "Barra de comandos rápidos" },
            { ";antiafk  /  ;unantiafk",         "Anti-AFK" },
            { ";reset  ·  ;re",                  "Resetar personagem" },
            { ";rj  ·  ;rejoin",                 "Reentrar no servidor" },
            { ";exit",                           "Encerrar sessão" },
            { ";killgui",                        "Fechar o hub por completo" },
            { ";cmds  ·  ;help",                 "Abrir / fechar este painel" },
        } },
    }

    local order = 0
    for _, group in ipairs(groups) do
        order = order + 1

        -- cabeçalho de seção (formal, discreto)
        local sec = Instance.new("Frame")
        sec.Size = UDim2.new(1, 0, 0, 22)
        sec.BackgroundTransparency = 1
        sec.LayoutOrder = order
        sec.Parent = scroll

        local secLine = Instance.new("Frame")
        secLine.Size = UDim2.new(0, 2, 0, 12)
        secLine.Position = UDim2.new(0, 0, 0.5, -6)
        secLine.BackgroundColor3 = Color3.fromRGB(200, 40, 40)
        secLine.BorderSizePixel = 0
        secLine.Parent = sec

        UI.text(sec, group[1], UDim2.new(1, -10, 1, 0), UDim2.new(0, 8, 0, 0), {
            Font = Enum.Font.SourceSansBold,
            TextSize = 12,
            TextColor3 = Color3.fromRGB(230, 230, 230),
            TextYAlignment = Enum.TextYAlignment.Center,
        })

        for _, cd in ipairs(group[2]) do
            order = order + 1
            local row = Instance.new("Frame")
            row.Size = UDim2.new(1, 0, 0, 38)
            row.BackgroundColor3 = Color3.fromRGB(8, 8, 8)
            row.BackgroundTransparency = 0
            row.BorderSizePixel = 0
            row.LayoutOrder = order
            row.Parent = scroll

            local rowStroke = Instance.new("UIStroke")
            rowStroke.Color = Color3.fromRGB(55, 18, 18)
            rowStroke.Thickness = 1
            rowStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
            rowStroke.Parent = row

            local mark = Instance.new("Frame")
            mark.Size = UDim2.new(0, 2, 1, -10)
            mark.Position = UDim2.new(0, 0, 0, 5)
            mark.BackgroundColor3 = Color3.fromRGB(180, 35, 35)
            mark.BorderSizePixel = 0
            mark.Parent = row

            UI.text(row, cd[1], UDim2.new(1, -14, 0, 16), UDim2.new(0, 10, 0, 3), {
                Font = Enum.Font.SourceSansBold,
                TextSize = 11,
                TextColor3 = Color3.fromRGB(255, 95, 95),
                TextTruncate = Enum.TextTruncate.AtEnd,
            })
            UI.text(row, cd[2], UDim2.new(1, -14, 0, 14), UDim2.new(0, 10, 0, 20), {
                Font = Enum.Font.SourceSans,
                TextSize = 10,
                TextColor3 = Color3.fromRGB(155, 155, 155),
                TextTruncate = Enum.TextTruncate.AtEnd,
            })
        end
    end
end

-- =====================
-- BARRA DE COMANDOS
-- =====================
function openCmdBar()
    if cmdBarGui then cmdBarGui:Destroy(); cmdBarGui = nil; return end

    local bar = Instance.new("Frame")
    bar.Name             = "CmdBar"
    bar.Size             = UDim2.new(0, 360, 0, 82)
    bar.AnchorPoint      = Vector2.new(0.5, 1)
    bar.Position         = UDim2.new(0.5, 0, 1, -24)
    bar.BackgroundColor3 = UI.bg
    bar.BackgroundTransparency = 0
    bar.BorderSizePixel  = 0
    bar.ZIndex           = 400
    bar.Parent           = screenGui
    UI.corner(bar, 0)
    UI.stroke(bar, UI.accent, 3, 0)
    UI.fit(bar, 360, 82)
    cmdBarGui = bar

    local hdr = Instance.new("Frame")
    hdr.Size             = UDim2.new(1, 0, 0, 28)
    hdr.BackgroundColor3 = UI.surface
    hdr.BorderSizePixel  = 0
    hdr.Parent           = bar
    UI.corner(hdr, 0)
    local hdrCover = Instance.new("Frame")
    hdrCover.Size = UDim2.new(1, 0, 0, 10)
    hdrCover.Position = UDim2.new(0, 0, 1, -10)
    hdrCover.BackgroundColor3 = UI.surface
    hdrCover.BorderSizePixel = 0
    hdrCover.Parent = hdr

    UI.text(hdr, "barra de comandos", UDim2.new(1, -60, 1, 0), UDim2.new(0, 12, 0, 0),
        { Font = Enum.Font.SourceSansBold, TextSize = 13, TextColor3 = UI.accent })
    local closeBtn = UI.button(hdr, "X", UDim2.new(0, 24, 0, 20), UDim2.new(1, -32, 0, 4), "primary")
    closeBtn.TextColor3 = UI.fg
    closeBtn.Font = Enum.Font.SourceSansBold
    closeBtn.TextSize = 12
    closeBtn.MouseButton1Click:Connect(function()
        cmdBarGui:Destroy()
        cmdBarGui = nil
    end)

    makeDraggable(bar, hdr)

    local inputRow = Instance.new("Frame")
    inputRow.Size             = UDim2.new(1, -20, 0, 38)
    inputRow.Position         = UDim2.new(0, 10, 0, 34)
    inputRow.BackgroundColor3 = UI.surface
    inputRow.BackgroundTransparency = 0
    inputRow.BorderSizePixel  = 0
    inputRow.Parent           = bar
    UI.corner(inputRow, 0)
    local rowStroke = UI.stroke(inputRow, UI.accent, 3)

    UI.text(inputRow, ";", UDim2.new(0, 20, 1, 0), UDim2.new(0, 10, 0, 0),
        { Font = Enum.Font.SourceSansBold, TextSize = 18, TextColor3 = UI.accent })

    local input = Instance.new("TextBox")
    input.Size                   = UDim2.new(1, -104, 1, 0)
    input.Position               = UDim2.new(0, 30, 0, 0)
    input.BackgroundTransparency = 1
    input.Text                   = ""
    input.PlaceholderText        = "Digite um comando..."
    input.PlaceholderColor3      = Color3.fromRGB(160, 160, 160)
    input.TextColor3             = UI.fg
    input.Font                   = Enum.Font.SourceSansBold
    input.TextSize               = 13
    input.TextXAlignment         = Enum.TextXAlignment.Left
    input.ClearTextOnFocus       = false
    input.Parent                 = inputRow
    input.Focused:Connect(function() rowStroke.Color = UI.accent end)
    input.FocusLost:Connect(function() rowStroke.Color = UI.border end)

    local sendBtn = UI.button(inputRow, "GO", UDim2.new(0, 56, 0, 28), UDim2.new(1, -62, 0.5, -14), "primary")
    sendBtn.Font = Enum.Font.SourceSansBold

    local function executeInput()
        local txt = input.Text:gsub("^%s+", ""):gsub("%s+$", "")
        if txt == "" then return end
        handleCommand(";" .. txt)
        input.Text = ""
    end

    sendBtn.MouseButton1Click:Connect(executeInput)
    input.FocusLost:Connect(function(enter)
        if enter then executeInput() end
    end)

    input:CaptureFocus()
end

-- ============================================
-- EMOTE HUB INTEGRADO v5
-- ============================================
local function EH_tween(obj, props, dur, style, dir)
    TweenService:Create(
        obj,
        TweenInfo.new(dur or 0.3, style or Enum.EasingStyle.Quint, dir or Enum.EasingDirection.Out),
        props
    ):Play()
end

local function EH_nameFor(id)
    id = tostring(id)
    for _, e in ipairs(EH_trendEmotes) do
        if tostring(e.id) == id then return e.name end
    end
    if EH_favorites[id] then return EH_favorites[id].name end
    for _, r in ipairs(EH_recents) do
        if tostring(r.id) == id then return r.name end
    end
    for _, it in ipairs(EH_catalogCache) do
        if tostring(it.id) == id then return it.name end
    end
    return "ID " .. id
end

local function EH_setNow(text)
    if EHUI.now and EHUI.now.Parent then
        EHUI.now.Text = text or "Nada tocando"
        EHUI.now.TextColor3 = text and UI.fg or UI.muted
    end
end

local function EH_refreshPause()
    if EHUI.pause and EHUI.pause.Parent then
        EHUI.pause.Text = EH_paused and "Continuar" or "Pausar"
        EHUI.pause.BackgroundColor3 = EH_paused and UI.accent or UI.raised
        EHUI.pause.TextColor3 = EH_paused and Color3.new(1, 1, 1) or UI.fg
    end
end

local function EH_pushRecent(name, id)
    id = tostring(id)
    for i = #EH_recents, 1, -1 do
        if tostring(EH_recents[i].id) == id then
            table.remove(EH_recents, i)
        end
    end
    table.insert(EH_recents, 1, { name = name, id = id })
    while #EH_recents > 20 do
        table.remove(EH_recents)
    end
    EH_save()
end

EH_stopCurrent = function()
    if EHF.clear then EHF.clear() end
    if EH_currentTrack then
        pcall(function() EH_currentTrack:Stop(0.2) end)
        EH_currentTrack = nil
    end
    EH_paused = false
    local char = player.Character
    if char then
        local hum = char:FindFirstChildOfClass("Humanoid")
        if hum then
            local animator = hum:FindFirstChildOfClass("Animator")
            if animator then
                for _, track in pairs(animator:GetPlayingAnimationTracks()) do
                    if track.Priority == Enum.AnimationPriority.Action4 then
                        pcall(function() track:Stop(0.2) end)
                    end
                end
            end
        end
    end
    EH_setNow()
    EH_refreshPause()
end

local function EH_playEmote(rawId, name)
    EH_stopCurrent()
    local char = player.Character
    if not char then notify("Personagem não encontrado"); return end
    local hum = char:FindFirstChildOfClass("Humanoid")
    if not hum then notify("Humanoide não encontrado"); return end
    if flying or vflyEnabled or hum.Sit then
        notify("[EMOTE] Não dá para usar emotes voando ou sentado")
        return
    end
    local animator = hum:FindFirstChildOfClass("Animator")
    if not animator then
        animator = Instance.new("Animator")
        animator.Parent = hum
    end

    local cleanId = tostring(rawId):gsub("%D", "")
    if cleanId == "" then notify("ID inválido"); return end
    local idStr = "rbxassetid://" .. cleanId

    local animObj = nil
    local success1, result1 = pcall(function()
        local getFunc = getobjects or game.GetObjects
        return getFunc(game, idStr)
    end)
    if success1 and result1 then
        for _, item in pairs(result1) do
            if item:IsA("Animation") then
                animObj = item
                break
            else
                local found = item:FindFirstChildWhichIsA("Animation", true)
                if found then
                    animObj = found
                    break
                end
            end
        end
    end
    if not animObj then
        animObj = Instance.new("Animation")
        animObj.AnimationId = idStr
    end

    local success2, track = pcall(function() return animator:LoadAnimation(animObj) end)
    if not success2 or not track then notify("Falha ao carregar a animação"); return end

    EH_currentTrack = track
    track.Priority = Enum.AnimationPriority.Action4
    track.Looped = EH_loop
    local success3 = pcall(function() track:Play(0.15, 1, EH_speed) end)
    if not success3 then
        notify("Erro ao executar a animação")
        EH_currentTrack = nil
        return
    end

    EH_playStart = tick()
    local nm = name or EH_nameFor(cleanId)
    EH_pushRecent(nm, cleanId)
    EH_setNow("Tocando: " .. nm)
    EH_refreshPause()

    track.Stopped:Connect(function()
        if EH_currentTrack == track then
            EH_currentTrack = nil
            EH_paused = false
            EH_setNow()
            EH_refreshPause()
        end
    end)
end

local function EH_applySpeed()
    if EH_currentTrack and not EH_paused then
        pcall(function() EH_currentTrack:AdjustSpeed(EH_speed) end)
    end
end

local function EH_togglePause()
    if not EH_currentTrack then return end
    EH_paused = not EH_paused
    pcall(function() EH_currentTrack:AdjustSpeed(EH_paused and 0 or EH_speed) end)
    EH_refreshPause()
end

local function EH_playerByPrefix(searchString)
    if not searchString or searchString == "" then return nil end
    searchString = searchString:lower():gsub("%s+", "")
    if searchString == "" then return nil end

    for _, p in pairs(Players:GetPlayers()) do
        if p ~= player then
            local nm = p.Name:lower()
            local dn = p.DisplayName:lower()
            if nm:sub(1, #searchString) == searchString or dn:sub(1, #searchString) == searchString then
                return p
            end
        end
    end
    return nil
end

-- ============================================
-- COPYEMOTE + ACOMPANHAR
-- ============================================
local function EH_startSync(theirTrack, myTrack)
    if EH_syncConn then
        EH_syncConn:Disconnect()
        EH_syncConn = nil
    end
    if not EH_syncEnabled or not theirTrack then return end

    -- alinha o tempo, o loop e a velocidade com o alvo
    pcall(function()
        myTrack.Looped = theirTrack.Looped
        myTrack.TimePosition = theirTrack.TimePosition
        myTrack:AdjustSpeed(theirTrack.Speed)
    end)

    local lastFix = 0
    local conn
    conn = RunService.Heartbeat:Connect(function()
        local function finish()
            conn:Disconnect()
            if EH_syncConn == conn then EH_syncConn = nil end
        end
        if not EH_syncEnabled or EH_currentTrack ~= myTrack then
            finish()
            return
        end

        local ok, theirPlaying = pcall(function() return theirTrack.IsPlaying end)
        if not ok or not theirPlaying then
            finish()
            -- acompanhando: so paro o meu e espero o proximo emote; senao encerra como antes
            if EHF.target then
                EHF.stopTrackOnly()
            else
                EH_stopCurrent()
            end
            return
        end

        if EH_paused then return end
        if tick() - lastFix < 0.5 then return end -- corrige de leve, sem ficar mexendo todo frame (isso travava o boneco)

        pcall(function()
            local len = theirTrack.Length
            local diff = theirTrack.TimePosition - myTrack.TimePosition
            if len > 0 then
                if diff > len / 2 then
                    diff = diff - len
                elseif diff < -len / 2 then
                    diff = diff + len
                end
            end
            if math.abs(diff) > 0.35 then
                myTrack.TimePosition = theirTrack.TimePosition
                lastFix = tick()
            end
            if myTrack.Speed ~= theirTrack.Speed then
                myTrack:AdjustSpeed(theirTrack.Speed)
            end
        end)
    end)
    EH_syncConn = conn
end

-- escolhe o emote de verdade do jogador: ignora idle, andar, pular, animacoes do core e de ferramenta
-- (antes ele pegava a primeira animacao qualquer, que muitas vezes era o idle, e o boneco travava na pose)
local EHF_DEFAULT_ANIMS = { idle=true, walk=true, run=true, jump=true, fall=true, climb=true,
    swim=true, swimidle=true, sit=true, toolnone=true, toolslash=true, toollunge=true }

-- tira so o numero do id (aceita rbxassetid://123 e http://www.roblox.com/asset/?id=123)
function EHF.cleanId(raw)
    raw = tostring(raw or "")
    return raw:match("[?&]id=(%d+)") or raw:match("%d+") or ""
end

-- monta o AnimationId de volta (numero vira rbxassetid, o resto vai como veio)
function EHF.toUrl(id)
    id = tostring(id or "")
    if id:match("^%d+$") then return "rbxassetid://" .. id end
    return id
end

-- ids das animacoes padrao (andar, idle, pular...) do personagem, pra nao confundir com emote
function EHF.defaultIds(char)
    local set = {}
    local animate = char and char:FindFirstChild("Animate")
    if animate then
        for _, folder in ipairs(animate:GetChildren()) do
            if EHF_DEFAULT_ANIMS[folder.Name:lower()] then
                for _, a in ipairs(folder:GetDescendants()) do
                    if a:IsA("Animation") then
                        local id = EHF.cleanId(a.AnimationId)
                        if id ~= "" then set[id] = true end
                    end
                end
            end
        end
    end
    return set
end

-- junta as animacoes de TODOS os Animators do personagem (outros emote GUIs podem criar o proprio)
function EHF.getTracks(hum)
    local tracks, seen = {}, {}
    local function collect(obj)
        local ok, res = pcall(function() return obj:GetPlayingAnimationTracks() end)
        if ok and res then
            for _, tr in ipairs(res) do
                if not seen[tr] then
                    seen[tr] = true
                    tracks[#tracks + 1] = tr
                end
            end
        end
    end
    local char = hum.Parent
    local animator = hum:FindFirstChildOfClass("Animator")
    if animator then collect(animator) end
    if char then
        for _, d in ipairs(char:GetDescendants()) do
            if d:IsA("Animator") or d:IsA("AnimationController") then collect(d) end
        end
    end
    if #tracks == 0 then collect(hum) end
    return tracks
end

-- texto de debug: mostra o que o jogador esta tocando (pra saber por que nao achou emote)
function EHF.describe(hum)
    local tracks = EHF.getTracks(hum)
    local parts = {}
    for _, tr in ipairs(tracks) do
        pcall(function()
            local id = tr.Animation and EHF.cleanId(tr.Animation.AnimationId) or "?"
            parts[#parts + 1] = tr.Priority.Name .. ":" .. id .. (tr.IsPlaying and "" or "(parado)")
        end)
    end
    if #parts == 0 then return "0 animacoes" end
    return #parts .. " anim: " .. table.concat(parts, " | "):sub(1, 110)
end

-- escolhe o emote de verdade do jogador: ignora as animacoes padrao (idle, andar, pular...) e de ferramenta
-- funciona com emote do catalogo, da roda de emotes e de outros emote GUIs
function EHF.pickTrack(hum)
    if not hum then return nil end
    local tracks = EHF.getTracks(hum)
    local skip = EHF.defaultIds(hum.Parent)
    local hasSkip = next(skip) ~= nil

    local best, bestScore = nil, -1
    for _, tr in ipairs(tracks) do
        local ok, score = pcall(function()
            if not tr.IsPlaying or not tr.Animation then return -1 end
            local raw = tostring(tr.Animation.AnimationId)
            if raw == "" then return -1 end
            local id = EHF.cleanId(raw)
            if id ~= "" and skip[id] then return -1 end
            local p = tr.Priority
            if not hasSkip and (p == Enum.AnimationPriority.Idle or p == Enum.AnimationPriority.Movement) then
                return -1
            end
            if tr.Name:lower():find("^tool") or tr.Animation.Name:lower():find("^tool") then return -1 end
            if p == Enum.AnimationPriority.Core then return 1 end
            return p.Value + 2
        end)
        if ok and score and score > bestScore then
            best, bestScore = tr, score
        end
    end
    return best
end

-- id da animacao: numero quando der, senao o texto original (alguns GUIs usam outros formatos)
function EHF.idOf(tr)
    local ok, id = pcall(function()
        local raw = tostring(tr.Animation.AnimationId)
        local n = EHF.cleanId(raw)
        if n ~= "" then return n end
        return raw
    end)
    return ok and id or ""
end

-- plano B: se nao deu pra tocar pelo id (animacao de outro criador, sem permissao),
-- baixa a animacao, registra localmente e toca (so voce ve, mas copia o movimento)
function EHF.playRegistered(theirTrack, id)
    if not tostring(id):match("^%d+$") then return false end
    local okObj, objs = pcall(function()
        local g = getobjects or game.GetObjects
        return g(game, "rbxassetid://" .. id)
    end)
    if not okObj or not objs then return false end
    local ks = nil
    for _, o in ipairs(objs) do
        if o:IsA("KeyframeSequence") then
            ks = o
            break
        end
        local f = o:FindFirstChildWhichIsA("KeyframeSequence", true)
        if f then
            ks = f
            break
        end
    end
    if not ks then return false end
    local okReg, hash = pcall(function()
        return game:GetService("KeyframeSequenceProvider"):RegisterKeyframeSequence(ks)
    end)
    if not okReg or not hash then return false end

    local char = player.Character
    local myHum = char and char:FindFirstChildOfClass("Humanoid")
    if not myHum then return false end
    local animator = myHum:FindFirstChildOfClass("Animator")
    if not animator then
        animator = Instance.new("Animator")
        animator.Parent = myHum
    end
    local anim = Instance.new("Animation")
    anim.AnimationId = tostring(hash)
    local okLoad, track = pcall(function() return animator:LoadAnimation(anim) end)
    if not okLoad or not track then return false end

    if EH_currentTrack then
        pcall(function() EH_currentTrack:Stop(0.1) end)
    end
    EH_currentTrack = track
    pcall(function() track.Priority = Enum.AnimationPriority.Action4 end)
    pcall(function() track.Looped = EH_syncEnabled and theirTrack.Looped or EH_loop end)
    if not pcall(function() track:Play(0.15, 1, EH_speed) end) then
        EH_currentTrack = nil
        return false
    end

    local t0 = tick()
    local len = 0
    while tick() - t0 < 2 do
        local okLen, l = pcall(function() return track.Length end)
        len = (okLen and l) or 0
        if len > 0 then break end
        task.wait(0.1)
    end
    if len <= 0 then
        pcall(function() track:Stop(0.1) end)
        if EH_currentTrack == track then EH_currentTrack = nil end
        return false
    end

    EH_playStart = tick()
    EHF.currentId = id
    EH_startSync(theirTrack, track)
    EH_setNow("Tocando: copia local (so voce ve)")
    EH_refreshPause()
    track.Stopped:Connect(function()
        if EH_currentTrack == track then
            EH_currentTrack = nil
            EH_paused = false
            EHF.currentId = nil
            EH_setNow()
            EH_refreshPause()
        end
    end)
    return true
end

-- para so a animacao atual (continua acompanhando)
function EHF.stopTrackOnly()
    if EH_currentTrack then
        pcall(function() EH_currentTrack:Stop(0.2) end)
        EH_currentTrack = nil
    end
    EH_paused = false
    EHF.currentId = nil
    EH_setNow()
    EH_refreshPause()
end

-- desliga o acompanhar
function EHF.clear()
    EHF.target = nil
    EHF.currentId = nil
    EHF.failedId = nil
    if EHF.conn then
        EHF.conn:Disconnect()
        EHF.conn = nil
    end
end

-- toca no meu boneco o emote que o alvo esta executando
function EHF.play(theirTrack, ownerName)
    local char = player.Character
    local myHum = char and char:FindFirstChildOfClass("Humanoid")
    if not myHum then return false end
    local id = EHF.idOf(theirTrack)
    if id == "" then return false end

    EHF.stopTrackOnly()

    local anim = Instance.new("Animation")
    anim.AnimationId = EHF.toUrl(id)
    local animator = myHum:FindFirstChildOfClass("Animator")
    if not animator then
        animator = Instance.new("Animator")
        animator.Parent = myHum
    end
    local okLoad, track = pcall(function() return animator:LoadAnimation(anim) end)
    if not okLoad or not track then return false end

    EH_currentTrack = track
    pcall(function() track.Priority = Enum.AnimationPriority.Action4 end)
    pcall(function() track.Looped = EH_syncEnabled and theirTrack.Looped or EH_loop end)
    local okPlay = pcall(function() track:Play(0.15, 1, EH_speed) end)
    if not okPlay then
        EH_currentTrack = nil
        return false
    end

    EH_playStart = tick()
    EHF.currentId = id
    EH_startSync(theirTrack, track)

    local nm = "Copiado de " .. tostring(ownerName or "?")
    EH_pushRecent(nm, id)
    EH_setNow("Tocando: " .. nm)
    EH_refreshPause()

    track.Stopped:Connect(function()
        if EH_currentTrack == track then
            EH_currentTrack = nil
            EH_paused = false
            EHF.currentId = nil
            EH_setNow()
            EH_refreshPause()
        end
    end)

    -- espera a animação carregar de verdade antes de decidir se falhou
    task.spawn(function()
        local t0 = tick()
        local len = 0
        while EH_currentTrack == track and tick() - t0 < 5 do
            local okLen, l = pcall(function() return track.Length end)
            len = (okLen and l) or 0
            if len > 0 then break end
            task.wait(0.1)
        end
        if EH_currentTrack ~= track then return end
        if len <= 0 then
            -- nao tocou pelo id: tenta o plano B (registro local da animacao)
            if EHF.playRegistered(theirTrack, id) then
                notify("[COPYEMOTE] Animação sem permissão: copiada em modo local (só você vê)")
                return
            end
            EHF.failedId = id
            EHF.stopTrackOnly()
            notify("[COPYEMOTE] Não foi possível executar essa animação (sem permissão ou inválida)")
            return
        end
        -- carregou: alinha o tempo com o dele de novo
        if EH_syncEnabled and EHF.currentId == id then
            EH_startSync(theirTrack, track)
        end
    end)
    return true
end

-- roda a cada frame enquanto estiver acompanhando
function EHF.step()
    local target = EHF.target
    if not target then return end
    if not target.Parent then
        EHF.clear()
        EHF.stopTrackOnly()
        notify("[ACOMPANHAR] O jogador saiu")
        return
    end

    local now = tick()
    if now - EHF.last < 0.1 then return end
    EHF.last = now

    -- respawnou: encerra
    if player.Character ~= EHF.char then
        EHF.clear()
        return
    end
    local myHum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
    if not myHum then return end

    -- cancela ao sentar ou voar (sempre) e ao andar ou pular (se o AUTO-STOP estiver ligado)
    local moving = myHum.MoveDirection.Magnitude > 0.1 or myHum:GetState() == Enum.HumanoidStateType.Jumping
    if flying or vflyEnabled or myHum.Sit or myHum.SeatPart ~= nil
        or (EH_autoStop and moving and now - EHF.armedAt > 0.4 and now - EH_playStart > 0.4) then
        EHF.clear()
        EHF.stopTrackOnly()
        notify("[ACOMPANHAR] Parou de acompanhar")
        return
    end

    local tHum = target.Character and target.Character:FindFirstChildOfClass("Humanoid")
    if not tHum then return end
    local theirTrack = EHF.pickTrack(tHum)
    if not theirTrack then
        -- ele parou de emotar: paro o meu tambem, mas continuo acompanhando o proximo
        if EH_currentTrack then EHF.stopTrackOnly() end
        return
    end

    local id = EHF.idOf(theirTrack)
    if id ~= "" and id ~= EHF.failedId and (id ~= EHF.currentId or not EH_currentTrack) then
        if not EHF.play(theirTrack, target.DisplayName) then
            EHF.failedId = id
        end
    end
end

function EHF.arm(target)
    local keep = EHF.currentId
    EHF.clear()
    EHF.currentId = keep
    EHF.target = target
    EHF.char = player.Character
    EHF.armedAt = tick()
    EHF.last = 0
    EHF.conn = RunService.Heartbeat:Connect(EHF.step)
end

local function EH_copyFrom(query)
    local target = EH_playerByPrefix(query)
    if not target then
        notify("[COPYEMOTE] Jogador não localizado. Verifique o nome informado")
        return false
    end

    local targetHum = target.Character and target.Character:FindFirstChildOfClass("Humanoid")
    local myHum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
    if not targetHum or not myHum then
        notify("[COPYEMOTE] Personagem não encontrado")
        return false
    end

    if flying or vflyEnabled or myHum.Sit then
        notify("[COPYEMOTE] Não dá para copiar emote voando ou sentado")
        return false
    end

    -- interrompe o emote atual e qualquer acompanhar anterior
    EH_stopCurrent()

    local theirTrack = EHF.pickTrack(targetHum)
    if not theirTrack then
        local dbg = EHF.describe(targetHum)
        if EHF.enabled then
            EHF.arm(target)
            notify("[COPYEMOTE] " .. target.Name .. " não está com emote. Vou acompanhar quando ele começar ["..dbg.."]")
            return true
        end
        notify("[COPYEMOTE] " .. target.Name .. " não está executando nenhum emote ["..dbg.."]")
        return false
    end

    if not EHF.play(theirTrack, target.DisplayName) then
        notify("[COPYEMOTE] Falha ao carregar a animação")
        return false
    end

    if EHF.enabled then EHF.arm(target) end
    notify("[COPYEMOTE] Emote copiado de " .. target.Name .. (EHF.enabled and " (acompanhando)" or ""))
    return true
end

local function EH_slotOf(id)
    for slot, d in pairs(EH_binds) do
        if tostring(d.id) == tostring(id) then
            return tonumber(slot) or 0
        end
    end
    return 0
end

local function EH_cycleBind(name, id)
    local cur = EH_slotOf(id)
    if cur > 0 then
        EH_binds[tostring(cur)] = nil
    end
    local nextSlot = cur + 1
    if nextSlot > 5 then nextSlot = 0 end
    if nextSlot > 0 then
        EH_binds[tostring(nextSlot)] = { name = name, id = tostring(id) }
    end
    EH_save()
    return nextSlot
end

local function EH_playByQuery(q)
    q = tostring(q or "")
    if q == "" then return false end
    local n = tonumber(q)
    if n and n >= 1 and n <= 5 then
        local d = EH_binds[tostring(math.floor(n))]
        if d then
            EH_playEmote(d.id, d.name)
            return true
        end
        return false
    end
    if q:match("^%d+$") then
        EH_playEmote(q, "ID " .. q)
        return true
    end
    local ql = q:lower()
    for _, d in pairs(EH_favorites) do
        if d.name:lower():find(ql, 1, true) then
            EH_playEmote(d.id, d.name)
            return true
        end
    end
    for _, e in ipairs(EH_trendEmotes) do
        if e.name:lower():find(ql, 1, true) then
            EH_playEmote(e.id, e.name)
            return true
        end
    end
    for _, d in ipairs(EH_recents) do
        if d.name:lower():find(ql, 1, true) then
            EH_playEmote(d.id, d.name)
            return true
        end
    end
    return false
end

-- interrompe ao sentar, voar (fly / vfly), andar ou pular (funciona mesmo com o hub fechado)
mainConns[#mainConns + 1] = RunService.Heartbeat:Connect(function()
    if not EH_currentTrack then return end
    local char = player.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")

    -- sentar ou voar sempre interrompe o emote, mesmo pausado ou com o auto-stop desligado
    if flying or vflyEnabled or (hum and (hum.Sit or hum.SeatPart ~= nil)) then
        EH_stopCurrent()
        return
    end

    if not EH_autoStop or EH_paused then return end
    if tick() - EH_playStart < 0.4 then return end
    if hum and (hum.MoveDirection.Magnitude > 0.1 or hum:GetState() == Enum.HumanoidStateType.Jumping) then
        EH_stopCurrent()
    end
end)

-- atalhos F1 a F5 executam os slots; F6 interrompe
local EH_keyMap = {
    [Enum.KeyCode.F1] = "1",
    [Enum.KeyCode.F2] = "2",
    [Enum.KeyCode.F3] = "3",
    [Enum.KeyCode.F4] = "4",
    [Enum.KeyCode.F5] = "5",
}

mainConns[#mainConns + 1] = UserInputService.InputBegan:Connect(function(input, gp)
    if gp then return end
    local slot = EH_keyMap[input.KeyCode]
    if slot then
        local d = EH_binds[slot]
        if d then EH_playEmote(d.id, d.name) end
    elseif input.KeyCode == Enum.KeyCode.F6 then
        EH_stopCurrent()
    end
end)

local function EH_showToast(parentGui, text, duration)
    if not parentGui then return end
    duration = duration or 2.2
    local holder = parentGui:FindFirstChild("ToastHolder")
    if not holder then
        holder = Instance.new("Frame")
        holder.Name = "ToastHolder"
        holder.BackgroundTransparency = 1
        holder.AutomaticSize = Enum.AutomaticSize.Y
        holder.Size = UDim2.new(0, 230, 0, 0)
        holder.AnchorPoint = Vector2.new(1, 0)
        holder.Position = UDim2.new(1, -12, 0, 12)
        holder.ZIndex = 50
        holder.Parent = parentGui
        local lay = Instance.new("UIListLayout")
        lay.Padding = UDim.new(0, 6)
        lay.HorizontalAlignment = Enum.HorizontalAlignment.Right
        lay.SortOrder = Enum.SortOrder.LayoutOrder
        lay.Parent = holder
    end

    local toast = Instance.new("Frame")
    toast.Size = UDim2.new(0, 230, 0, 34)
    toast.BackgroundColor3 = UI.surface
    toast.BackgroundTransparency = 1
    toast.BorderSizePixel = 0
    toast.Parent = holder
    UI.corner(toast, 8)
    local st = UI.stroke(toast, UI.accent, 1, 1)
    local mark = Instance.new("Frame")
    mark.Size = UDim2.new(0, 3, 0, 18)
    mark.Position = UDim2.new(0, 0, 0.5, -9)
    mark.BackgroundColor3 = UI.accent
    mark.BackgroundTransparency = 1
    mark.BorderSizePixel = 0
    mark.Parent = toast
    local label = UI.text(toast, text, UDim2.new(1, -24, 1, 0), UDim2.new(0, 14, 0, 0),
        { TextWrapped = true, TextTransparency = 1, TextSize = 11, Font = Enum.Font.SourceSansBold })

    EH_tween(toast, { BackgroundTransparency = 0.05 }, 0.18)
    EH_tween(st, { Transparency = 0.2 }, 0.18)
    EH_tween(mark, { BackgroundTransparency = 0 }, 0.18)
    EH_tween(label, { TextTransparency = 0 }, 0.18)

    task.delay(duration, function()
        EH_tween(toast, { BackgroundTransparency = 1 }, 0.2)
        EH_tween(st, { Transparency = 1 }, 0.2)
        EH_tween(mark, { BackgroundTransparency = 1 }, 0.2)
        EH_tween(label, { TextTransparency = 1 }, 0.2)
        task.wait(0.22)
        toast:Destroy()
    end)
end

local function EH_showEmpty(msg)
    if EHUI.empty and EHUI.empty.Parent then
        EHUI.empty.Text = msg
        EHUI.empty.Visible = true
    end
end

local function EH_hideEmpty()
    if EHUI.empty and EHUI.empty.Parent then
        EHUI.empty.Visible = false
    end
end

-- limpa a grade; o contador "gen" cancela qualquer desenho em andamento
local function EH_clearGrid(scroll)
    EHUI.gen = (EHUI.gen or 0) + 1
    for _, v in ipairs(scroll:GetChildren()) do
        if v:IsA("Frame") then
            v:Destroy()
        end
    end
    EH_hideEmpty()
end

-- card leve: miniatura clicavel + nome + dois selos (atalho e favorito)
local function EH_renderCard(scroll, name, id, isFavorite)
    local cleanId = tostring(id):gsub("%D", "")
    local curName = tostring(name)

    local card = Instance.new("Frame")
    card.Size = UDim2.new(0, 96, 0, 126)
    card.BackgroundTransparency = 1
    card.Parent = scroll

    local thumb = Instance.new("ImageButton")
    thumb.Size = UDim2.new(0, 96, 0, 96)
    thumb.BackgroundColor3 = UI.surface
    thumb.BorderSizePixel = 0
    thumb.AutoButtonColor = false
    thumb.ScaleType = Enum.ScaleType.Crop
    thumb.Image = "rbxthumb://type=Asset&id=" .. cleanId .. "&w=150&h=150"
    thumb.Parent = card
    UI.corner(thumb, 10)
    UI.stroke(thumb, UI.border, 1, 0.3)

    -- o nome so e editavel na aba de favoritos
    local editable = (EH_currentMode == "Favs" and EH_favorites[cleanId] ~= nil)
    local nameLabel
    if editable then
        nameLabel = Instance.new("TextBox")
        nameLabel.ClearTextOnFocus = false
    else
        nameLabel = Instance.new("TextLabel")
    end
    nameLabel.Size = UDim2.new(1, 0, 0, 26)
    nameLabel.Position = UDim2.new(0, 0, 0, 99)
    nameLabel.BackgroundTransparency = 1
    nameLabel.Text = curName
    nameLabel.TextColor3 = UI.fg
    nameLabel.Font = Enum.Font.SourceSansBold
    nameLabel.TextSize = 11
    nameLabel.TextWrapped = true
    nameLabel.TextXAlignment = Enum.TextXAlignment.Left
    nameLabel.TextYAlignment = Enum.TextYAlignment.Top
    nameLabel.TextTruncate = Enum.TextTruncate.AtEnd
    nameLabel.Parent = card

    if editable then
        nameLabel.FocusLost:Connect(function()
            local t = nameLabel.Text:gsub("^%s+", ""):gsub("%s+$", "")
            local entry = EH_favorites[cleanId]
            if t ~= "" and entry then
                entry.name = t
                curName = t
                nameLabel.Text = t
                EH_save()
            else
                nameLabel.Text = curName
            end
        end)
    end

    local function badge(x, text, size)
        local b = Instance.new("TextButton")
        b.Size = UDim2.new(0, 26, 0, 26)
        b.Position = UDim2.new(0, x, 0, 5)
        b.BackgroundColor3 = Color3.new(0, 0, 0)
        b.BackgroundTransparency = 0.35
        b.BorderSizePixel = 0
        b.AutoButtonColor = false
        b.Text = text
        b.Font = Enum.Font.SourceSansBold
        b.TextSize = size
        b.TextColor3 = Color3.fromRGB(210, 210, 216)
        b.Parent = thumb
        UI.corner(b, 13)
        return b
    end
    local bindBtn = badge(5, "F", 11)
    local favBtn = badge(65, "\u{2665}", 14)

    local function paintFav(on)
        favBtn.TextColor3 = on and UI.accent or Color3.fromRGB(210, 210, 216)
    end
    paintFav(isFavorite)

    local function paintBind(slot)
        if slot > 0 then
            bindBtn.Text = "F" .. slot
            bindBtn.BackgroundColor3 = UI.accent
            bindBtn.BackgroundTransparency = 0
            bindBtn.TextColor3 = Color3.new(1, 1, 1)
        else
            bindBtn.Text = "F"
            bindBtn.BackgroundColor3 = Color3.new(0, 0, 0)
            bindBtn.BackgroundTransparency = 0.35
            bindBtn.TextColor3 = Color3.fromRGB(210, 210, 216)
        end
    end
    paintBind(EH_slotOf(cleanId))

    thumb.MouseButton1Click:Connect(function()
        EH_playEmote(cleanId, curName)
    end)

    favBtn.MouseButton1Click:Connect(function()
        if EH_favorites[cleanId] then
            EH_favorites[cleanId] = nil
            paintFav(false)
            EH_showToast(EH_gui, "Removido dos favoritos", 1.5)
        else
            EH_favorites[cleanId] = { name = curName, id = cleanId }
            paintFav(true)
            EH_showToast(EH_gui, "Adicionado aos favoritos", 1.5)
        end
        EH_save()
        if EH_currentMode == "Favs" and not EH_favorites[cleanId] then
            card:Destroy()
        end
    end)

    bindBtn.MouseButton1Click:Connect(function()
        local slot = EH_cycleBind(curName, cleanId)
        paintBind(slot)
        if slot > 0 then
            EH_showToast(EH_gui, "Atalho F" .. slot .. " (F6 interrompe)", 1.8)
        else
            EH_showToast(EH_gui, "Atalho removido", 1.5)
        end
        if EHUI.refreshBinds then EHUI.refreshBinds() end
    end)
end

-- desenha os cards aos poucos (6 por frame) pra nao travar a tela quando a lista e grande
local function EH_renderBatch(scroll, list)
    local gen = EHUI.gen
    local n = 0
    for _, item in ipairs(list) do
        if EHUI.gen ~= gen or not scroll.Parent then return end
        EH_renderCard(scroll, item.name, item.id, EH_favorites[tostring(item.id)] ~= nil)
        n += 1
        if n % 6 == 0 then task.wait() end
    end
end

local EH_catalogHosts = {
    "https://catalog.roproxy.com",
    "https://catalog.roblox.com",
}

local function EH_fetchCatalog(scroll, keyword, cursor, append)
    if EH_isLoadingCatalog then
        if not append then EH_pendingKeyword = keyword or "" end
        return
    end
    EH_isLoadingCatalog = true
    EH_catalogKeyword = keyword or ""

    if not append then
        EH_clearGrid(scroll)
        EH_catalogCache = {}
        EH_catalogCursor = nil
        EH_showEmpty("Carregando...")
    end

    task.spawn(function()
        local cleanKey = (keyword ~= nil and keyword ~= "" and keyword) or "emote"
        local path = "/v1/search/items/details?Category=12&Limit=30&Keyword=" .. HttpService:UrlEncode(cleanKey)
        if cursor then
            path = path .. "&Cursor=" .. HttpService:UrlEncode(cursor)
        end

        local data = nil
        for _, host in ipairs(EH_catalogHosts) do
            local ok, body = pcall(httpGet, host .. path)
            if ok and body then
                local ok2, decoded = pcall(function() return HttpService:JSONDecode(body) end)
                if ok2 and decoded and decoded.data then
                    data = decoded
                    break
                end
            end
        end

        EH_isLoadingCatalog = false

        if not scroll.Parent or EH_currentMode ~= "Catalog" then
            return
        end

        if not append then EH_hideEmpty() end

        if not data then
            if not append then EH_showEmpty("Erro de conexão.\nToque em Loja para tentar novamente.") end
            EH_showToast(EH_gui, "Falha na conexão", 2.5)
        else
            EH_catalogCursor = data.nextPageCursor
            for _, item in ipairs(data.data) do
                table.insert(EH_catalogCache, item)
            end
            task.spawn(EH_renderBatch, scroll, data.data)
            if #data.data == 0 and not append then
                EH_showEmpty("Nenhum emote encontrado.")
            end
        end

        if EH_pendingKeyword ~= nil then
            local k = EH_pendingKeyword
            EH_pendingKeyword = nil
            EH_fetchCatalog(scroll, k, nil, false)
        end
    end)
end

local function EH_buildGui()
    if EH_gui then EH_gui:Destroy(); EH_gui = nil; EH_mainFrame = nil end

    local W, H = 336, 484
    local ehConns = {}
    EHUI = { gen = 0 }

    local gui = Instance.new("ScreenGui")
    gui.Name = "EmoteHubV5"
    gui.IgnoreGuiInset = true
    gui.ResetOnSpawn = false
    gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    gui.Parent = CoreGui
    EH_gui = gui
    EH_isMinimized = false

    gui.Destroying:Connect(function()
        for _, c in ipairs(ehConns) do
            pcall(function() c:Disconnect() end)
        end
    end)

    -- janela
    local P = UI.panel(gui, "Main", W, H, "Emote Hub", 1, "v5  -  atalhos F1 a F5  -  F6 interrompe")
    local mainFrame = P.root
    mainFrame.AnchorPoint = Vector2.new(0.5, 0.5)
    mainFrame.Position = UDim2.new(0.5, 0, 0.5, 0)
    mainFrame.Active = true
    mainFrame.ClipsDescendants = true
    EH_mainFrame = mainFrame
    EH_originalSize = UDim2.fromOffset(W, H)
    UI.fit(mainFrame, W, H)
    makeDraggable(mainFrame, P.header)

    mainFrame.Size = UDim2.fromOffset(W, 0)
    EH_tween(mainFrame, { Size = EH_originalSize }, 0.35, Enum.EasingStyle.Quint)

    local minimizeBtn = UI.button(P.header, "-", UDim2.new(0, 28, 0, 28), UDim2.new(1, -70, 0, 7))
    minimizeBtn.Font = Enum.Font.SourceSansBold
    minimizeBtn.TextColor3 = UI.fg

    P.close.MouseButton1Click:Connect(function()
        EH_tween(mainFrame, { Size = UDim2.fromOffset(W, 0) }, 0.25, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
        task.wait(0.25)
        gui:Destroy()
        EH_gui = nil
        EH_mainFrame = nil
    end)

    local content = P.body

    -- ===== abas (controle segmentado) =====
    local tabBar = Instance.new("Frame")
    tabBar.Size = UDim2.new(0, W - 24, 0, 34)
    tabBar.Position = UDim2.new(0, 12, 0, 8)
    tabBar.BackgroundColor3 = UI.surface
    tabBar.BackgroundTransparency = 0
    tabBar.BorderSizePixel = 0
    tabBar.Parent = content
    UI.corner(tabBar, 0)
    UI.stroke(tabBar, UI.accent, 3, 0)
    local tabInner = Instance.new("Frame")
    tabInner.Size = UDim2.new(1, -8, 1, -8)
    tabInner.Position = UDim2.new(0, 4, 0, 4)
    tabInner.BackgroundTransparency = 1
    tabInner.Parent = tabBar

    local tabKeys = { "TRENDS", "LOJA", "FAVS", "RECENTES", "FERRAM" }
    local tabLabels = { TRENDS = "Trends", LOJA = "Loja", FAVS = "Favs", RECENTES = "Recentes", FERRAM = "Ferram." }
    local tabModes = { TRENDS = "Trends", LOJA = "Catalog", FAVS = "Favs", RECENTES = "Recent", FERRAM = "Tools" }
    local tabs = {}
    for i, key in ipairs(tabKeys) do
        local btn = Instance.new("TextButton")
        btn.Size = UDim2.new(0.2, 0, 1, 0)
        btn.Position = UDim2.new((i - 1) * 0.2, 0, 0, 0)
        btn.BackgroundColor3 = UI.accent
        btn.BackgroundTransparency = 1
        btn.BorderSizePixel = 0
        btn.AutoButtonColor = false
        btn.Text = tabLabels[key]
        btn.TextColor3 = UI.muted
        btn.Font = Enum.Font.SourceSansBold
        btn.TextSize = 11
        btn.Parent = tabInner
        UI.corner(btn, 6)
        tabs[key] = btn
    end

    local function setActiveTab(name)
        for n, btn in pairs(tabs) do
            local on = (n == name)
            btn.BackgroundTransparency = on and 0 or 1
            btn.TextColor3 = on and Color3.new(1, 1, 1) or UI.muted
            btn.Font = on and Enum.Font.SourceSansBold or Enum.Font.SourceSansBold
        end
    end

    -- ===== busca =====
    local searchBox, searchFrame = UI.input(content, "Buscar emotes...", UDim2.new(0, W - 24, 0, 34), UDim2.new(0, 12, 0, 48))

    -- ===== lista (grade de cards) =====
    local LIST_SIZE = UDim2.new(0, W - 12, 0, 253)
    local LIST_POS = UDim2.new(0, 6, 0, 90)

    local scroll = Instance.new("ScrollingFrame")
    scroll.Size = LIST_SIZE
    scroll.Position = LIST_POS
    scroll.BackgroundTransparency = 1
    scroll.BorderSizePixel = 0
    scroll.ScrollBarThickness = 3
    scroll.ScrollBarImageColor3 = UI.accent
    scroll.CanvasSize = UDim2.new(0, 0, 0, 0)
    scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
    scroll.Parent = content

    local grid = Instance.new("UIGridLayout")
    grid.CellSize = UDim2.new(0, 96, 0, 126)
    grid.CellPadding = UDim2.new(0, 8, 0, 8)
    grid.HorizontalAlignment = Enum.HorizontalAlignment.Center
    grid.SortOrder = Enum.SortOrder.LayoutOrder
    grid.Parent = scroll
    local gridPad = Instance.new("UIPadding")
    gridPad.PaddingTop = UDim.new(0, 4)
    gridPad.PaddingBottom = UDim.new(0, 10)
    gridPad.Parent = scroll

    local emptyLabel = UI.text(content, "", LIST_SIZE, LIST_POS,
        { TextColor3 = UI.muted, TextWrapped = true, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Center,
          Font = Enum.Font.SourceSansBold, Visible = false })
    EHUI.empty = emptyLabel

    -- ===== aba de ferramentas =====
    local toolsFrame = Instance.new("ScrollingFrame")
    toolsFrame.Size = UDim2.new(0, W - 12, 0, 295)
    toolsFrame.Position = UDim2.new(0, 6, 0, 48)
    toolsFrame.BackgroundTransparency = 1
    toolsFrame.BorderSizePixel = 0
    toolsFrame.ScrollBarThickness = 3
    toolsFrame.ScrollBarImageColor3 = UI.accent
    toolsFrame.CanvasSize = UDim2.new(0, 0, 0, 0)
    toolsFrame.AutomaticCanvasSize = Enum.AutomaticSize.Y
    toolsFrame.Visible = false
    toolsFrame.Parent = content

    local toolsList = Instance.new("UIListLayout")
    toolsList.Padding = UDim.new(0, 8)
    toolsList.SortOrder = Enum.SortOrder.LayoutOrder
    toolsList.Parent = toolsFrame
    local toolsPad = Instance.new("UIPadding")
    toolsPad.PaddingLeft = UDim.new(0, 6)
    toolsPad.PaddingRight = UDim.new(0, 10)
    toolsPad.PaddingBottom = UDim.new(0, 10)
    toolsPad.Parent = toolsFrame

    local function mkCard(titleText, height, order)
        local f = Instance.new("Frame")
        f.Size = UDim2.new(1, 0, 0, height)
        f.BackgroundColor3 = UI.surface
        f.BackgroundTransparency = 0
        f.BorderSizePixel = 0
        f.LayoutOrder = order
        f.Parent = toolsFrame
        UI.corner(f, 0)
        UI.stroke(f, UI.accent, 2, 0)
        UI.text(f, titleText, UDim2.new(1, -24, 0, 18), UDim2.new(0, 12, 0, 8),
            { Font = Enum.Font.SourceSansBold, TextSize = 12, TextColor3 = UI.glow })
        return f
    end

    local function digitsOf(t)
        return (tostring(t):gsub("%D", ""))
    end

    -- tocar por ID
    local secId = mkCard("Tocar por ID", 88, 1)
    local idBox = UI.input(secId, "ID da animação", UDim2.new(1, -148, 0, 34), UDim2.new(0, 12, 0, 38))
    local idPlay = UI.button(secId, "Tocar", UDim2.new(0, 56, 0, 34), UDim2.new(1, -130, 0, 38), "primary")
    local idFav = UI.button(secId, "Salvar", UDim2.new(0, 56, 0, 34), UDim2.new(1, -68, 0, 38))

    idPlay.MouseButton1Click:Connect(function()
        local id = digitsOf(idBox.Text)
        if id == "" then
            EH_showToast(gui, "ID inválido", 1.5)
            return
        end
        EH_playEmote(id, "ID " .. id)
    end)
    idFav.MouseButton1Click:Connect(function()
        local id = digitsOf(idBox.Text)
        if id == "" then
            EH_showToast(gui, "ID inválido", 1.5)
            return
        end
        EH_favorites[id] = { name = "ID " .. id, id = id }
        EH_save()
        EH_showToast(gui, "Salvo! Renomeie na aba Favs", 2)
    end)

    -- copiar emote de um jogador
    local secCopy = mkCard("Copiar emote de um jogador", 168, 2)
    local copyBox = UI.input(secCopy, "nome do jogador", UDim2.new(1, -100, 0, 34), UDim2.new(0, 12, 0, 38))
    local copyBtn = UI.button(secCopy, "Copiar", UDim2.new(0, 70, 0, 34), UDim2.new(1, -82, 0, 38), "primary")

    local function switchRow(y, title, desc, value, onChange)
        UI.text(secCopy, title, UDim2.new(1, -80, 0, 16), UDim2.new(0, 12, 0, y))
        UI.text(secCopy, desc, UDim2.new(1, -80, 0, 14), UDim2.new(0, 12, 0, y + 17),
            { TextSize = 10, TextColor3 = UI.muted })
        return UI.switch(secCopy, UDim2.new(1, -52, 0, y + 5), value, onChange)
    end
    local swSync = switchRow(86, "Sincronizar tempo", "Mantém seu emote no mesmo ponto do dele",
        EH_syncEnabled, function(v) EH_syncEnabled = v end)
    local swFollow = switchRow(126, "Acompanhar jogador", "Troca de emote junto e cancela se você andar",
        EHF.enabled, function(v)
            EHF.enabled = v
            if not v then EHF.clear() end
            EH_save()
        end)
    EHUI.refreshSync = function() swSync.set(EH_syncEnabled) end
    EHUI.refreshFollow = function() swFollow.set(EHF.enabled) end

    copyBtn.MouseButton1Click:Connect(function()
        if copyBox.Text == "" then
            EH_showToast(gui, "Digite o nome do jogador", 1.5)
            return
        end
        if EH_copyFrom(copyBox.Text) then
            EH_showToast(gui, "Emote copiado", 1.5)
        else
            EH_showToast(gui, "Não foi possível copiar", 1.8)
        end
    end)

    -- atalhos
    local secBind = mkCard("Atalhos (F1 a F5)", 232, 3)
    local bindRows = {}
    for i = 1, 5 do
        local y = 34 + (i - 1) * 30
        local chip = UI.text(secBind, "F" .. i, UDim2.new(0, 34, 0, 24), UDim2.new(0, 12, 0, y),
            { BackgroundTransparency = 0, BackgroundColor3 = UI.raised, TextColor3 = UI.accent,
              Font = Enum.Font.SourceSansBold, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Center })
        UI.corner(chip, 6)
        local nameLbl = UI.text(secBind, "(vazio)", UDim2.new(1, -118, 0, 24), UDim2.new(0, 54, 0, y),
            { TextColor3 = UI.muted, TextTruncate = Enum.TextTruncate.AtEnd })
        local clearBtn = UI.button(secBind, "X", UDim2.new(0, 28, 0, 24), UDim2.new(1, -40, 0, y))
        clearBtn.TextColor3 = UI.muted
        clearBtn.Visible = false
        clearBtn.MouseButton1Click:Connect(function()
            EH_binds[tostring(i)] = nil
            EH_save()
            EHUI.refreshBinds()
        end)
        bindRows[i] = { name = nameLbl, clear = clearBtn }
    end
    UI.text(secBind, "Toque no F de um card para definir o atalho. F6 interrompe o emote. Também funciona com ;emote 1.",
        UDim2.new(1, -24, 0, 32), UDim2.new(0, 12, 0, 190),
        { TextSize = 10, TextColor3 = UI.muted, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top })

    EHUI.refreshBinds = function()
        for i = 1, 5 do
            local d = EH_binds[tostring(i)]
            local row = bindRows[i]
            row.name.Text = d and d.name or "(vazio)"
            row.name.TextColor3 = d and UI.fg or UI.muted
            row.clear.Visible = d ~= nil
        end
    end
    EHUI.refreshBinds()

    -- ===== barra de reproducao (embaixo) =====
    local BAR_W = W - 16
    local bar = Instance.new("Frame")
    bar.Size = UDim2.new(0, BAR_W, 0, 86)
    bar.Position = UDim2.new(0, 8, 1, -92)
    bar.BackgroundColor3 = UI.surface
    bar.BackgroundTransparency = 0
    bar.BorderSizePixel = 0
    bar.Parent = content
    UI.corner(bar, 0)
    UI.stroke(bar, UI.accent, 3, 0)

    local nowLabel = UI.text(bar, "Nada tocando", UDim2.new(1, -24, 0, 16), UDim2.new(0, 12, 0, 8),
        { Font = Enum.Font.SourceSansBold, TextSize = 12, TextColor3 = UI.muted, TextTruncate = Enum.TextTruncate.AtEnd })
    EHUI.now = nowLabel
    if EH_currentTrack then
        nowLabel.Text = "Tocando agora"
        nowLabel.TextColor3 = UI.fg
    end

    -- velocidade
    UI.text(bar, "Vel.", UDim2.new(0, 28, 0, 20), UDim2.new(0, 12, 0, 30), { TextSize = 11, TextColor3 = UI.muted })
    local hit = Instance.new("Frame")
    hit.Size = UDim2.new(0, BAR_W - 12 - 44 - 12 - 54, 0, 20)
    hit.Position = UDim2.new(0, 44, 0, 30)
    hit.BackgroundTransparency = 1
    hit.Parent = bar

    local sBack = Instance.new("Frame")
    sBack.Size = UDim2.new(1, 0, 0, 4)
    sBack.Position = UDim2.new(0, 0, 0.5, -2)
    sBack.BackgroundColor3 = UI.raised
    sBack.BorderSizePixel = 0
    sBack.Parent = hit
    UI.corner(sBack, 2)
    local sFill = Instance.new("Frame")
    sFill.Size = UDim2.new(0.3, 0, 1, 0)
    sFill.BackgroundColor3 = UI.accent
    sFill.BorderSizePixel = 0
    sFill.Parent = sBack
    UI.corner(sFill, 2)
    local sKnob = Instance.new("Frame")
    sKnob.Size = UDim2.new(0, 14, 0, 14)
    sKnob.Position = UDim2.new(0.3, -7, 0.5, -7)
    sKnob.BackgroundColor3 = Color3.fromRGB(240, 240, 245)
    sKnob.BorderSizePixel = 0
    sKnob.Parent = hit
    UI.corner(sKnob, 7)

    local velValue = Instance.new("TextButton")
    velValue.Size = UDim2.new(0, 48, 0, 20)
    velValue.Position = UDim2.new(1, -60, 0, 30)
    velValue.BackgroundTransparency = 1
    velValue.Text = "1.00x"
    velValue.TextColor3 = UI.fg
    velValue.Font = Enum.Font.SourceSansBold
    velValue.TextSize = 12
    velValue.AutoButtonColor = false
    velValue.Parent = bar

    local function setSliderVisual()
        local r = math.clamp((EH_speed - 0.1) / 2.9, 0, 1)
        sFill.Size = UDim2.new(r, 0, 1, 0)
        sKnob.Position = UDim2.new(r, -7, 0.5, -7)
        velValue.Text = string.format("%.2fx", EH_speed)
    end
    setSliderVisual()

    local sliding = false
    local function sliderFromX(x)
        local r = math.clamp((x - hit.AbsolutePosition.X) / math.max(hit.AbsoluteSize.X, 1), 0, 1)
        local sp = 0.1 + r * 2.9
        EH_speed = math.floor(sp * 20 + 0.5) / 20
        setSliderVisual()
        EH_applySpeed()
    end
    hit.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            sliding = true
            sliderFromX(input.Position.X)
        end
    end)
    table.insert(ehConns, UserInputService.InputChanged:Connect(function(input)
        if sliding and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            sliderFromX(input.Position.X)
        end
    end))
    table.insert(ehConns, UserInputService.InputEnded:Connect(function(input)
        if sliding and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) then
            sliding = false
            EH_save()
        end
    end))
    velValue.MouseButton1Click:Connect(function()
        EH_speed = 1
        setSliderVisual()
        EH_applySpeed()
        EH_save()
    end)

    -- botoes: pausar, parar, loop, auto-stop
    local btnRow = Instance.new("Frame")
    btnRow.Size = UDim2.new(1, -24, 0, 26)
    btnRow.Position = UDim2.new(0, 12, 0, 54)
    btnRow.BackgroundTransparency = 1
    btnRow.Parent = bar
    local btnLay = Instance.new("UIListLayout")
    btnLay.FillDirection = Enum.FillDirection.Horizontal
    btnLay.Padding = UDim.new(0, 6)
    btnLay.SortOrder = Enum.SortOrder.LayoutOrder
    btnLay.Parent = btnRow

    local function rowBtn(text, order)
        local b = UI.button(btnRow, text, UDim2.new(0.25, -5, 1, 0))
        b.LayoutOrder = order
        b.TextSize = 11
        return b
    end
    local pauseBtn = rowBtn("Pausar", 1)
    local stopBtn = rowBtn("Parar", 2)
    local loopBtn = rowBtn("Loop", 3)
    local autoBtn = rowBtn("Auto-stop", 4)
    EHUI.pause = pauseBtn
    stopBtn.TextColor3 = Color3.fromRGB(255, 80, 80)

    local function paintToggle(btn, on)
        btn.BackgroundColor3 = on and UI.accent or UI.raised
        btn.TextColor3 = on and Color3.new(1, 1, 1) or UI.muted
    end
    paintToggle(loopBtn, EH_loop)
    paintToggle(autoBtn, EH_autoStop)
    EH_refreshPause()
    EHUI.refreshToggles = function()
        paintToggle(loopBtn, EH_loop)
        paintToggle(autoBtn, EH_autoStop)
    end

    loopBtn.MouseButton1Click:Connect(function()
        EH_loop = not EH_loop
        paintToggle(loopBtn, EH_loop)
        if EH_currentTrack then
            pcall(function() EH_currentTrack.Looped = EH_loop end)
        end
        EH_save()
    end)
    autoBtn.MouseButton1Click:Connect(function()
        EH_autoStop = not EH_autoStop
        paintToggle(autoBtn, EH_autoStop)
        EH_save()
    end)
    pauseBtn.MouseButton1Click:Connect(function()
        EH_togglePause()
    end)
    stopBtn.MouseButton1Click:Connect(function()
        EH_stopCurrent()
        EH_showToast(gui, "Animação interrompida", 1.5)
    end)

    -- ===== desenho por aba =====
    local function renderMode()
        local q = searchBox.Text:lower()
        if EH_currentMode == "Catalog" then
            EH_fetchCatalog(scroll, searchBox.Text, nil, false)
            return
        end
        EH_clearGrid(scroll)
        local list = {}
        local emptyMsg = "Nada por aqui."
        if EH_currentMode == "Trends" then
            for _, e in ipairs(EH_trendEmotes) do
                list[#list + 1] = { name = e.name, id = e.id }
            end
            emptyMsg = "Nenhum trend encontrado."
        elseif EH_currentMode == "Favs" then
            for _, d in pairs(EH_favorites) do
                list[#list + 1] = { name = d.name, id = d.id }
            end
            table.sort(list, function(a, b) return a.name:lower() < b.name:lower() end)
            emptyMsg = "Nenhum favorito ainda.\nToque no coração dos cards."
        elseif EH_currentMode == "Recent" then
            for _, d in ipairs(EH_recents) do
                list[#list + 1] = { name = d.name, id = d.id }
            end
            emptyMsg = "Nada tocado ainda."
        end
        local filtered = {}
        for _, e in ipairs(list) do
            if q == "" or tostring(e.name):lower():find(q, 1, true) then
                filtered[#filtered + 1] = e
            end
        end
        if #filtered == 0 then
            EH_showEmpty(emptyMsg)
            return
        end
        task.spawn(EH_renderBatch, scroll, filtered)
    end

    local placeholders = {
        Trends = "Filtrar trends...",
        Catalog = "Buscar na loja...",
        Favs = "Filtrar favoritos...",
        Recent = "Filtrar recentes...",
    }

    local function switchTab(key)
        local mode = tabModes[key]
        EH_currentMode = mode
        setActiveTab(key)
        local isTools = (mode == "Tools")
        scroll.Visible = not isTools
        toolsFrame.Visible = isTools
        searchFrame.Visible = not isTools
        if isTools then
            EH_hideEmpty()
            EHUI.gen = (EHUI.gen or 0) + 1
            EHUI.refreshBinds()
            return
        end
        searchBox.PlaceholderText = placeholders[mode] or "Buscar..."
        renderMode()
        if mode == "Favs" then
            EH_showToast(gui, "Toque no nome para renomear", 1.8)
        end
    end

    for _, key in ipairs(tabKeys) do
        tabs[key].MouseButton1Click:Connect(function()
            switchTab(key)
        end)
    end

    -- rolagem infinita da loja
    scroll:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
        if EH_currentMode ~= "Catalog" then return end
        if not EH_catalogCursor then return end
        if EH_isLoadingCatalog then return end
        local canvasHeight = scroll.AbsoluteCanvasSize.Y
        local scrollPos = scroll.CanvasPosition.Y
        local viewHeight = scroll.AbsoluteSize.Y
        if canvasHeight > 0 and (scrollPos + viewHeight) >= (canvasHeight - 200) then
            EH_fetchCatalog(scroll, EH_catalogKeyword, EH_catalogCursor, true)
        end
    end)

    local searchDebounce = nil
    searchBox:GetPropertyChangedSignal("Text"):Connect(function()
        if searchDebounce then task.cancel(searchDebounce) end
        searchDebounce = task.delay(0.45, function()
            if EH_currentMode ~= "Tools" and scroll.Parent then
                renderMode()
            end
        end)
    end)

    -- ===== bolinha NPC (janela minimizada): anel vermelho girando + 0 e 1 caindo =====
    local BUB = 64
    local bubble = Instance.new("Frame")
    bubble.Name = "NPCBubble"
    bubble.Size = UDim2.fromOffset(BUB, BUB)
    bubble.AnchorPoint = Vector2.new(0.5, 0.5)
    bubble.Position = UDim2.new(0, 48, 0.5, 0)
    bubble.BackgroundColor3 = Color3.fromRGB(22, 6, 9)
    bubble.BackgroundTransparency = 0.05
    bubble.BorderSizePixel = 0
    bubble.ZIndex = 10
    bubble.Active = true
    bubble.Visible = false
    bubble.Parent = gui
    UI.corner(bubble, BUB / 2)

    local ring = UI.stroke(bubble, UI.accent, 2.5, 0)
    local ringGrad = Instance.new("UIGradient")
    ringGrad.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 70, 80)),
        ColorSequenceKeypoint.new(0.5, Color3.fromRGB(70, 8, 14)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 70, 80)),
    })
    ringGrad.Parent = ring
    local ringSpin = TweenService:Create(ringGrad,
        TweenInfo.new(2.4, Enum.EasingStyle.Linear, Enum.EasingDirection.In, -1), { Rotation = 360 })
    local ringPulse = TweenService:Create(ring,
        TweenInfo.new(0.9, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Thickness = 3.8 })

    local function rnd4()
        local s = ""
        for _ = 1, 4 do
            s = s .. ((math.random() < 0.5) and "0" or "1")
        end
        return s
    end

    local rainY = { 4, 14, 40, 50 }
    local rainAlpha = { 0.82, 0.62, 0.42, 0.22 }
    local rainRows = {}
    for i = 1, 4 do
        rainRows[i] = UI.text(bubble, rnd4(), UDim2.new(1, 0, 0, 10), UDim2.new(0, 0, 0, rainY[i]), {
            Font = Enum.Font.SourceSansBold,
            TextSize = 10,
            TextColor3 = Color3.fromRGB(255, 50, 60),
            TextTransparency = rainAlpha[i],
            TextXAlignment = Enum.TextXAlignment.Center,
            ZIndex = 11,
        })
    end

    local npcLabel = UI.text(bubble, "NPC", UDim2.new(1, 0, 0, 16), UDim2.new(0, 0, 0, 24), {
        Font = Enum.Font.SourceSansBold,
        TextSize = 14,
        TextColor3 = Color3.fromRGB(255, 92, 100),
        TextXAlignment = Enum.TextXAlignment.Center,
        TextStrokeTransparency = 0.5,
        TextStrokeColor3 = Color3.fromRGB(80, 0, 0),
        ZIndex = 12,
    })

    local popScale = Instance.new("UIScale")
    popScale.Parent = bubble

    -- os 0 e 1 descem pelas 4 linhas (efeito matrix) enquanto a bolinha esta visivel
    task.spawn(function()
        while bubble.Parent do
            if bubble.Visible then
                for i = 4, 2, -1 do
                    rainRows[i].Text = rainRows[i - 1].Text
                end
                rainRows[1].Text = rnd4()
                task.wait(0.13)
            else
                task.wait(0.4)
            end
        end
    end)

    -- de vez em quando o NPC "glitcha" trocando letras por 0 e 1
    task.spawn(function()
        local glitch = { "N0C", "NP1", "1PC", "NP0", "N1C" }
        while bubble.Parent do
            task.wait(1.2 + math.random() * 1.8)
            if bubble.Parent and bubble.Visible then
                for _ = 1, 3 do
                    npcLabel.Text = glitch[math.random(1, #glitch)]
                    task.wait(0.06)
                end
                npcLabel.Text = "NPC"
            end
        end
    end)

    local function setMinimized(on)
        EH_isMinimized = on
        if on then
            -- a bolinha aparece em cima de onde a janela estava, sempre dentro da tela
            local gs = gui.AbsoluteSize
            local ap = mainFrame.AbsolutePosition
            local half = BUB / 2 + 4
            local x = math.clamp(ap.X + half + 8, half, math.max(gs.X - half, half))
            local y = math.clamp(ap.Y + half + 8, half, math.max(gs.Y - half, half))
            bubble.Position = UDim2.fromOffset(x, y)
            mainFrame.Visible = false
            bubble.Visible = true
            popScale.Scale = 0.3
            TweenService:Create(popScale, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
                { Scale = 1 }):Play()
            ringSpin:Play()
            ringPulse:Play()
        else
            ringSpin:Pause()
            ringPulse:Pause()
            bubble.Visible = false
            mainFrame.Visible = true
        end
    end
    minimizeBtn.MouseButton1Click:Connect(function() setMinimized(true) end)
    makeDraggable(bubble, bubble, function() setMinimized(false) end)

    local startKey = "TRENDS"
    if EH_currentMode == "Catalog" then startKey = "LOJA"
    elseif EH_currentMode == "Favs" then startKey = "FAVS"
    elseif EH_currentMode == "Recent" then startKey = "RECENTES"
    end
    switchTab(startKey)
    EH_showToast(gui, "Emote Hub ativo", 2.2)
end

-- ============================================
-- MUSIC PLAYER EMBUTIDO (YouTube Music Player sem loadstring)
-- ============================================
-- ==============================================================
--  MUSIC PLAYER EMBUTIDO  (YouTube Music Player, versao sem chat)
--  Substitui o loadstring do ;music: o player agora roda direto daqui,
--  sem baixar nem executar nenhum codigo da internet.
--
--  Ja esta integrado: o ;music chama UT.openMusic() la no handleCommand.
-- ==============================================================
do
local function carregarYmp()
local notify -- o notify do player fica so aqui dentro e nao mexe no do admin
-- YouTube Music Player (original: zxcursedsocute) - versao limpa SEM chat global e SEM mensagens privadas
-- PARTE 1: setup, helpers, notificacao, tela de carregamento, pastas e arquivos

getgenv().YMP = getgenv().YMP or false
if getgenv().YMP then return end
getgenv().YMP = true
task.wait(0.5)

local safe = cloneref or function(x) return x end

-- ===== servicos =====
local CoreGui          = safe(game:GetService("CoreGui"))
local StarterGui       = safe(game:GetService("StarterGui"))
local HttpService      = safe(game:GetService("HttpService"))
local Lighting         = safe(game:GetService("Lighting"))
local Players          = safe(game:GetService("Players"))
local LogService       = safe(game:GetService("LogService"))
local TweenService     = safe(game:GetService("TweenService"))
local SoundService     = safe(game:GetService("SoundService"))
local Workspace        = safe(game:GetService("Workspace"))
local UserInputService = safe(game:GetService("UserInputService"))

local camera = Workspace.CurrentCamera
local userId = Players.LocalPlayer.UserId
local locale = Players.LocalPlayer.LocaleId:lower()

local screenGui = Instance.new("ScreenGui")
screenGui.Parent = CoreGui
screenGui.IgnoreGuiInset = true
UT.musicGui = screenGui

-- ===== estado e configuracao =====
state = { isPremium = true } -- na versao free tudo vem liberado
filters = { Ordem = "relevance", Data = "any", Duracao = "any", Pagina = 1 }

local API_BASE = (type(getgenv) == "function" and getgenv().YMP_API) or "https://ymp-api.ymp-api.workers.dev"
API_BASE = tostring(API_BASE):gsub("/+$", "")
local API_FALLBACK = (type(getgenv) == "function" and getgenv().YMP_API_FALLBACK) or ""
API_FALLBACK = tostring(API_FALLBACK):gsub("/+$", "")

function apiGet(url)
    local ok, res = pcall(game.HttpGet, game, url)
    if ok and res then return res end
    if API_FALLBACK ~= "" and url:sub(1, #API_BASE) == API_BASE then
        local ok2, res2 = pcall(game.HttpGet, game, API_FALLBACK .. url:sub(#API_BASE + 1))
        if ok2 and res2 then return res2 end
    end
    return nil
end

-- ===== funcoes do executor =====
local requestFn = request or http_request or syn_request or (syn and syn.request)
    or (http and http.request) or (fluxus and fluxus.request) or (getgenv and getgenv().request)
httpRequest = requestFn or (http and http.request_async)

local clipboardFn = setclipboard or toclipboard or (syn and syn.write_clipboard) or (fluxus and fluxus.setclipboard)
function copyToClipboard(text)
    if clipboardFn then pcall(clipboardFn, text) end
end

-- ===== helpers de UI (globais, usados por todas as partes) =====
DARK  = Color3.fromRGB(20, 20, 20)
PANEL = Color3.fromRGB(30, 30, 32)
WHITE = Color3.fromRGB(255, 255, 255)
RED   = Color3.fromRGB(255, 0, 0)
DARKRED = Color3.fromRGB(178, 34, 34)

function Corner(parent, a, b)
    local c = Instance.new("UICorner")
    if b == nil then c.CornerRadius = UDim.new(0, a) else c.CornerRadius = UDim.new(a, b) end
    c.Parent = parent
end

function Stroke(parent, r, g, b, thickness, transparency)
    local s = parent:FindFirstChildOfClass("UIStroke")
    if not s then
        s = Instance.new("UIStroke")
        s.Parent = parent
    end
    s.Color = Color3.fromRGB(r, g, b)
    s.Thickness = thickness
    if transparency ~= nil then s.Transparency = transparency end
end

function new(class, props, parent)
    local o = Instance.new(class)
    for k, v in pairs(props or {}) do o[k] = v end
    o.Parent = parent
    return o
end

function makeText(parent, text, size, pos, color, props)
    local t = new("TextLabel", {
        Size = size, Position = pos, BackgroundTransparency = 1, Text = text,
        TextColor3 = color or WHITE, Font = Enum.Font.SourceSansBold, TextScaled = true,
    }, parent)
    for k, v in pairs(props or {}) do t[k] = v end
    return t
end

function makeBox(parent, placeholder, size, pos, default)
    local b = new("TextBox", {
        Size = size, Position = pos, BackgroundColor3 = DARK, Text = default or "",
        PlaceholderText = placeholder, PlaceholderColor3 = Color3.fromRGB(160, 160, 160),
        TextColor3 = WHITE, Font = Enum.Font.SourceSansBold, TextScaled = true, ClearTextOnFocus = false,
    }, parent)
    Corner(b, 5)
    return b
end

function makeButton(parent, text, size, pos, color)
    local b = new("TextButton", {
        Size = size, Position = pos, BackgroundColor3 = DARK, Text = text, TextColor3 = color or WHITE,
        Font = Enum.Font.SourceSansBold, TextScaled = true, AutoButtonColor = false, BorderSizePixel = 0,
    }, parent)
    Corner(b, 5)
    return b
end

function makePanel(parent, size, pos)
    local f = new("Frame", { Size = size, Position = pos, BackgroundColor3 = PANEL, BorderSizePixel = 0 }, parent)
    Corner(f, 5)
    Stroke(f, 50, 50, 50, 1.5)
    return f
end

-- Arrastar (clamp = true prende na tela). Atributos Blocked/Moved evitam clique depois de arrastar
function Draggable(obj, clamp)
    if not obj or not obj:IsA("GuiObject") then return end
    local dragging, dragInput, startPos, startObjPos = false, nil, nil, nil
    obj:SetAttribute("Blocked", false)
    obj:SetAttribute("Moved", false)

    local function update(input)
        local delta = input.Position - startPos
        if not obj:GetAttribute("Moved") and delta.Magnitude > 2 then obj:SetAttribute("Moved", true) end
        local x, y = startObjPos.X.Offset + delta.X, startObjPos.Y.Offset + delta.Y
        if clamp then
            local gui = obj:FindFirstAncestorWhichIsA("ScreenGui")
            if gui then
                local screen, size, anchor = gui.AbsoluteSize, obj.AbsoluteSize, obj.AnchorPoint
                local st = obj:FindFirstChildWhichIsA("UIStroke")
                local pad = (st and st.Enabled) and st.Thickness or 0
                x = math.clamp(x, -startObjPos.X.Scale * screen.X + anchor.X * size.X + pad,
                    (1 - startObjPos.X.Scale) * screen.X - (1 - anchor.X) * size.X - pad)
                y = math.clamp(y, -startObjPos.Y.Scale * screen.Y + anchor.Y * size.Y + pad,
                    (1 - startObjPos.Y.Scale) * screen.Y - (1 - anchor.Y) * size.Y - pad)
            end
        end
        obj.Position = UDim2.new(startObjPos.X.Scale, x, startObjPos.Y.Scale, y)
    end

    obj.InputBegan:Connect(function(input)
        if dragging then return end
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging, dragInput = true, input
            startPos, startObjPos = input.Position, obj.Position
            obj:SetAttribute("Blocked", true)
            obj:SetAttribute("Moved", false)
            local conn
            conn = input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then
                    dragging, dragInput = false, nil
                    obj:SetAttribute("Blocked", false)
                    conn:Disconnect()
                end
            end)
        end
    end)
    obj.InputChanged:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
            if not dragInput then dragInput = input end
        end
    end)
    UserInputService.InputChanged:Connect(function(input)
        if dragging and input == dragInput then update(input) end
    end)
end

-- ===== sons da interface =====
local uiSound = Instance.new("Sound")
uiSound.Looped = false
uiSound.Parent = SoundService
UT.musicUiSound = uiSound
function playUiSound(assetId)
    uiSound.SoundId = "rbxassetid://" .. tostring(assetId)
    uiSound:Play()
end

-- ===== notificacao (card que cai do topo) =====
local notifCounter, currentNotif = 0, nil
function notify(title, text, duration, soundId)
    title, text = tostring(title or ""), tostring(text or "")
    duration = tonumber(duration) or 3
    if T then title, text = T(title), T(text) end
    notifCounter += 1
    local myId = notifCounter
    pcall(playUiSound, soundId and tostring(soundId) or "129485210015224")

    local holder = CoreGui:FindFirstChild("YmpNotif")
        or new("ScreenGui", { Name = "YmpNotif", ResetOnSpawn = false }, CoreGui)
    if currentNotif and currentNotif.Parent then currentNotif:Destroy() end

    local box = new("ImageButton", {
        Size = UDim2.new(0, 0, 0, 70), Position = UDim2.new(0.5, 0, 0, 10), AnchorPoint = Vector2.new(0.5, 0),
        BackgroundColor3 = Color3.fromRGB(18, 18, 21), BackgroundTransparency = 0.08, BorderSizePixel = 0,
        AutoButtonColor = false, ClipsDescendants = true,
    }, holder)
    Corner(box, 8)
    local stroke = new("UIStroke", { Color = Color3.fromRGB(178, 34, 34), Thickness = 0 }, box)
    makeText(box, title, UDim2.new(1, -10, 0, 25), UDim2.new(0, 5, 0, 5))
    local body = makeText(box, "", UDim2.new(1, -10, 0, 30), UDim2.new(0, 5, 0, 33), Color3.fromRGB(200, 200, 200),
        { TextWrapped = true, TextScaled = false, TextSize = 16 })
    currentNotif = box

    TweenService:Create(box, TweenInfo.new(0.45, Enum.EasingStyle.Elastic, Enum.EasingDirection.Out),
        { Size = UDim2.new(0.45, 0, 0, 70) }):Play()
    task.wait(0.1)
    stroke.Thickness = 2
    body.Text = text

    local closing = false
    local function close()
        if closing then return end
        closing = true
        if not box.Parent then return end
        body.Text = ""
        local t = TweenService:Create(box, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
            { Size = UDim2.new(0, 0, 0, 70) })
        t:Play()
        t.Completed:Connect(function()
            if box then box:Destroy() end
            if currentNotif == box then currentNotif = nil end
        end)
    end
    box.MouseButton1Click:Connect(close)
    task.delay(duration, function() if myId == notifCounter then close() end end)
end

-- ===== tela de carregamento (aparece no inicio e some quando tudo esta pronto) =====
local splashGui, splashOn = nil, false
function toggleSplash()
    if not splashOn then
        splashOn = true
        splashGui = new("ScreenGui", {}, CoreGui)
        local img = new("ImageLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.new(0, 0, 0, 0),
            Position = UDim2.new(0.5, 0, 0.4, 0), BackgroundColor3 = Color3.fromRGB(20, 20, 20),
            Image = "rbxassetid://132058030456598" }, splashGui)
        Corner(img, 5)
        new("UIStroke", { Thickness = 2, Color = Color3.fromRGB(255, 0, 0) }, img)
        local grow = TweenService:Create(img, TweenInfo.new(0.6, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
            { Size = UDim2.new(0.4, 0, 0.5, 0), Position = UDim2.new(0.5, 0, 0.4, 0) })
        grow:Play()
        grow.Completed:Connect(function()
            if not splashOn then return end
            task.spawn(function() -- balancinho pra cima e pra baixo
                while splashOn and img.Parent do
                    local up = TweenService:Create(img, TweenInfo.new(1.2, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut),
                        { Position = UDim2.new(0.5, 0, 0.38, 0) })
                    up:Play() up.Completed:Wait()
                    if not splashOn then break end
                    local down = TweenService:Create(img, TweenInfo.new(1.2, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut),
                        { Position = UDim2.new(0.5, 0, 0.42, 0) })
                    down:Play() down.Completed:Wait()
                end
            end)
        end)
    else
        splashOn = false
        if splashGui then
            local img = splashGui:FindFirstChildWhichIsA("ImageLabel")
            if img then
                local out = TweenService:Create(img, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
                    { Position = UDim2.new(0.5, 0, -0.5, 0), BackgroundTransparency = 1, ImageTransparency = 1 })
                out:Play()
                out.Completed:Connect(function() if splashGui then splashGui:Destroy() splashGui = nil end end)
            else
                splashGui:Destroy() splashGui = nil
            end
        end
    end
end
toggleSplash()

-- ===== versao e aviso do GitHub do autor (so le e mostra, nao executa nada) =====
local okNote, noteText = pcall(game.HttpGet, game,
    "https://raw.githubusercontent.com/zxcursedsocute/Youtube-Music-Player-Free/refs/heads/main/Notifications")
if okNote then
    local okJ, note = pcall(HttpService.JSONDecode, HttpService, noteText)
    if okJ and note then
        local t = (note.title or ""):gsub("%s+", "")
        local x = (note.text or ""):gsub("%s+", "")
        if t ~= "" or x ~= "" then
            StarterGui:SetCore("SendNotification", { Title = note.title or "Empty", Text = note.text or "Empty",
                Icon = "rbxassetid://83758613781843", Duration = 10 })
            task.wait(5)
        end
    end
end

-- ===== o executor tem tudo que precisa? =====
for _, name in ipairs({ "writefile", "readfile", "isfile", "delfile", "listfiles",
    "makefolder", "isfolder", "delfolder", "getcustomasset" }) do
    if type(_G[name] or getgenv()[name]) ~= "function" then
        warn("[YMP] executor sem suporte a: " .. name)
        toggleSplash()
        getgenv().YMP = false
        return
    end
end
if not httpRequest then
    warn("[YMP] executor sem funcao de request")
    toggleSplash()
    getgenv().YMP = false
    return
end

-- ===== pastas e arquivos =====
ROOT = "YouTube Music Player"
for _, folder in ipairs({ ROOT, ROOT .. "/Musics", ROOT .. "/Videos", ROOT .. "/Roblox IDS",
    ROOT .. "/Local Audios", ROOT .. "/Internal", ROOT .. "/Internal/Cache" }) do
    if not isfolder(folder) then makefolder(folder) end
end
if isfolder(ROOT .. "/Cache") then delfolder(ROOT .. "/Cache") end
if not isfile(ROOT .. "/Internal/Data.json") then
    writefile(ROOT .. "/Internal/Data.json", '[{"Key":"","Favorites":[]}]')
end
if not isfile(ROOT .. "/[ IMPORTANT ] README.txt") then
    writefile(ROOT .. "/[ IMPORTANT ] README.txt",
        "[ YouTube Music Player ]\n\nThis script was developed by @zxcursedsocute\nI am deeply grateful for using my script! :D\n\n"
        .. "[>] If you want to add audio files without downloading them using the script's search and download engine, "
        .. "place the MP3 file in the folder \"Local Audios\"\nMake sure the file is not corrupted or too large, "
        .. "otherwise the audio will not play.\n\n[ Social media ]\n\nDiscord server: https://discord.gg/gAk7pm2RVy\n\n"
        .. "YouTube channel: https://youtube.com/@CursedHub-g1s\n\nScriptblox: https://scriptblox.com/u/CursedHub\n\nHave a good game and enjoy!")
end
if not isfile(ROOT .. "/Internal/Cache/ABOUT CACHE.txt") then
    writefile(ROOT .. "/Internal/Cache/ABOUT CACHE.txt",
        "[YouTube Music Player Cache]\n\nThis folder is used to temporarily store images to help things load faster.\n\n"
        .. "All files here will be cleared the first time you execute the script.\n\nYou can ignore everything here without any problem! :D")
end
if isfile(ROOT .. "/[YMP] README.txt") then delfile(ROOT .. "/[YMP] README.txt") end

-- limpa o cache de imagens a cada execucao (menos o ABOUT CACHE.txt)
for _, path in ipairs(listfiles(ROOT .. "/Internal/Cache")) do
    if not string.find(path, "ABOUT CACHE.txt") then pcall(delfile, path) end
end

-- musica de boas-vindas (fica fixa no topo da playlist e nao pode ser apagada)
WELCOME_ID = "LvvrO6JifEA"
pcall(function()
    if not isfile(ROOT .. "/Musics/" .. WELCOME_ID .. ".mp3") then
        writefile(ROOT .. "/Musics/" .. WELCOME_ID .. ".mp3", game:HttpGet(
            "https://github.com/zxcursedsocute/Youtube-Music-Player-Free/raw/refs/heads/main/Welcome.mp3"))
    end
end)


do -- ymp2_02_busca_download.lua
-- YouTube Music Player - PARTE 2: busca, SHA-256, download e VALIDACAO do arquivo baixado
-- Espera existir: API_BASE, apiGet, HttpService, httpRequest, locale, userIdentity,
--   ympSource (fonte atual), filters

-- ===== BUSCA =====
function searchYoutubeFree(query)
    local url = API_BASE .. "/search/youtube/free/" .. HttpService:UrlEncode(query)
    local ok, res = pcall(apiGet, url)
    if not ok or not res then return "error" end
    local okJ, data = pcall(HttpService.JSONDecode, HttpService, res)
    if okJ and type(data) == "table" and data.results then return data.results end
    local low = string.lower(tostring(res))
    if low:find("too many requests") then return "rate" end
    if low:find("no results") then return "sem" end
    return "error"
end

function searchYoutubePremium(order, date, duration, page, key, hwid, query)
    local url = table.concat({ API_BASE, "/search/youtube/premium/",
        tostring(order), "/", tostring(date), "/", tostring(duration), "/",
        tostring(page), "/", tostring(key), "/", tostring(hwid), "/",
        HttpService:UrlEncode(query) })
    local ok, res = pcall(apiGet, url)
    if not ok or not res then return "error" end
    local okJ, data = pcall(HttpService.JSONDecode, HttpService, res)
    if okJ and type(data) == "table" and data.results then return data.results end
    local low = string.lower(tostring(res))
    if low:find("no results") then return "sem" end
    if low:find("request denied") then return "denied" end
    if low:find("too many requests") then return "rate" end
    return "error"
end

-- ===== SHA-256 (usado na prova de trabalho do servidor de download) =====
local K = {
    1116352408,1899447441,3049323471,3921009573,961987163,1508970993,2453635748,2870763221,
    3624381080,310598401,607225278,1426881987,1925078388,2162078206,2614888103,3248222580,
    3835390401,4022224774,264347078,604807628,770255983,1249150122,1555081692,1996064986,
    2554220882,2821834349,2952996808,3210313671,3336571891,3584528711,113926993,338241895,
    666307205,773529912,1294757372,1396182291,1695183700,1986661051,2177026350,2456956037,
    2730485921,2820302411,3259730800,3345764771,3516065817,3600352804,4094571909,275423344,
    430227734,506948616,659060556,883997877,958139571,1322822218,1537002063,1747873779,
    1955562222,2024104815,2227730452,2361852424,2428436474,2756734187,3204031479,3329325298,
}

local function rotr(x, n) return bit32.rrotate(x, n) end
local function add32(...)
    local sum = 0
    for _, v in ipairs({ ... }) do sum = bit32.band(sum + v, 4294967295) end
    return sum
end

local function sha256(msg)
    local len = #msg
    local bytes = { string.byte(msg, 1, len) }
    local bitLen = len * 8
    bytes[#bytes + 1] = 128
    while #bytes % 64 ~= 56 do bytes[#bytes + 1] = 0 end
    local hi, lo = math.floor(bitLen / 4294967296), bitLen % 4294967296
    for i = 24, 0, -8 do bytes[#bytes + 1] = bit32.band(bit32.rshift(hi, i), 255) end
    for i = 24, 0, -8 do bytes[#bytes + 1] = bit32.band(bit32.rshift(lo, i), 255) end

    local h0, h1, h2, h3 = 1779033703, 3144134277, 1013904242, 2773480762
    local h4, h5, h6, h7 = 1359893119, 2600822924, 528734635, 1541459225

    for chunk = 1, #bytes, 64 do
        local w = {}
        for i = 0, 15 do
            local p = chunk + i * 4
            w[i + 1] = bit32.bor(bit32.lshift(bytes[p], 24), bit32.lshift(bytes[p + 1], 16),
                bit32.lshift(bytes[p + 2], 8), bytes[p + 3])
        end
        for i = 17, 64 do
            local a, b = w[i - 15], w[i - 2]
            local s0 = bit32.bxor(rotr(a, 7), rotr(a, 18), bit32.rshift(a, 3))
            local s1 = bit32.bxor(rotr(b, 17), rotr(b, 19), bit32.rshift(b, 10))
            w[i] = add32(w[i - 16], s0, w[i - 7], s1)
        end
        local a, b, c, d, e, f, g, h = h0, h1, h2, h3, h4, h5, h6, h7
        for i = 1, 64 do
            local S1 = bit32.bxor(rotr(e, 6), rotr(e, 11), rotr(e, 25))
            local ch = bit32.bxor(bit32.band(e, f), bit32.band(bit32.bnot(e), g))
            local t1 = add32(h, S1, ch, K[i], w[i])
            local S0 = bit32.bxor(rotr(a, 2), rotr(a, 13), rotr(a, 22))
            local maj = bit32.bxor(bit32.band(a, b), bit32.band(a, c), bit32.band(b, c))
            local t2 = add32(S0, maj)
            h, g, f, e = g, f, e, add32(d, t1)
            d, c, b, a = c, b, a, add32(t1, t2)
        end
        h0, h1, h2, h3 = add32(h0, a), add32(h1, b), add32(h2, c), add32(h3, d)
        h4, h5, h6, h7 = add32(h4, e), add32(h5, f), add32(h6, g), add32(h7, h)
    end
    return string.format("%08x%08x%08x%08x%08x%08x%08x%08x", h0, h1, h2, h3, h4, h5, h6, h7)
end

-- ===== DOWNLOAD (servico p.savenow.to) =====
local DL_HOST      = "https://p.savenow.to"
local DL_REFERER   = "https://en.loader.to/"
local DL_API_KEY   = "dfcb6d76f2f6a9894gjkege8a4ab232222"
local DL_TIMEOUT   = 200 -- segundos esperando o servidor preparar o arquivo
local POW_SLICE    = 0.003 -- tempo maximo por fatia de calculo antes de ceder (task.wait)
local TOKEN_MARGIN = 30

local acceptLanguage = locale:gsub("^(%a+)%-(%a+)$", function(a, b) return a .. "-" .. b:upper() end)
    .. "," .. (locale:match("^(%a+)") or "en") .. ";q=0.9,en-US;q=0.8,en;q=0.7"

local powToken, powExpires, powBusy = nil, 0, false

local function dlHeaders(token, isJson)
    local h = {
        accept = "*/*",
        ["accept-language"] = acceptLanguage,
        referer = DL_REFERER,
        ["sec-ch-ua"] = '"Chromium";v="137", "Not/A)Brand";v="24"',
        ["sec-ch-ua-mobile"] = "?1",
        ["sec-ch-ua-platform"] = '"Android"',
        ["sec-fetch-dest"] = "empty",
        ["sec-fetch-mode"] = "cors",
        ["sec-fetch-site"] = "cross-site",
    }
    if isJson then h["content-type"] = "application/json" end
    if token then h.authorization = "Bearer " .. token end
    return h
end

local function decodeBody(response)
    if not response then return nil end
    local body = response.Body or response.body
    if type(body) ~= "string" then return nil end
    local ok, data = pcall(HttpService.JSONDecode, HttpService, body)
    if not ok or type(data) ~= "table" then return nil end
    return data
end

-- Acha um nonce tal que sha256(salt..":"..nonce) comece com N zeros
local function solvePow(salt, difficulty)
    local n = tonumber(difficulty)
    if not n then return nil end
    local prefix = string.rep("0", n)
    local base = tostring(salt) .. ":"
    local nonce = 0
    while true do
        local t0 = os.clock()
        local yielded = false
        while sha256(base .. tostring(nonce)):sub(1, n) ~= prefix do
            nonce += 1
            if os.clock() - t0 >= POW_SLICE then yielded = true break end
        end
        if yielded then task.wait() else break end
    end
    return tostring(nonce)
end

local function getPowToken()
    if powToken and os.time() < powExpires - TOKEN_MARGIN then return powToken end
    if powBusy then
        local t0 = os.clock()
        while powBusy and os.clock() - t0 < 10 do task.wait() end
        if powToken and os.time() < powExpires - TOKEN_MARGIN then return powToken end
    end
    powBusy = true
    local ok, token, expires = pcall(function()
        local ch = decodeBody(httpRequest({ Url = DL_HOST .. "/api/pow/challenge", Method = "GET", Headers = dlHeaders() }))
        if not ch or ch.salt == nil or ch.difficulty == nil or ch.expires_at == nil or ch.signature == nil then return nil end
        local nonce = solvePow(ch.salt, ch.difficulty)
        if not nonce then return nil end
        local ver = decodeBody(httpRequest({
            Url = DL_HOST .. "/api/pow/verify", Method = "POST", Headers = dlHeaders(nil, true),
            Body = HttpService:JSONEncode({ salt = ch.salt, difficulty = ch.difficulty,
                expires_at = ch.expires_at, signature = ch.signature, nonce = nonce }),
        }))
        if not ver or ver.success ~= true or type(ver.token) ~= "string" then return nil end
        return ver.token, tonumber(ver.expires_at) or tonumber(ch.expires_at) or os.time() + 300
    end)
    powBusy = false
    if not ok or type(token) ~= "string" then return nil end
    powToken, powExpires = token, tonumber(expires) or os.time() + 300
    return powToken
end

-- Retorna "Download1: url\nDownload2: url..." ou "error"
local function requestDownload(videoUrl, format)
    local startedAt = os.clock()
    local token = getPowToken()
    local url = DL_HOST .. "/api/v2/download?format=" .. HttpService:UrlEncode(format)
        .. "&url=" .. HttpService:UrlEncode(videoUrl) .. "&apikey=" .. DL_API_KEY
    local headers = dlHeaders(token)

    local ok, res = pcall(function() return httpRequest({ Url = url, Method = "GET", Headers = headers }) end)
    if not ok then return "error" end
    local info = decodeBody(res)
    if not info or info.success == false or type(info.progress_url) ~= "string" then return "error" end

    task.wait(2)
    local done, stuck = nil, 0
    while os.clock() - startedAt <= DL_TIMEOUT do
        local okP, resP = pcall(function() return httpRequest({ Url = info.progress_url, Method = "GET", Headers = headers }) end)
        local prog = okP and decodeBody(resP)
        if prog then
            if prog.progress == 1000 and type(prog.download_url) == "string" then done = prog break end
            if prog.progress == 1000 then
                stuck += 1
                if stuck >= 2 then break end
            end
        end
        task.wait(2)
    end
    if not done then return "error" end

    local links = {}
    if type(done.download_url) == "string" then links[1] = done.download_url end
    if type(done.alternative_download_urls) == "table" then
        for _, alt in ipairs(done.alternative_download_urls) do
            if #links >= 4 then break end
            if type(alt) == "table" and type(alt.url) == "string" and alt.url ~= done.download_url then
                links[#links + 1] = alt.url
            end
        end
    end
    if #links == 0 then return "error" end

    local lines = {}
    for i = 1, math.min(#links, 4) do lines[i] = "Download" .. i .. ": " .. links[i] end
    return table.concat(lines, "\n")
end

function DownloadMusic(videoUrl) return requestDownload(videoUrl, "mp3") end
function DownloadVideo(videoUrl) return requestDownload(videoUrl, "360") end

-- Transforma o texto "DownloadN: url" em tabela {[N]=url}
function parseDownloadLinks(raw)
    if type(raw) ~= "string" then return nil end
    local out = {}
    for line in string.gmatch(raw, "[^\n]+") do
        local idx, u = string.match(line, "Download(%d+):%s*(.+)")
        if idx and u then out[tonumber(idx)] = u end
    end
    return out
end


-- ===== validacao do arquivo baixado (evita salvar pagina de erro como .mp3 = "arquivo corrompido") =====
local function hexHead(data)
    local out = {}
    for i = 1, math.min(4, #data) do out[#out + 1] = string.format("%02X", data:byte(i)) end
    return table.concat(out, " ")
end

-- devolve true se parece audio que o Roblox toca (mp3 ou ogg); senao devolve false + motivo
function checkAudio(data)
    if type(data) ~= "string" or #data == 0 then return false, "empty download" end
    local head = data:sub(1, 64):lower()
    if head:find("<!doctype", 1, true) or head:find("<html", 1, true) or head:sub(1, 1) == "{" or head:sub(1, 1) == "[" then
        return false, "the server sent an error page instead of audio"
    end
    if #data < 4096 then return false, "file too small (" .. #data .. " bytes, starts with " .. hexHead(data) .. ")" end
    if data:sub(1, 3) == "ID3" then return true end
    local b1, b2 = data:byte(1, 2)
    if b1 == 0xFF and b2 and bit32.band(b2, 0xE0) == 0xE0 then return true end
    if data:sub(1, 4) == "OggS" then return true end
    if data:sub(5, 8) == "ftyp" then return false, "got an m4a/mp4 file, Roblox only plays mp3/ogg" end
    return false, "unknown audio format (starts with " .. hexHead(data) .. ")"
end

function checkVideo(data)
    if type(data) ~= "string" or #data < 10000 then return false, "video file too small or empty" end
    local head = data:sub(1, 64):lower()
    if head:find("<!doctype", 1, true) or head:find("<html", 1, true) then
        return false, "the server sent an error page instead of video"
    end
    return true
end

-- baixa os links ("Download1: url\n...") e devolve o primeiro arquivo valido, ou nil + motivo
function fetchValidFile(rawLinks, kind)
    local links = parseDownloadLinks(rawLinks)
    if not links then return nil, "no download links received" end
    local lastReason = "all download links failed"
    for i = 1, 4 do
        local link = links[i]
        if link and type(link) == "string" then
            for attempt = 1, 2 do
                local ok, data = pcall(game.HttpGet, game, link)
                if ok and type(data) == "string" then
                    local good, why
                    if kind == "audio" then good, why = checkAudio(data) else good, why = checkVideo(data) end
                    if good then return data end
                    lastReason = why or lastReason
                    break -- link respondeu mas o conteudo e ruim: tenta o proximo link
                end
                task.wait(0.5)
            end
        end
    end
    return nil, lastReason
end

end


do -- ymp2_03_ui.lua
-- YouTube Music Player - PARTE 3: interface (medidas, cores e imagens do original)
-- 4 telas: 1 Home, 2 Media Player, 3 Audio adjustment, 4 Add New + painel Playlist
-- Nomes compartilhados ficam GLOBAIS de proposito (limite de 200 locals)

-- ===== janela principal =====
mainFrame = new("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.new(0, 587, 0, 300),
    Position = UDim2.new(0.5, 0, 0.5, 0), BackgroundColor3 = DARK, BorderSizePixel = 0, Active = true,
    Visible = false }, screenGui)
Corner(mainFrame, 5)
Stroke(mainFrame, 255, 0, 0, 5)
Draggable(mainFrame)

-- botao flutuante (estilo dourado da versao premium)
toggleButton = new("ImageButton", { Size = UDim2.new(0, 50, 0, 50), AnchorPoint = Vector2.new(0.5, 0),
    Position = UDim2.new(0.5, 0, 0, 20), BackgroundColor3 = Color3.fromRGB(0, 0, 0),
    Image = "rbxassetid://76673896881913", Visible = false }, screenGui)
Corner(toggleButton, 30)
Stroke(toggleButton, 255, 215, 0, 3)
Draggable(toggleButton, true)

muteButton = new("ImageButton", { Size = UDim2.new(0, 30, 0, 30), Position = UDim2.new(0, 6, 0, 6),
    BackgroundColor3 = RED, Image = "rbxassetid://109518972658686" }, mainFrame)
Corner(muteButton, 30)
Stroke(muteButton, 255, 255, 255, 1)

closeButton = new("ImageButton", { Size = UDim2.new(0, 30, 0, 30), Position = UDim2.new(1, -36, 0, 6),
    BackgroundColor3 = RED }, mainFrame)
Corner(closeButton, 22)
Stroke(closeButton, 255, 255, 255, 1)
new("ImageLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.new(0, 17, 0, 17),
    Position = UDim2.new(0.5, 0, 0.5, 0), BackgroundTransparency = 1, Image = "rbxassetid://119026663645791" }, closeButton)

local titleBar = new("Frame", { Size = UDim2.new(0, 488, 0, 30), Position = UDim2.new(0, 50, 0, 6),
    BackgroundColor3 = PANEL }, mainFrame)
Corner(titleBar, 30)
Stroke(titleBar, 50, 50, 50, 1.5)
local titleText = new("TextLabel", { Size = UDim2.new(1, 0, 1, -4), Position = UDim2.new(0, 0, 0, 2),
    BackgroundTransparency = 1, Text = "Bem-vindo, " .. ((Players.LocalPlayer.DisplayName ~= "" and Players.LocalPlayer.DisplayName) or Players.LocalPlayer.Name), TextColor3 = WHITE, TextScaled = true,
    Font = Enum.Font.Highway }, titleBar)
Stroke(titleText, 0, 0, 0, 1.5)
new("Frame", { Size = UDim2.new(1, 0, 0, 5), Position = UDim2.new(0, 0, 0, 42), BackgroundColor3 = RED,
    BorderSizePixel = 0 }, mainFrame)

-- ===== menu de navegacao (esquerda) =====
local navFrame = makePanel(mainFrame, UDim2.new(0, 160, 1, -61), UDim2.new(0, 7, 0, 54))
navFrame.ClipsDescendants = true
new("Frame", { Size = UDim2.new(1, 0, 0, 2), Position = UDim2.new(0, 0, 0, 42), BackgroundColor3 = Color3.fromRGB(50, 50, 50),
    BorderSizePixel = 0 }, navFrame)
local navTitle = new("Frame", { Size = UDim2.new(0, 150, 0, 32), Position = UDim2.new(0, 5, 0, 5),
    BackgroundColor3 = Color3.fromRGB(185, 34, 34) }, navFrame)
Corner(navTitle, 32)
Stroke(navTitle, 255, 255, 255, 1)
local navPhoto = new("ImageLabel", { Size = UDim2.new(0, 32, 0, 32), BackgroundColor3 = Color3.new(0, 0, 0),
    BackgroundTransparency = 0.5, Image = "rbxassetid://123533799129853" }, navTitle)
Corner(navPhoto, 32)
Stroke(navPhoto, 255, 255, 255, 1)
local navName = makeText(navTitle, "Navigation", UDim2.new(0, 102, 1, 0), UDim2.new(0, 37, 0, 0), RED)
Stroke(navName, 255, 255, 255, 1)

local navBase = new("Frame", { Size = UDim2.new(0, 158, 0, 193), Position = UDim2.new(0, 1, 0, 45),
    BackgroundTransparency = 1, BorderSizePixel = 0, ClipsDescendants = true }, navFrame)
navScroll = new("ScrollingFrame", { Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, BorderSizePixel = 0,
    ScrollBarThickness = 1, ScrollBarImageTransparency = 0.5, CanvasSize = UDim2.new(0, 0, 0, 190) }, navBase)

navButtons = {}
local navNames = { "Home", "Media Player", "Audio adjustment", "Add New" }
local navIcons = { "107770126918811", "79505391139157", "116645068635461", "71048917954785" }
for i, name in ipairs(navNames) do
    local sel = (i == 1)
    local b = new("ImageButton", { Name = "Botao" .. i, Size = UDim2.new(0, 148, 0, 35),
        Position = UDim2.new(0, 5, 0, 5 + (i - 1) * 45), AutoButtonColor = false,
        BackgroundColor3 = sel and Color3.fromRGB(139, 0, 0) or DARK }, navScroll)
    Corner(b, 5)
    Stroke(b, sel and 255 or 50, sel and 0 or 50, sel and 0 or 50, 2)
    local icon = new("ImageLabel", { Size = UDim2.new(0, 35, 0, 35), BackgroundColor3 = DARK,
        Image = "rbxassetid://" .. navIcons[i] }, b)
    Corner(icon, 5)
    Stroke(icon, sel and 255 or 50, sel and 0 or 50, sel and 0 or 50, 2)
    local lbl = makeText(b, name, UDim2.new(0, 103, 1, 0), UDim2.new(0, 41, 0, 0))
    Stroke(lbl, 0, 0, 0, 1.5)
    navButtons[i] = b
end

-- ===== telas =====
screens = {}
for i = 1, 4 do
    screens[i] = new("Frame", { Size = UDim2.new(0, 247, 0, 251), Position = UDim2.new(0, 170, 0, 48),
        BackgroundTransparency = 1, BorderSizePixel = 0, Visible = (i == 1) }, mainFrame)
end

-- ----- Tela 1: Home (Welcome, Creator, Co-Creator, Social dentro de um scroll) -----
do
    local sc = new("ScrollingFrame", { Name = "WelcomeScroll", Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1,
        BorderSizePixel = 0, ScrollBarThickness = 2, ScrollBarImageTransparency = 0.6,
        ScrollingDirection = Enum.ScrollingDirection.Y, CanvasSize = UDim2.new(0, 0, 0, 250) }, screens[1])

    local welcome = makePanel(sc, UDim2.new(0, 235, 0, 43), UDim2.new(0, 6, 0, 6))
    local wl = makeText(welcome, "Welcome", UDim2.new(1, 0, 1, 0), UDim2.new(0, 0, 0, 0), RED)
    Stroke(wl, 255, 255, 255, 1)

    -- quem fez esta versao: troque o nome aqui. O avatar aparece quando e a propria pessoa rodando
    -- (ou preencha REMIXER_USERID com o seu UserId pra aparecer pra todo mundo)
    local REMIXER_NAME, REMIXER_USERID = "unhappy", nil
    local dev = makePanel(sc, UDim2.new(0, 235, 0, 61), UDim2.new(0, 6, 0, 58))
    local devPhoto = new("ImageLabel", { Size = UDim2.new(0, 47, 0, 46), Position = UDim2.new(0, 7, 0, 8),
        BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.5, Image = "rbxassetid://106804518898726" }, dev)
    Corner(devPhoto, 50)
    Stroke(devPhoto, 178, 34, 34, 1.5)
    do
        local lp = Players.LocalPlayer
        local isRemixer = lp.DisplayName == REMIXER_NAME or lp.Name == REMIXER_NAME
        local avatarId = REMIXER_USERID or (isRemixer and lp.UserId or nil)
        if avatarId then
            pcall(function()
                devPhoto.Image = "https://www.roblox.com/headshot-thumbnail/image?userId=" .. tostring(avatarId)
                    .. "&width=420&height=420&format=png"
            end)
        end
    end
    new("Frame", { Size = UDim2.new(0, 2, 1, 0), Position = UDim2.new(0, 62, 0, 0),
        BackgroundColor3 = Color3.fromRGB(50, 50, 50), BorderSizePixel = 0 }, dev)
    local devText = new("TextLabel", { Size = UDim2.new(1, -70, 1, 0), Position = UDim2.new(0, 66, 0, 0),
        BackgroundTransparency = 1, TextColor3 = WHITE, Font = Enum.Font.SourceSansBold, TextScaled = true,
        RichText = true, Text = '<font color="rgb(255,255,255)">Re-creator and Remixer</font>\n<font color="rgb(255,105,140)">\u{2764} '
            .. REMIXER_NAME .. "</font>" }, dev)
    Stroke(devText, 0, 0, 0, 2)

    -- Social
    local social = makePanel(sc, UDim2.new(0, 235, 0, 117), UDim2.new(0, 6, 0, 124))
    local st = makeText(social, "Social", UDim2.new(1, 0, 0, 30), UDim2.new(0, 0, 0, 0), Color3.fromRGB(70, 130, 180))
    Stroke(st, 0, 0, 0, 2)

    local function socialButton(y, color, icon, label)
        local b = new("ImageButton", { Size = UDim2.new(0, 223, 0, 32), Position = UDim2.new(0, 6, 0, y),
            BackgroundColor3 = color }, social)
        Corner(b, 32)
        Stroke(b, 255, 255, 255, 1.5)
        local scale = new("UIScale", {}, b)
        local ic = new("ImageLabel", { Size = UDim2.new(0, 32, 0, 32), BackgroundColor3 = Color3.fromRGB(40, 100, 240),
            Image = "rbxassetid://" .. icon }, b)
        Corner(ic, 32)
        local tx = makeText(b, label, UDim2.new(1, -50, 1, 0), UDim2.new(0, 39, 0, 0), WHITE, { Font = Enum.Font.Garamond })
        Stroke(tx, 0, 0, 0, 1.5)
        return b, scale, ic
    end
    local discordBtn, discordScale, discordIcon = socialButton(40, Color3.fromRGB(143, 42, 234), "90602349315916", "Discord")
    local youBtn, youScale, youIcon = socialButton(79, Color3.fromRGB(178, 34, 34), "111196037573101", "YouTube")

    -- clique com animacao de "apertar" e depois voltar
    local function pressAnim(scale, icon, busy)
        local info = TweenInfo.new(0.07, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
        local back = TweenInfo.new(0.16, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
        local t1 = TweenService:Create(scale, info, { Scale = 0.9 })
        local t2 = TweenService:Create(icon, info, { Rotation = -6 })
        t1:Play() t2:Play()
        t1.Completed:Wait()
        TweenService:Create(scale, back, { Scale = 1 }):Play()
        TweenService:Create(icon, back, { Rotation = 0 }):Play()
    end
    local busyD, busyY = false, false
    discordBtn.MouseButton1Click:Connect(function()
        if busyD then return end
        busyD = true
        pressAnim(discordScale, discordIcon)
        notify("Link copied!", "https://discord.gg/gAk7pm2RVy", 10)
        copyToClipboard("https://discord.gg/gAk7pm2RVy")
        task.wait(0.2)
        busyD = false
    end)
    youBtn.MouseButton1Click:Connect(function()
        if busyY then return end
        busyY = true
        pressAnim(youScale, youIcon)
        notify("YouTube", "@CursedHub-g1s", 10)
        task.wait(0.2)
        busyY = false
    end)
end

-- ----- Tela 2: Media Player -----
coverImage = new("ImageLabel", { Size = UDim2.new(0, 235, 0, 120), Position = UDim2.new(0, 6, 0, 6),
    BackgroundColor3 = PANEL, BorderSizePixel = 0, Image = "rbxassetid://120329190202259" }, screens[2])
Corner(coverImage, 5)
Stroke(coverImage, 50, 50, 50, 1.5)

-- botao transparente por cima da capa: clicar esconde/mostra os controles da capa
coverButton = new("ImageButton", { Size = UDim2.new(0, 235, 0, 120), Position = UDim2.new(0, 6, 0, 6),
    BackgroundTransparency = 1, ClipsDescendants = true, ZIndex = 2 }, screens[2])

local function timeBox(x)
    local f = new("Frame", { Size = UDim2.new(0, 55, 0, 20), Position = UDim2.new(0, x, 0, 6),
        BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.5, ZIndex = 2 }, coverButton)
    Corner(f, 5)
    Stroke(f, 50, 50, 50, 1)
    local l = makeText(f, "00:00", UDim2.new(1, 0, 1, 0), UDim2.new(0, 0, 0, 0), WHITE, { ZIndex = 2 })
    return f, l
end
timeCurrentFrame, timeCurrent = timeBox(6)
timeTotalFrame, timeTotal = timeBox(174)

local function coverRoundButton(image, x)
    local b = new("ImageButton", { Size = UDim2.new(0, 30, 0, 30), Position = UDim2.new(0.5, x, 0.5, -54),
        BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.5, BorderSizePixel = 0, Image = image,
        ZIndex = 2 }, coverButton)
    Corner(b, 30)
    Stroke(b, 50, 50, 50, 1)
    return b
end
repeatButton = coverRoundButton("rbxassetid://72571947341676", -35)
miniButton = coverRoundButton("rbxassetid://102723588572082", 5)

progressBar = new("ImageButton", { Size = UDim2.new(0, 223, 0, 10), Position = UDim2.new(0, 6, 0, 103),
    BackgroundColor3 = Color3.fromRGB(70, 70, 70), BorderSizePixel = 0, AutoButtonColor = false, ZIndex = 2 }, coverButton)
Corner(progressBar, 30)
Stroke(progressBar, 50, 50, 50, 1.5)
progressFill = new("Frame", { Size = UDim2.new(0, 0, 1, 0), BackgroundColor3 = Color3.fromRGB(178, 34, 34),
    BorderSizePixel = 0, ZIndex = 2 }, progressBar)
Corner(progressFill, 30)
progressKnob = new("ImageButton", { Size = UDim2.new(0, 16, 0, 16), AnchorPoint = Vector2.new(0, 0.5),
    Position = UDim2.new(0, 0, 0.5, 0), BackgroundColor3 = Color3.fromRGB(178, 34, 34), BorderSizePixel = 0, ZIndex = 2 }, progressBar)
Corner(progressKnob, 30)
Stroke(progressKnob, 255, 255, 255, 1)
local microKnob = new("Frame", { Size = UDim2.new(0, 6, 0, 6), Position = UDim2.new(0, 5, 0, 5),
    BackgroundColor3 = WHITE, BorderSizePixel = 0, ZIndex = 2 }, progressKnob)
Corner(microKnob, 10)

local infoFrame = makePanel(screens[2], UDim2.new(0, 235, 0, 61), UDim2.new(0, 6, 0, 135))
authorPhoto = new("ImageLabel", { Size = UDim2.new(0, 50, 0, 49), Position = UDim2.new(0, 6, 0, 6),
    BackgroundColor3 = PANEL, BorderSizePixel = 0, Image = "rbxassetid://130243480255582" }, infoFrame)
Corner(authorPhoto, 50)
Stroke(authorPhoto, 178, 34, 34, 1.5)
new("Frame", { Size = UDim2.new(0, 2, 1, 0), Position = UDim2.new(0, 63, 0, 0),
    BackgroundColor3 = Color3.fromRGB(50, 50, 50), BorderSizePixel = 0 }, infoFrame)
new("Frame", { Size = UDim2.new(0, 2, 1, 0), Position = UDim2.new(0, 170, 0, 0),
    BackgroundColor3 = Color3.fromRGB(50, 50, 50), BorderSizePixel = 0 }, infoFrame)
titleLabel = new("TextLabel", { Size = UDim2.new(1, -140, 1, -8), Position = UDim2.new(0, 70, 0, 4),
    BackgroundTransparency = 1, TextColor3 = WHITE, Font = Enum.Font.SourceSansBold, TextScaled = true, RichText = true,
    Text = '<font color="rgb(255,255,255)">Hey you!</font>\n<font color="rgb(192,192,192)">Play a song for me</font>' }, infoFrame)
Stroke(titleLabel, 0, 0, 0, 1)
discImage = new("ImageLabel", { Size = UDim2.new(0, 50, 0, 49), Position = UDim2.new(0, 179, 0, 6),
    BackgroundColor3 = PANEL, BorderSizePixel = 0, Image = "rbxassetid://76801681748723", ClipsDescendants = true }, infoFrame)
Corner(discImage, 50)
Stroke(discImage, 178, 34, 34, 1.5)

local controls = makePanel(screens[2], UDim2.new(0, 235, 0, 40), UDim2.new(0, 6, 0, 205))
Stroke(controls, 178, 34, 34, 1.5)
local function ctl(image, pos)
    local b = new("ImageButton", { Size = UDim2.new(0, 30, 0, 30), Position = pos,
        BackgroundColor3 = Color3.fromRGB(178, 34, 34), BorderSizePixel = 0, Image = image }, controls)
    Corner(b, 40)
    Stroke(b, 255, 255, 255, 1)
    return b
end
backButton    = ctl("rbxassetid://88757150664292",  UDim2.new(0, 10, 0.5, -15))
rewindButton  = ctl("rbxassetid://122950454234379", UDim2.new(0, 55, 0.5, -15))
playButton    = ctl("rbxassetid://110560238983134", UDim2.new(0.5, -15, 0.5, -15))
forwardButton = ctl("rbxassetid://102857578902137", UDim2.new(1, -85, 0.5, -15))
skipButton    = ctl("rbxassetid://82401540450034",  UDim2.new(1, -40, 0.5, -15))

-- ----- miniplayer (janelinha flutuante) -----
miniFrame = new("ImageButton", { Size = UDim2.new(0.27, 0, 0.37, 0), AnchorPoint = Vector2.new(1, 1),
    Position = UDim2.new(1, -20, 1, -20), BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0,
    BackgroundTransparency = 1, AutoButtonColor = false, Active = true, Visible = false, ZIndex = 3 }, nil)
Draggable(miniFrame, true)
miniCover = new("ImageLabel", { Size = UDim2.new(1, 0, 1, 0), BackgroundColor3 = Color3.new(0, 0, 0),
    BorderSizePixel = 0, Image = "rbxassetid://120329190202259", ZIndex = 3 }, miniFrame)
Corner(miniCover, 10)
Stroke(miniCover, 255, 255, 255, 1, 0.5)

miniControls = {}
local function miniBtn(image, x, y, anchorY, round)
    local b = new("ImageButton", { Size = UDim2.new(0.18, -8, 0.27, 0), AnchorPoint = Vector2.new(0.5, anchorY),
        Position = UDim2.new(x, 0, y, 0), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.5,
        Image = image, Visible = false, ZIndex = 3 }, miniFrame)
    Corner(b, round, 0)
    table.insert(miniControls, b)
    return b
end
miniBack    = miniBtn("rbxassetid://122582556337724", 0.105,  0.94, 1, 2)
miniRewind  = miniBtn("rbxassetid://95993997488260",  0.3025, 0.94, 1, 2)
miniPlay    = miniBtn("rbxassetid://119936293795425", 0.5,    0.94, 1, 1)
miniForward = miniBtn("rbxassetid://95582496868769",  0.6975, 0.94, 1, 1)
miniSkip    = miniBtn("rbxassetid://101914600863480", 0.895,  0.94, 1, 1)
miniFull    = miniBtn("rbxassetid://73952228795506",  0.105,  0.03, 0, 1)
miniClose   = miniBtn("rbxassetid://71780293592221",  0.895,  0.03, 0, 1)

-- ----- Tela 3: ajuste de audio (equalizador) -----
do
    local t = makePanel(screens[3], UDim2.new(0, 235, 0, 43), UDim2.new(0, 6, 0, 6))
    local tl = makeText(t, "Audio adjustment", UDim2.new(1, 0, 1, 0), UDim2.new(0, 0, 0, 0), RED)
    Stroke(tl, 255, 255, 255, 1)
    eqFrame = makePanel(screens[3], UDim2.new(0, 235, 0, 187), UDim2.new(0, 6, 0, 58))
    eqScroll = new("ScrollingFrame", { Size = UDim2.new(1, -1, 1, -4), Position = UDim2.new(0, 0, 0, 2),
        BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 1, ScrollBarImageTransparency = 0.5,
        CanvasSize = UDim2.new(0, 0, 0, 1015), ClipsDescendants = true }, eqFrame)

    local function row(y, icon, placeholder)
        local f = new("Frame", { Size = UDim2.new(0, 219, 0, 35), Position = UDim2.new(0, 8, 0, y),
            BackgroundColor3 = DARK }, eqScroll)
        Corner(f, 5)
        Stroke(f, 50, 50, 50, 2)
        local ic = new("ImageLabel", { Size = UDim2.new(0, 35, 0, 35), BackgroundColor3 = Color3.fromRGB(37, 33, 32),
            Image = "rbxassetid://" .. icon }, f)
        Corner(ic, 5)
        Stroke(ic, 50, 50, 50, 2)
        local box = new("TextBox", { Size = UDim2.new(0, 182, 1, 0), Position = UDim2.new(0, 39, 0, 0),
            BackgroundTransparency = 1, Text = "1", PlaceholderText = placeholder, TextWrapped = true,
            TextColor3 = WHITE, Font = Enum.Font.SourceSansBold, TextScaled = true }, f)
        Stroke(box, 0, 0, 0, 1)
        return box
    end
    local function header(y, text)
        local f = new("Frame", { Size = UDim2.new(0, 219, 0, 25), Position = UDim2.new(0, 8, 0, y),
            BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.6, BorderSizePixel = 1 }, eqScroll)
        Corner(f, 5)
        Stroke(f, 50, 50, 50, 2)
        local l = new("TextLabel", { Size = UDim2.new(1, -70, 1, -4), Position = UDim2.new(0, 35, 0, 2),
            BackgroundTransparency = 1, Text = text, Font = Enum.Font.Garamond, TextColor3 = RED, TextScaled = true }, f)
        Stroke(l, 255, 255, 255, 0.4)
    end
    volumeBox = row(5, "89282663179812", "Volume")
    pitchBox  = row(50, "102339134358611", "Pitch")
    header(105, "Sound frequencies")
    bassBox   = row(150, "91932971942355", "Bass")
    midBox    = row(195, "91932971942355", "Mids")
    trebleBox = row(240, "91932971942355", "Treble")
    header(295, "Sound effects")

    effectButtons = {}
    local names = { "Nenhum", "Reverb", "Echo", "Distortion", "Chorus", "Flanger", "Tremolo", "Compressor", "Radio",
        "Cinema", "Underwater", "Kid", "Robot", "Slowed" }
    local labels = { Nenhum = "None", Robot = "Bug" } -- no original o botao Robot mostra "Bug"
    for i, name in ipairs(names) do
        local sel = (i == 1)
        local b = new("ImageButton", { Name = name, Size = UDim2.new(0, 219, 0, 35),
            Position = UDim2.new(0, 8, 0, 340 + (i - 1) * 45), AutoButtonColor = false,
            BackgroundColor3 = sel and Color3.fromRGB(139, 0, 0) or DARK }, eqScroll)
        Corner(b, 5)
        Stroke(b, sel and 255 or 50, sel and 0 or 50, sel and 0 or 50, 2)
        local ic = new("ImageLabel", { Size = UDim2.new(0, 35, 0, 35), BackgroundColor3 = Color3.fromRGB(37, 33, 32),
            Image = "rbxassetid://" .. (sel and "130043384241999" or "72645952367955") }, b)
        Corner(ic, 5)
        Stroke(ic, sel and 255 or 50, sel and 0 or 50, sel and 0 or 50, 2)
        local tx = makeText(b, labels[name] or name, UDim2.new(0, 182, 1, 0), UDim2.new(0, 39, 0, 0))
        Stroke(tx, 0, 0, 0, 1)
        effectButtons[name] = b
    end
    resetEqButton = new("ImageButton", { Name = "Resetar", Size = UDim2.new(0, 219, 0, 35),
        Position = UDim2.new(0, 8, 0, 975), AutoButtonColor = false, BackgroundColor3 = Color3.fromRGB(50, 50, 50) }, eqScroll)
    Corner(resetEqButton, 5)
    Stroke(resetEqButton, 20, 20, 20, 2)
    local rt = makeText(resetEqButton, "Reset", UDim2.new(1, 0, 1, 0), UDim2.new(0, 0, 0, 0), RED)
    Stroke(rt, 255, 255, 255, 1)
end

-- ----- Tela 4: adicionar (buscar + baixar) -----
do
    local bar = makePanel(screens[4], UDim2.new(0, 235, 0, 43), UDim2.new(0, 6, 0, 6))
    sourceButton = new("TextButton", { Size = UDim2.new(0, 43, 0, 43), BackgroundColor3 = Color3.fromRGB(36, 36, 36),
        AutoButtonColor = false, Text = "", BorderSizePixel = 0 }, bar)
    Corner(sourceButton, 5)
    Stroke(sourceButton, 50, 50, 50, 1.5)
    new("Frame", { Size = UDim2.new(0, 2, 1, 0), Position = UDim2.new(0, 43, 0, 0),
        BackgroundColor3 = Color3.fromRGB(50, 50, 50), BorderSizePixel = 0 }, bar)
    searchBox = new("TextBox", { Size = UDim2.new(0, 139, 0, 37), Position = UDim2.new(0, 48, 0, 3),
        Text = "", PlaceholderText = "Search for a YouTube title or link", TextScaled = true, TextWrapped = true,
        ClearTextOnFocus = false, TextColor3 = WHITE, PlaceholderColor3 = WHITE, BackgroundTransparency = 1 }, bar)
    Stroke(searchBox, 255, 0, 0, 0.3)
    new("Frame", { Size = UDim2.new(0, 2, 1, 0), Position = UDim2.new(0, 190, 0, 0),
        BackgroundColor3 = Color3.fromRGB(50, 50, 50), BorderSizePixel = 0 }, bar)
    filterButton = new("ImageButton", { Size = UDim2.new(0, 33, 0, 33), Position = UDim2.new(0, 197, 0, 5),
        AutoButtonColor = false, BackgroundColor3 = DARK, Image = "rbxassetid://128216827107080" }, bar)
    Corner(filterButton, 5)
    Stroke(filterButton, 50, 50, 50, 2)

    downloadFrame = makePanel(screens[4], UDim2.new(0, 235, 0, 151), UDim2.new(0, 6, 0, 58))
    downloadText = new("TextLabel", { Size = UDim2.new(0, 223, 0, 40), Position = UDim2.new(0, 6, 0, 105),
        BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.5, RichText = true,
        Text = '<font color="rgb(255,255,255)">Start a search</font>\n<font color="rgb(192,192,192)">We\'ll do our best to find your video or music</font>',
        Font = Enum.Font.SourceSansBold, TextScaled = true }, downloadFrame)
    Corner(downloadText, 5)
    new("UIPadding", { PaddingLeft = UDim.new(0, 2), PaddingRight = UDim.new(0, 2), PaddingTop = UDim.new(0, 2),
        PaddingBottom = UDim.new(0, 2) }, downloadText)

    local function stateIcon(image, w, x, y, visible, parent)
        return new("ImageLabel", { Size = UDim2.new(0, w, 0, w), AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.new(0.5, x, 0.5, y), BackgroundTransparency = 1, Image = image, Visible = visible }, parent)
    end
    waitingIcon  = stateIcon("rbxassetid://130321829564804", 80, 2, -20, true, downloadFrame)
    loadingIcon  = stateIcon("rbxassetid://124877910068047", 75, 0, -2, false, downloadFrame)
    noResultIcon = stateIcon("rbxassetid://94766101394526", 80, 3, -20, false, downloadFrame)

    resultsHolder = new("Frame", { Size = UDim2.new(1, 0, 1, -4), Position = UDim2.new(0, 0, 0, 2),
        BackgroundTransparency = 1, BorderSizePixel = 0, ClipsDescendants = true }, downloadFrame)
    errorIcon  = stateIcon("rbxassetid://80694922314021", 80, -3, -20, false, resultsHolder)
    workingIcon = stateIcon("rbxassetid://76931060119037", 80, -3, -20, false, resultsHolder)
    doneIcon   = stateIcon("rbxassetid://135264044346021", 77, -3, -20, false, resultsHolder)

    tutorialButton = new("ImageButton", { Size = UDim2.new(0, 25, 0, 25), Position = UDim2.new(0, 7, 0, 5),
        BackgroundColor3 = DARK, BorderSizePixel = 0, Visible = false }, resultsHolder)
    Corner(tutorialButton, 30)
    Stroke(tutorialButton, 50, 50, 50, 1.5)
    makeText(tutorialButton, "?", UDim2.new(1, 0, 1, 0), UDim2.new(0, 0, 0, 0), Color3.fromRGB(188, 11, 35))
    retryButton = new("ImageButton", { Size = UDim2.new(0, 25, 0, 25), Position = UDim2.new(0, 203, 0, 5),
        BackgroundColor3 = DARK, BorderSizePixel = 0, Visible = false }, resultsHolder)
    Corner(retryButton, 30)
    Stroke(retryButton, 50, 50, 50, 1)
    new("ImageLabel", { Size = UDim2.new(0, 18, 0, 18), Position = UDim2.new(0, 3, 0, 3), BackgroundTransparency = 1,
        Image = "rbxassetid://95528695645064" }, retryButton)

    resultsScroll = new("ScrollingFrame", { Size = UDim2.new(1, -1, 1, 0), BackgroundTransparency = 1, BorderSizePixel = 0,
        ScrollBarThickness = 1, ScrollBarImageTransparency = 0.5, CanvasSize = UDim2.new(0, 0, 0, 0),
        ClipsDescendants = true, Visible = false }, resultsHolder)

    -- tela "escolha o formato" (musica / video / cancelar)
    formatFrame = new("Frame", { Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, BorderSizePixel = 0,
        Visible = false }, resultsHolder)
    local ft = new("TextLabel", { Size = UDim2.new(0, 227, 0, 24), Position = UDim2.new(0, 4, 0, 2),
        BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.5, BorderSizePixel = 0, TextColor3 = WHITE,
        Text = "Select the desired format", TextSize = 12 }, formatFrame)
    Corner(ft, 30)
    new("Frame", { Size = UDim2.new(1, 0, 0, 2), Position = UDim2.new(0, 0, 0, 30), BackgroundColor3 = Color3.fromRGB(50, 50, 50),
        BorderSizePixel = 0 }, formatFrame)
    formatThumb = new("ImageLabel", { Size = UDim2.new(0, 85, 0, 50), Position = UDim2.new(0, 7, 0, 39),
        BackgroundColor3 = DARK, Image = "rbxassetid://0" }, formatFrame)
    Corner(formatThumb, 5)
    Stroke(formatThumb, 50, 50, 50, 1.5)
    local ftBox = new("Frame", { Size = UDim2.new(0, 127, 0, 50), Position = UDim2.new(0, 101, 0, 39),
        BackgroundColor3 = DARK }, formatFrame)
    Corner(ftBox, 5)
    Stroke(ftBox, 50, 50, 50, 1.5)
    formatTitle = new("TextLabel", { Size = UDim2.new(1, -10, 1, -10), Position = UDim2.new(0, 5, 0, 5),
        BackgroundTransparency = 1, RichText = true, Text = "", TextScaled = true }, ftBox)

    local function fmtBtn(x, text, color)
        local b = new("ImageButton", { Size = UDim2.new(0, 60, 0, 30), Position = UDim2.new(0, x, 0, 112),
            BackgroundColor3 = DARK, AutoButtonColor = true }, formatFrame)
        Corner(b, 5)
        Stroke(b, 50, 50, 50, 1.5)
        local tx = makeText(b, text, UDim2.new(1, -8, 1, -8), UDim2.new(0, 4, 0, 4), color)
        return b, tx
    end
    mp3Button, mp3Text = fmtBtn(7, "Music", Color3.fromRGB(0, 191, 255))
    mp4Button, mp4Text = fmtBtn(88, "Video", Color3.fromRGB(144, 238, 144))
    cancelFormatButton = fmtBtn(168, "Cancel", Color3.fromRGB(178, 55, 34))

    -- filtros (painel que abre por cima)
    filterFrame = new("Frame", { Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, BorderSizePixel = 0,
        Visible = false }, resultsHolder)
    local fl = new("TextLabel", { Size = UDim2.new(0, 227, 0, 24), Position = UDim2.new(0, 4, 0, 2),
        BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.5, BorderSizePixel = 0, TextColor3 = WHITE,
        Text = "Search filters", TextSize = 12 }, filterFrame)
    Corner(fl, 30)
    new("Frame", { Size = UDim2.new(1, 0, 0, 2), Position = UDim2.new(0, 0, 0, 30), BackgroundColor3 = Color3.fromRGB(50, 50, 50),
        BorderSizePixel = 0 }, filterFrame)
    filterScroll = new("ScrollingFrame", { Size = UDim2.new(1, -1, 1, -10), Position = UDim2.new(0, 0, 0, 34),
        BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 1, ScrollBarImageTransparency = 0.5,
        CanvasSize = UDim2.new(0, 0, 0, 190), ClipsDescendants = true }, filterFrame)

    -- paginas 1..10 (ou aviso "nao da pra trocar de pagina agora")
    pageFrame = makePanel(screens[4], UDim2.new(0, 235, 0, 27), UDim2.new(0, 6, 0, 218))
    pageFrame.Visible = false
    pageScroll = new("ScrollingFrame", { Size = UDim2.new(1, -6, 1, 0), Position = UDim2.new(0, 3, 0, 0),
        BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 1, ScrollBarImageTransparency = 0.5,
        CanvasSize = UDim2.new(0, 280, 0, 0), ScrollingDirection = Enum.ScrollingDirection.X, ClipsDescendants = true }, pageFrame)
    pageWaitFrame = makePanel(screens[4], UDim2.new(0, 235, 0, 27), UDim2.new(0, 6, 0, 218))
    new("ImageLabel", { Size = UDim2.new(0, 27, 0, 27), BackgroundTransparency = 1, Image = "rbxassetid://130610275359163" }, pageWaitFrame)
    new("TextLabel", { Size = UDim2.new(1, -36, 1, 0), Position = UDim2.new(0, 32, 0, 0), BackgroundTransparency = 1,
        RichText = true, Font = Enum.Font.SourceSansBold, TextScaled = true,
        Text = '<font color="rgb(255,255,255)">Resource unavailable</font>\n<font color="rgb(192,192,192)">You cannot change pages at the moment</font>' }, pageWaitFrame)
end

-- ===== painel da playlist (direita) =====
playlistFrame = makePanel(mainFrame, UDim2.new(0, 160, 1, -61), UDim2.new(0, 420, 0, 54))
new("Frame", { Size = UDim2.new(1, 0, 0, 2), Position = UDim2.new(0, 0, 0, 42), BackgroundColor3 = Color3.fromRGB(50, 50, 50),
    BorderSizePixel = 0 }, playlistFrame)
new("Frame", { Size = UDim2.new(1, 0, 0, 2), Position = UDim2.new(0, 0, 0, 195), BackgroundColor3 = Color3.fromRGB(50, 50, 50),
    BorderSizePixel = 0 }, playlistFrame)
local plTitle = new("Frame", { Size = UDim2.new(0, 150, 0, 32), Position = UDim2.new(0, 5, 0, 5),
    BackgroundColor3 = Color3.fromRGB(185, 34, 34) }, playlistFrame)
Corner(plTitle, 32)
Stroke(plTitle, 255, 255, 255, 1)
local plPhoto = new("ImageLabel", { Size = UDim2.new(0, 32, 0, 32), BackgroundColor3 = Color3.new(0, 0, 0),
    BackgroundTransparency = 0.5, Image = "rbxassetid://96966806844504" }, plTitle)
Corner(plPhoto, 32)
Stroke(plPhoto, 255, 255, 255, 1)
local plName = makeText(plTitle, "Playlist", UDim2.new(0, 102, 1, 0), UDim2.new(0, 37, 0, 0), RED)
Stroke(plName, 255, 255, 255, 1)

local function arrow(image, x)
    local b = new("ImageButton", { Size = UDim2.new(0, 32, 0, 32), Position = UDim2.new(0, x, 0, 202),
        BackgroundColor3 = Color3.fromRGB(237, 76, 66), Image = image }, playlistFrame)
    Corner(b, 5)
    Stroke(b, 255, 255, 255, 1)
    return b
end
playlistLeft  = arrow("rbxassetid://121046797518772", 6)
playlistRight = arrow("rbxassetid://132437763424488", 122)
playlistTabFrame = new("Frame", { Size = UDim2.new(0, 70, 0, 32), Position = UDim2.new(0, 45, 0, 202),
    BackgroundColor3 = DARK, BackgroundTransparency = 0.5 }, playlistFrame)
Corner(playlistTabFrame, 5)
Stroke(playlistTabFrame, 255, 255, 255, 1)
playlistTabLabel = makeText(playlistTabFrame, "All", UDim2.new(1, -6, 1, -6), UDim2.new(0, 3, 0, 3), RED)
Stroke(playlistTabLabel, 255, 255, 255, 1)
playlistSearchBox = new("TextBox", { Size = UDim2.new(1, -6, 1, -6), Position = UDim2.new(0, 3, 0, 3),
    BackgroundTransparency = 1, Text = "", PlaceholderText = "Search", TextColor3 = WHITE,
    Font = Enum.Font.SourceSansBold, TextScaled = true, TextWrapped = true, Visible = false }, playlistTabFrame)

-- imagens de estado (vazio / sem resultado / local vazio / aguardando busca)
local function plIcon(image)
    return new("ImageLabel", { Size = UDim2.new(0, 70, 0, 70), Position = UDim2.new(0, 45, 0, 63),
        BackgroundTransparency = 1, Image = image, Visible = false }, playlistFrame)
end
plEmptyIcon     = plIcon("rbxassetid://123712679435265")
plLocalEmptyIcon = plIcon("rbxassetid://103453753684654")
plWaitIcon      = plIcon("rbxassetid://128559285276409")
plNoResultIcon  = plIcon("rbxassetid://109542040841239")
plMessage = new("TextLabel", { Size = UDim2.new(0, 150, 0, 42), Position = UDim2.new(0, 5, 0, 149),
    BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.5, RichText = true,
    Font = Enum.Font.SourceSansBold, TextScaled = true, Visible = false, Text = "" }, playlistFrame)
Corner(plMessage, 5)

local plBase = new("Frame", { Size = UDim2.new(0, 158, 0, 149), Position = UDim2.new(0, 1, 0, 45),
    BackgroundTransparency = 1, BorderSizePixel = 0, ClipsDescendants = true }, playlistFrame)
playlistScroll = new("ScrollingFrame", { Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, BorderSizePixel = 0,
    ScrollBarThickness = 1, ScrollBarImageTransparency = 0.5, CanvasSize = UDim2.new(0, 243, 0, 0),
    AutomaticCanvasSize = Enum.AutomaticSize.Y, ElasticBehavior = Enum.ElasticBehavior.Never,
    ScrollingDirection = Enum.ScrollingDirection.XY }, plBase)
new("UIListLayout", { Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder }, playlistScroll)
new("UIPadding", { PaddingLeft = UDim.new(0, 5), PaddingTop = UDim.new(0, 5), PaddingBottom = UDim.new(0, 5) }, playlistScroll)

end


do -- ymp2_04_player.lua
-- YouTube Music Player - PARTE 4: player (tocar, pausar, barra, pular, repetir/aleatorio, miniplayer)
-- Roda DEPOIS da UI (parte 3) e ANTES do equalizador (parte 5)
-- No original, itens de "Video" tocam o mp3 correspondente (o video em si fica so guardado)

-- ===== objetos de audio =====
mainSound = Instance.new("Sound")
mainSound.Parent = SoundService
mainSound.Looped = false
equalizerEffect = Instance.new("EqualizerSoundEffect")
equalizerEffect.Parent = mainSound
-- so existem pra o equalizador mexer no volume de qualquer jeito
videoFrame = Instance.new("VideoFrame")
miniVideoFrame = Instance.new("VideoFrame")

active = mainSound
playingKey = nil
mediaLocked = false         -- trava curta enquanto a capa carrega (BloquearMidia no original)
discSpeed, discSpeedBackup = 1, 1
local discSpinning, discFrozen = false, false
local requestToken = 0

local PLAY_ICON, PAUSE_ICON = "rbxassetid://110560238983134", "rbxassetid://80704722265943"
local MINI_PLAY_ICON, MINI_PAUSE_ICON = "rbxassetid://119936293795425", "rbxassetid://110232191351528"

-- disco girando
task.spawn(function()
    while true do
        if discSpinning and not discFrozen and discSpeed > 0 then
            discImage.Rotation = discImage.Rotation + discSpeed
        end
        task.wait(0.02)
    end
end)

local function fmtTime(sec)
    sec = math.floor(sec or 0)
    return string.format("%02d:%02d", math.floor(sec / 60), sec % 60)
end

-- ===== capa (principal e mini) =====
local MINI_HOLDER = "rbxassetid://109021809317392" -- aparece na capa grande quando o miniplayer esta ligado
local IDLE_COVER  = "rbxassetid://120329190202259"
coverState = { image = IDLE_COVER, crop = false } -- o que a capa deveria mostrar agora
miniEnabled = false

local function setImage(label, image, crop)
    label.Image = image
    if crop then
        label.ImageRectOffset, label.ImageRectSize = Vector2.new(0, 45), Vector2.new(480, 270)
    else
        label.ImageRectOffset, label.ImageRectSize = Vector2.new(0, 0), Vector2.new(0, 0)
    end
end

function renderCovers()
    if miniEnabled then
        setImage(coverImage, MINI_HOLDER, false)
        setImage(miniCover, coverState.image, coverState.crop)
    else
        setImage(coverImage, coverState.image, coverState.crop)
        setImage(miniCover, IDLE_COVER, false)
    end
end

function setCover(image, crop)
    coverState.image, coverState.crop = image, crop and true or false
    renderCovers()
end

-- ===== barra de progresso =====
local seeking = false
local function setProgress(p)
    p = math.clamp(p, 0, 1)
    progressFill.Size = UDim2.new(p, 0, 1, 0)
    progressKnob.AnchorPoint = Vector2.new(p, 0.5)
    progressKnob.Position = UDim2.new(p, 0, 0.5, 0)
end
local function resetProgress()
    setProgress(0)
    timeCurrent.Text = "00:00"
end
local function progressFromX(x)
    local size = progressBar.AbsoluteSize.X
    if size <= 0 then return 0 end
    return math.clamp((x - progressBar.AbsolutePosition.X) / size, 0, 1)
end
local function canSeek() return playingKey ~= nil and active and active.TimeLength > 0 end

local function pointerDown(input)
    return input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch
end
progressBar.InputBegan:Connect(function(input)
    if pointerDown(input) and canSeek() then
        seeking = true
        local p = progressFromX(input.Position.X)
        setProgress(p)
        timeCurrent.Text = fmtTime(p * active.TimeLength)
    end
end)
progressKnob.InputBegan:Connect(function(input)
    if pointerDown(input) and canSeek() then seeking = true end
end)
UserInputService.InputChanged:Connect(function(input)
    if seeking and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
        if canSeek() then
            local p = math.clamp(progressFromX(input.Position.X), 0, 0.999)
            setProgress(p)
            timeCurrent.Text = fmtTime(p * active.TimeLength)
        end
    end
end)
UserInputService.InputEnded:Connect(function(input)
    if seeking and pointerDown(input) then
        if canSeek() then
            active.TimePosition = math.clamp(progressFromX(input.Position.X), 0, 0.999) * active.TimeLength
        end
        seeking = false
    end
end)
task.spawn(function()
    while true do
        task.wait(0.1)
        if active and active.TimeLength > 0 and not seeking then
            setProgress(active.TimePosition / active.TimeLength)
            timeCurrent.Text = fmtTime(active.TimePosition)
        end
    end
end)

-- ===== pausar / pular / +-10s =====
local function setPlayIcons(playing)
    playButton.Image = playing and PAUSE_ICON or PLAY_ICON
    miniPlay.Image = playing and MINI_PAUSE_ICON or MINI_PLAY_ICON
end

function togglePause()
    if not playingKey or not active then return end
    if active.Playing then
        active:Pause()
        setPlayIcons(false)
        discFrozen = true
    else
        active:Resume()
        setPlayIcons(true)
        discFrozen = false
    end
end

local function jump(seconds)
    if not playingKey or not active or active.TimeLength <= 0 then return end
    active.TimePosition = math.clamp(active.TimePosition + seconds, 0, active.TimeLength)
end

-- ===== proxima / anterior / modos de reproducao =====
playMode = "Auto" -- Auto | Repeat | Random
local randomPlayed = {}

local function indexOfPlaying(list)
    for i, e in ipairs(list) do
        if (e.kind .. ":" .. e.id) == playingKey then return i end
    end
end

function skipTrack(step)
    local list = getCurrentList()
    if #list == 0 then notify("Error", "No valid tracks found in your playlist's current category!", 5) return end
    if #list == 1 then
        if (list[1].kind .. ":" .. list[1].id) ~= playingKey then playEntry(list[1]) end
        return
    end
    local idx = indexOfPlaying(list)
    if not idx then playEntry(list[1]) return end
    local n = idx + step
    if n > #list then n = 1 end
    if n < 1 then n = #list end
    playEntry(list[n])
end

local function pickRandom(list)
    local pool = {}
    for _, e in ipairs(list) do
        local key = e.kind .. ":" .. e.id
        if key ~= playingKey and not randomPlayed[key] then pool[#pool + 1] = e end
    end
    if #pool == 0 then
        randomPlayed = {}
        for _, e in ipairs(list) do
            if (e.kind .. ":" .. e.id) ~= playingKey then pool[#pool + 1] = e end
        end
    end
    if #pool == 0 then return nil end
    local e = pool[math.random(1, #pool)]
    randomPlayed[e.kind .. ":" .. e.id] = true
    return e
end

mainSound.Ended:Connect(function()
    if playMode == "Repeat" then return end
    task.wait()
    mainSound.Looped = false
    local list = getCurrentList()
    if #list <= 1 then
        notify("Playback mode", "No valid tracks found in your playlist's current category, Repeating...", 5)
        mainSound.TimePosition = 0
        mainSound:Play()
        return
    end
    if playMode == "Random" then
        local e = pickRandom(list)
        if e then playEntry(e) end
    else
        skipTrack(1)
    end
end)

repeatButton.MouseButton1Click:Connect(function()
    if playMode == "Auto" then
        playMode = "Repeat"
        mainSound.Looped = true
        repeatButton.Image = "rbxassetid://133261841375114"
        notify("Playback mode", "Repeat: The current track you are listening to will be repeated on a loop", 8)
    elseif playMode == "Repeat" then
        playMode = "Random"
        mainSound.Looped = false
        repeatButton.Image = "rbxassetid://70388482182322"
        notify("Playback mode", "Random: The system will randomly select a track from the current category of your playlist", 8)
    else
        playMode = "Auto"
        mainSound.Looped = false
        repeatButton.Image = "rbxassetid://72571947341676"
        notify("Playback mode", "Auto-skip: The next track from the current category in your playlist will be selected automatically", 8)
    end
end)

-- ===== botoes (com a animacao de "apertar" do original) =====
local pressBusy = {}
local function animate(btn)
    if pressBusy[btn] then return end
    pressBusy[btn] = true
    local size, pos = btn.Size, btn.Position
    pcall(playUiSound, "136328893130485")
    local a = TweenService:Create(btn, TweenInfo.new(0.08, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
        { Size = size - UDim2.new(0, 6, 0, 6), Position = pos + UDim2.new(0, 3, 0, 3) })
    local b = TweenService:Create(btn, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
        { Size = size, Position = pos })
    a:Play() a.Completed:Wait()
    b:Play()
    for _, rot in ipairs({ 6, -6, 0 }) do
        local t = TweenService:Create(btn, TweenInfo.new(0.05), { Rotation = rot })
        t:Play() t.Completed:Wait()
    end
    pressBusy[btn] = nil
end
local function bind(btn, fn)
    btn.MouseButton1Click:Connect(function() fn() animate(btn) end)
end
bind(backButton, function() skipTrack(-1) end)
bind(rewindButton, function() jump(-10) end)
bind(playButton, togglePause)
bind(forwardButton, function() jump(10) end)
bind(skipButton, function() skipTrack(1) end)
bind(miniBack, function() skipTrack(-1) end)
bind(miniRewind, function() jump(-10) end)
bind(miniPlay, togglePause)
bind(miniForward, function() jump(10) end)
bind(miniSkip, function() skipTrack(1) end)

-- ===== clicar na capa esconde/mostra os controles da capa =====
local overlayShown, overlayBusy = true, false
local function tw(obj, pos)
    return TweenService:Create(obj, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = pos })
end
coverButton.MouseButton1Click:Connect(function()
    if overlayBusy then return end
    overlayBusy = true
    pcall(playUiSound, "123430321654900")
    task.wait(0.1)
    overlayShown = not overlayShown
    local set
    if overlayShown then
        set = { tw(timeCurrentFrame, UDim2.new(0, 6, 0, 6)), tw(timeTotalFrame, UDim2.new(0, 174, 0, 6)),
            tw(repeatButton, UDim2.new(0.5, -35, 0.5, -54)), tw(miniButton, UDim2.new(0.5, 5, 0.5, -54)),
            tw(progressBar, UDim2.new(0, 6, 0, 103)) }
    else
        set = { tw(timeCurrentFrame, UDim2.new(0, -60, 0, 6)), tw(timeTotalFrame, UDim2.new(0, 235, 0, 6)),
            tw(repeatButton, UDim2.new(0.5, -35, 0.5, -120)), tw(miniButton, UDim2.new(0.5, 5, 0.5, -120)),
            tw(progressBar, UDim2.new(0, 6, 0, 125)) }
    end
    for _, t in ipairs(set) do t:Play() end
    set[1].Completed:Wait()
    overlayBusy = false
end)

-- ===== miniplayer =====
local miniFullOn, miniUiOn, miniUiBusy, miniFullBusy = false, false, false, false
local miniBaseSize = UDim2.new(0.27, 0, 0.37, 0)

function resizeMiniPlayer()
    local vp = camera.ViewportSize
    if vp.Y > vp.X then miniBaseSize = UDim2.new(0.45, 0, 0.1, 0) else miniBaseSize = UDim2.new(0.27, 0, 0.37, 0) end
    miniFrame.Size = miniFullOn and UDim2.new(miniBaseSize.X.Scale * 1.4, 0, miniBaseSize.Y.Scale * 1.4, 0) or miniBaseSize
    miniFrame.Position = UDim2.new(1, -20, 1, -20)
end

function setMiniPlayer(on)
    miniEnabled = on
    miniFrame.Visible = on
    miniFrame.Parent = on and screenGui or nil
    miniButton.Image = on and "rbxassetid://84519235983477" or "rbxassetid://102723588572082"
    renderCovers()
end

miniButton.MouseButton1Click:Connect(function()
    if mediaLocked then notify("Please wait", "Wait for the system to finish loading the images", 5) return end
    pcall(playUiSound, "85730811347567")
    setMiniPlayer(not miniEnabled)
end)
miniClose.MouseButton1Click:Connect(function()
    pcall(playUiSound, "85730811347567")
    setMiniPlayer(false)
end)

-- clicar no miniplayer mostra/esconde os botoes dele
local function setMiniControls(show)
    miniUiBusy = true
    local left = #miniControls
    for _, c in ipairs(miniControls) do
        if show then c.Visible = true end
        local t = TweenService:Create(c, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
            { ImageTransparency = show and 0 or 1, BackgroundTransparency = show and 0.5 or 1 })
        t:Play()
        t.Completed:Once(function()
            left -= 1
            if not show then c.Visible = false end
            if left <= 0 then miniUiBusy = false end
        end)
    end
end
miniFrame.MouseButton1Click:Connect(function()
    if miniUiBusy or miniFrame:GetAttribute("Blocked") then return end
    if miniFrame:GetAttribute("Moved") then miniFrame:SetAttribute("Moved", false) return end
    miniUiOn = not miniUiOn
    setMiniControls(miniUiOn)
end)

-- tela cheia do miniplayer (aumenta 40%)
miniFull.MouseButton1Click:Connect(function()
    if miniFullBusy then return end
    miniFullBusy = true
    miniFullOn = not miniFullOn
    pcall(playUiSound, "125296945528316")
    miniFull.Image = miniFullOn and "rbxassetid://104681366724942" or "rbxassetid://73952228795506"
    local h = miniFullOn and 0.29 or 0.27
    for _, c in ipairs(miniControls) do c.Size = UDim2.new(0.18, -8, h, 0) end
    local target = miniFullOn and UDim2.new(miniBaseSize.X.Scale * 1.4, 0, miniBaseSize.Y.Scale * 1.4, 0) or miniBaseSize
    local t = TweenService:Create(miniFrame, TweenInfo.new(0.6, Enum.EasingStyle.Elastic, Enum.EasingDirection.Out), { Size = target })
    t:Play()
    t.Completed:Connect(function() miniFullBusy = false end)
end)

-- ===== tocar uma entrada da biblioteca =====
local function stopAll()
    pcall(function() mainSound:Stop() mainSound.SoundId = "" mainSound.TimePosition = 0 end)
end

local function idleUi()
    setPlayIcons(false)
    discSpinning, discFrozen = false, false
    discImage.Rotation = 0
    setCover(IDLE_COVER, false)
    authorPhoto.Image = "rbxassetid://130243480255582"
    titleLabel.Text = '<font color="rgb(255,255,255)">Hey you!</font>\n<font color="rgb(192,192,192)">Play a song for me</font>'
    timeTotal.Text = "00:00"
    resetProgress()
end

local function titleRich(name, author)
    return '<font color="rgb(255,255,255)">' .. tostring(name) .. '</font>\n<font color="rgb(192,192,192)">By ' .. tostring(author) .. "</font>"
end

-- baixa uma imagem para o cache e devolve o asset (ou nil)
function cachedImage(url, name)
    if not url or url == "" then return nil end
    local path = ROOT .. "/Internal/Cache/" .. name .. ".png"
    if not isfile(path) then
        local ok, data = pcall(game.HttpGet, game, url)
        if not ok or type(data) ~= "string" or #data < 50 then return nil end
        pcall(writefile, path, data)
        task.wait(0.08)
    end
    if not isfile(path) then return nil end
    local ok, asset = pcall(getcustomasset, path)
    return ok and asset or nil
end

local function waitLength(token)
    task.spawn(function()
        local t = 0
        while mainSound.TimeLength == 0 and t < 5 do t += task.wait(0.1) end
        if token ~= requestToken then return end
        timeTotal.Text = fmtTime(mainSound.TimeLength)
    end)
end

local function startSound(token, assetUrl)
    mainSound.SoundId = assetUrl
    mainSound:Play()
    active = mainSound
    discSpeed = discSpeedBackup
    waitLength(token)
end

function playEntry(entry)
    if not entry then return end
    if mediaLocked then notify("Please wait", "Wait for the system to finish loading the images", 5) return end

    stopAll()
    mediaLocked = true
    requestToken += 1
    local token = requestToken
    task.wait(0.05)
    local key = entry.kind .. ":" .. entry.id

    -- clicar na faixa que ja esta tocando para tudo
    if playingKey == key then
        playingKey = nil
        highlightEntry(nil)
        idleUi()
        mediaLocked = false
        return
    end

    playingKey = key
    highlightEntry(key)
    setPlayIcons(true)
    discSpinning, discFrozen = true, false
    timeTotal.Text = "00:00"
    resetProgress()

    -- Roblox ID: toca direto pelo asset
    if entry.kind == "Roblox" then
        setCover("rbxassetid://100415102639682", false)
        titleLabel.Text = titleRich(entry.name, entry.creatorName or "?")
        authorPhoto.Image = "https://www.roblox.com/headshot-thumbnail/image?userId=" .. tostring(entry.creatorId or 0)
            .. "&width=420&height=420&format=png"
        pcall(startSound, token, "rbxassetid://" .. entry.id)
        mediaLocked = false
        return
    end

    -- Local: mp3 da pasta Local Audios
    if entry.kind == "Local" then
        setCover("rbxassetid://84131152943912", false)
        titleLabel.Text = '<font color="rgb(255,255,255)">' .. entry.id .. '</font>\n<font color="rgb(192,192,192)">In Local Audios</font>'
        authorPhoto.Image = "rbxassetid://99316239950686"
        pcall(function() startSound(token, getcustomasset(ROOT .. "/Local Audios/" .. entry.id .. ".mp3")) end)
        mediaLocked = false
        return
    end

    -- Musica / Video: capa de carregamento, depois miniatura e foto do autor
    setCover("rbxassetid://108154884074176", false)
    authorPhoto.Image = "rbxassetid://108154884074176"
    titleLabel.Text = titleRich(entry.name, entry.author or "?")

    task.spawn(function()
        task.wait(0.05)
        if requestToken ~= token then return end
        local photo = entry.authorUrl and cachedImage(entry.authorUrl, "author_" .. entry.id)
        if requestToken ~= token then return end
        authorPhoto.Image = photo or "rbxassetid://106804518898726"
        if entry.thumb then
            local thumb = cachedImage(entry.thumb, "thumb_" .. entry.id)
            if requestToken ~= token then return end
            if thumb then
                local isYoutube = (not entry.source) or entry.source == "" or entry.source == "youtube"
                setCover(thumb, isYoutube)
            else
                setCover("rbxassetid://110787075859454", false)
            end
        end
        mediaLocked = false
    end)

    local mp3 = ROOT .. "/Musics/" .. entry.id .. ".mp3"
    local function playFile()
        local ok, asset = pcall(getcustomasset, mp3)
        if ok and asset then startSound(token, asset) end
    end

    if isfile(mp3) then
        pcall(playFile)
        return
    end

    -- o mp3 sumiu: baixa de novo
    notify("Please wait", "We are downloading your file to add it to your playlist", 5)
    timeTotal.Text = "..."
    task.spawn(function()
        local url = (entry.url and entry.url ~= "" and entry.url) or ("https://youtu.be/" .. tostring(entry.id))
        local raw
        if entry.directUrl and entry.directUrl ~= "" then raw = "Download1: " .. entry.directUrl
        else raw = DownloadMusic(url) end
        local data = (raw ~= "error" and raw ~= "rate") and fetchValidFile(raw, "audio") or nil
        if data then
            writefile(mp3, data)
            if requestToken == token then pcall(playFile) end
        else
            notify("Something went wrong", "Could not download this track again, try again later", 8)
        end
    end)
end

end


do -- ymp2_05_equalizador.lua
-- YouTube Music Player - PARTE 5: equalizador e efeitos
-- Espera existir (vindos da parte 1 / UI base):
--   mainSound (Sound principal), equalizerEffect (EqualizerSoundEffect dentro dele),
--   videoFrame, miniVideoFrame, volumeBox, pitchBox, bassBox, midBox, trebleBox,
--   discSpeed, discSpeedBackup, Stroke(), effectButtons (tabela nome -> botao)

function SetVolume(v)
    mainSound.Volume = v
    videoFrame.Volume = v
    miniVideoFrame.Volume = v
    volumeBox.Text = tostring(v)
end

function SetPitch(speed)
    mainSound.PlaybackSpeed = speed
    discSpeed = speed
    discSpeedBackup = speed
    pitchBox.Text = tostring(speed)
end

function SetEqualizer(low, mid, high)
    equalizerEffect.LowGain = low
    equalizerEffect.MidGain = mid
    equalizerEffect.HighGain = high
    bassBox.Text = tostring(low)
    midBox.Text = tostring(mid)
    trebleBox.Text = tostring(high)
end

-- Le um numero de um TextBox (aceita lixo em volta), limita entre -1000 e 1000
local function ParseEqValue(text, default)
    local trimmed = text:gsub("^%s+", ""):gsub("%s+$", "")
    local numStr = string.match(trimmed, "-?%d+%.?%d*")
    if not numStr then return default end
    local n = tonumber(numStr)
    if not n then return default end
    return math.clamp(n, -1000, 1000)
end

local function addEffect(className, props)
    local fx = Instance.new(className, mainSound)
    for k, v in pairs(props) do fx[k] = v end
    return fx
end

-- Cada efeito: funcao que monta os SoundEffects, ajusta pitch e equalizador
local EFFECTS = {
    Nenhum = function() end,

    Reverb = function()
        addEffect("ReverbSoundEffect", { DecayTime = 2.6, Density = 0.75, Diffusion = 0.9, WetLevel = -9, DryLevel = 0 })
        SetEqualizer(-1, 0, -3)
    end,

    Echo = function()
        addEffect("EchoSoundEffect", { Delay = 0.7, Feedback = 0.5, WetLevel = -6, DryLevel = 0 })
    end,

    Distortion = function()
        addEffect("DistortionSoundEffect", { Level = 0.4 })
        SetEqualizer(-4, 2, -2)
    end,

    Chorus = function()
        addEffect("ChorusSoundEffect", { Depth = 0.25, Rate = 1.2, Mix = 0.6 })
    end,

    Flanger = function()
        addEffect("FlangeSoundEffect", { Depth = 0.4, Rate = 2, Mix = 0.5 })
    end,

    Tremolo = function()
        addEffect("TremoloSoundEffect", { Depth = 0.5, Frequency = 8 })
    end,

    Compressor = function()
        addEffect("CompressorSoundEffect", { Threshold = -25, Ratio = 15, Attack = 0.02, Release = 0.1 })
    end,

    Radio = function()
        addEffect("DistortionSoundEffect", { Level = 0.25 })
        addEffect("CompressorSoundEffect", { Threshold = -10, Ratio = 12, Attack = 0.02, Release = 0.08 })
        addEffect("EqualizerSoundEffect", { LowGain = -10, MidGain = 10, HighGain = -12 })
        SetPitch(0.97)
    end,

    Cinema = function()
        addEffect("ReverbSoundEffect", { DecayTime = 5, Density = 0.7, WetLevel = -15, DryLevel = 0 })
        SetEqualizer(6, -2, 2)
    end,

    Underwater = function()
        addEffect("ReverbSoundEffect", { DecayTime = 1.5, Density = 1, WetLevel = -6, DryLevel = -4 })
        SetEqualizer(4, -12, -25)
    end,

    Kid = function()
        SetPitch(1.45)
        SetEqualizer(-5, 2, 4)
    end,

    Robot = function()
        addEffect("FlangeSoundEffect", { Depth = 0.5, Rate = 3 })
        addEffect("TremoloSoundEffect", { Depth = 1, Frequency = 4 })
        SetEqualizer(-5, 5, 2)
    end,

    Slowed = function()
        SetPitch(0.72)
        addEffect("DistortionSoundEffect", { Level = 0.35 })
        addEffect("ReverbSoundEffect", { DecayTime = 4, WetLevel = -10 })
        SetEqualizer(8, -2, -12)
    end,
}

function SetEffect(name)
    -- remove efeitos antigos (mantem o EqualizerSoundEffect base)
    for _, child in pairs(mainSound:GetChildren()) do
        if child:IsA("SoundEffect") and child ~= equalizerEffect then child:Destroy() end
    end
    SetPitch(1)
    SetEqualizer(1, 1, 1)
    local apply = EFFECTS[name]
    if apply then apply() end
end

-- Destaca o botao do efeito escolhido e aplica
function SelectEffectButton(button)
    for _, child in ipairs(button.Parent:GetChildren()) do
        if child:IsA("ImageButton") and child.Name ~= "Resetar" then
            child.BackgroundColor3 = Color3.fromRGB(20, 20, 20)
            Stroke(child, 50, 50, 50, 2)
            local icon = child:FindFirstChildOfClass("ImageLabel")
            if icon then Stroke(icon, 50, 50, 50, 2) end
        end
    end
    button.BackgroundColor3 = Color3.fromRGB(139, 0, 0)
    Stroke(button, 255, 0, 0, 2)
    local icon = button:FindFirstChildOfClass("ImageLabel")
    if icon then Stroke(icon, 255, 0, 0, 2) end
    SetEffect(button.Name)
end

-- Ligacoes dos campos de texto
volumeBox.FocusLost:Connect(function() SetVolume(ParseEqValue(volumeBox.Text, 1)) end)
pitchBox.FocusLost:Connect(function() SetPitch(ParseEqValue(pitchBox.Text, 1)) end)

local function onEqBoxChanged()
    SetEqualizer(
        ParseEqValue(bassBox.Text, 1),
        ParseEqValue(midBox.Text, 1),
        ParseEqValue(trebleBox.Text, 1))
end
bassBox.FocusLost:Connect(onEqBoxChanged)
midBox.FocusLost:Connect(onEqBoxChanged)
trebleBox.FocusLost:Connect(onEqBoxChanged)

for _, button in pairs(effectButtons) do
    button.MouseButton1Click:Connect(function() SelectEffectButton(button) end)
end

end


do -- ymp2_06_playlist_busca.lua
-- YouTube Music Player - PARTE 6: playlist, favoritos, busca e download
-- Download agora VALIDA o arquivo (assinatura mp3/ogg) antes de salvar: nada de "arquivo corrompido"

local DATA_FILE   = ROOT .. "/Internal/Data.json"
local TRACKS_FILE = ROOT .. "/Internal/Tracks.json"

-- ===== favoritos (Data.json) =====
favorites = {}
do
    local ok, data = pcall(function() return HttpService:JSONDecode(readfile(DATA_FILE)) end)
    if ok and type(data) == "table" and data[1] and type(data[1].Favorites) == "table" then favorites = data[1].Favorites end
end
local function saveFavorites()
    pcall(function()
        local ok, data = pcall(function() return HttpService:JSONDecode(readfile(DATA_FILE)) end)
        if not ok or type(data) ~= "table" or not data[1] then data = { { Key = "", Favorites = {} } } end
        data[1].Favorites = favorites
        writefile(DATA_FILE, HttpService:JSONEncode(data))
    end)
end
local function isFavorite(id) return table.find(favorites, id) ~= nil end
local function setFavorite(id, on)
    local idx = table.find(favorites, id)
    if on and not idx then table.insert(favorites, id) end
    if not on and idx then table.remove(favorites, idx) end
    saveFavorites()
end

-- ===== metadados (nome, autor, miniatura...) =====
trackMeta = {}
do
    local ok, data = pcall(function() return HttpService:JSONDecode(readfile(TRACKS_FILE)) end)
    if ok and type(data) == "table" then trackMeta = data end
end
local function saveMeta() pcall(function() writefile(TRACKS_FILE, HttpService:JSONEncode(trackMeta)) end) end

local function isYtId(id) return type(id) == "string" and #id == 11 and not id:find("[^%w_-]") end

-- busca nomes e fotos de varios ids do YouTube de uma vez (API /infos), com plano B por id
local function fetchInfos(ids)
    local function store(id, info)
        local name = info.Name or info.name
        if not name or name == "" or info.Fallback then return false end
        local old = trackMeta[id] or {}
        trackMeta[id] = {
            name = tostring(name), author = tostring(info.Author or info.author or old.author or "YouTube"),
            thumbnail = tostring(info.Thumbnail or info.thumbnail or ("https://i.ytimg.com/vi/" .. id .. "/hqdefault.jpg")),
            authorUrl = tostring(info.AuthorUrl or info.authorUrl or ""), source = "youtube",
            url = "https://youtu.be/" .. id, infoCached = true,
            duration = info.Duration or info.duration,
        }
        return true
    end
    local batchOk = true
    for start = 1, #ids, 10 do
        local chunk = {}
        for i = start, math.min(start + 9, #ids) do table.insert(chunk, ids[i]) end
        local ok, data = pcall(function()
            return HttpService:JSONDecode(apiGet(API_BASE .. "/infos?ids=" .. table.concat(chunk, ",")))
        end)
        if ok and type(data) == "table" and type(data.infos) == "table" then
            for _, id in ipairs(chunk) do if data.infos[id] then store(id, data.infos[id]) end end
        else
            batchOk = false
        end
    end
    if not batchOk then -- plano B: um por um
        for _, id in ipairs(ids) do
            if not (trackMeta[id] and trackMeta[id].infoCached) then
                for attempt = 1, 2 do
                    local ok, data = pcall(function()
                        return HttpService:JSONDecode(apiGet(API_BASE .. "/info?url=https://youtu.be/" .. id))
                    end)
                    if ok and type(data) == "table" and store(id, data) then break end
                    if attempt < 2 then task.wait(1) end
                end
            end
        end
    end
    saveMeta()
end

-- ===== biblioteca e linhas da playlist =====
library = {}
local rows = {}
local currentTab = "Todos"
local searchText = ""

local TAB_ORDER = { "Todos", "Musicas", "Videos", "Roblox", "Favoritos", "Local", "Pesquisar" }
local TAB_LABEL = { Todos = "All", Musicas = "Musics", Videos = "Videos", Roblox = "Roblox IDS", Favoritos = "Favorites",
    Local = "Local Audios" }
local TAB_KIND = { Musicas = "Musica", Videos = "Video", Roblox = "Roblox", Local = "Local" }
local KIND_ICON = { Musica = "136933987460149", Video = "105308603886068", Roblox = "118724747640040", Local = "93635917640466" }

local function rich(title, text)
    return '<font color="rgb(255,255,255)">' .. title .. '</font>\n<font color="rgb(192,192,192)">' .. text .. "</font>"
end

local function entryInTab(e)
    if currentTab == "Pesquisar" then
        return searchText ~= "" and string.find(e.name:lower(), searchText:lower(), 1, true) ~= nil
    end
    if currentTab == "Todos" then return true end
    if currentTab == "Favoritos" then return isFavorite(e.id) end
    return e.kind == TAB_KIND[currentTab]
end

-- ordem do original: Welcome fixo no topo, depois por nome
local function sortEntries(a, b)
    if a.build and not b.build then return true end
    if b.build and not a.build then return false end
    return a.name:lower() < b.name:lower()
end

-- lista da aba atual (sem os Roblox privados), usada por Proxima/Anterior/Aleatorio
function getCurrentList()
    local list = {}
    for _, e in ipairs(library) do
        if entryInTab(e) and not e.private then table.insert(list, e) end
    end
    table.sort(list, sortEntries)
    return list
end

local function refreshPlaylist()
    local shown = {}
    for _, e in ipairs(library) do if entryInTab(e) then table.insert(shown, e) end end
    table.sort(shown, sortEntries)
    local order = {}
    for i, e in ipairs(shown) do order[e.kind .. ":" .. e.id] = i end
    for key, row in pairs(rows) do
        row.Visible = order[key] ~= nil
        if order[key] then row.LayoutOrder = order[key] end
    end
    local any = #shown > 0
    plEmptyIcon.Visible, plLocalEmptyIcon.Visible, plWaitIcon.Visible, plNoResultIcon.Visible = false, false, false, false
    playlistScroll.Visible = any
    plMessage.Visible = not any
    if not any then
        if currentTab == "Local" then
            plLocalEmptyIcon.Visible = true
            plMessage.Text = rich("Local Audios", "There's nothing here yet, Add new audio files to the 'Local Audio' folder of the script")
        elseif currentTab == "Pesquisar" then
            if searchText == "" then
                plWaitIcon.Visible = true
                plMessage.Text = rich("Start a search", "We'll search through your entire playlist")
            else
                plNoResultIcon.Visible = true
                plMessage.Text = rich("No results", "We didn't find any results for that search in your playlist")
            end
        else
            plEmptyIcon.Visible = true
            plMessage.Text = rich("Empty", "There is nothing in this category at the moment")
        end
    end
    if currentTab == "Pesquisar" then
        playlistTabLabel.Visible, playlistSearchBox.Visible = false, true
    else
        playlistTabLabel.Visible, playlistSearchBox.Visible = true, false
        playlistTabLabel.Text = TAB_LABEL[currentTab] or "All"
    end
    playlistScroll.CanvasPosition = Vector2.new(0, 0)
end

function highlightEntry(key)
    for k, row in pairs(rows) do
        local on = (k == key)
        row.BackgroundColor3 = on and Color3.fromRGB(139, 0, 0) or DARK
        Stroke(row, on and 255 or 50, on and 0 or 50, on and 0 or 50, 2)
        local icon = row:FindFirstChildOfClass("ImageLabel")
        if icon then Stroke(icon, on and 255 or 50, on and 0 or 50, on and 0 or 50, 2) end
    end
end

local function removeEntry(entry)
    if mediaLocked then notify("Please wait", "Wait for the system to finish loading the images", 5) return end
    local key = entry.kind .. ":" .. entry.id
    if playingKey == key then playEntry(entry) end -- para a faixa antes
    for _, p in ipairs({
        ROOT .. "/Musics/" .. entry.id .. ".mp3", ROOT .. "/Videos/" .. entry.id .. ".webm",
        ROOT .. "/Roblox IDS/" .. entry.id .. ".rbx", ROOT .. "/Local Audios/" .. entry.id .. ".mp3",
        ROOT .. "/Internal/Cache/author_" .. entry.id .. ".png", ROOT .. "/Internal/Cache/thumb_" .. entry.id .. ".png",
    }) do
        if isfile(p) then pcall(delfile, p) end
    end
    for i = #library, 1, -1 do
        if library[i].id == entry.id and library[i].kind == entry.kind then table.remove(library, i) end
    end
    setFavorite(entry.id, false)
    trackMeta[entry.id] = nil
    saveMeta()
    if rows[key] then rows[key]:Destroy() rows[key] = nil end
    notify("Content deleted", entry.name, 8)
    refreshPlaylist()
end

-- botoes de favoritar e apagar ficam alem da borda da linha (arrasta pro lado pra ver), como no original
local function addRow(entry)
    local key = entry.kind .. ":" .. entry.id
    if rows[key] then return end
    local locked = entry.private == true
    local row = new("ImageButton", { Name = key, Size = UDim2.new(0, 148, 0, 35), BackgroundColor3 = DARK,
        AutoButtonColor = false, Visible = false }, playlistScroll)
    Corner(row, 5)
    Stroke(row, 50, 50, 50, 2)
    local icon = new("ImageLabel", { Size = UDim2.new(0, 35, 0, 35), BackgroundColor3 = DARK,
        Image = "rbxassetid://" .. KIND_ICON[entry.kind] }, row)
    Corner(icon, 5)
    Stroke(icon, 50, 50, 50, 2)
    local tag = makeText(row, entry.name, UDim2.new(0, 107, 1, 0), UDim2.new(0, 38, 0, 0), WHITE, { TextWrapped = true, Name = "tag" })

    local fav = new("ImageButton", { Size = UDim2.new(0, 35, 0, 35), Position = UDim2.new(1, 8, 0, 0), BackgroundColor3 = DARK,
        Image = isFavorite(entry.id) and "rbxassetid://122765197997575" or "rbxassetid://102097543764342" }, row)
    local del = new("ImageButton", { Size = UDim2.new(0, 35, 0, 35), Position = UDim2.new(1, 51, 0, 0), BackgroundColor3 = DARK,
        Image = "rbxassetid://125370105968945" }, row)
    for _, o in ipairs({ fav, del }) do Corner(o, 5) Stroke(o, 50, 50, 50, 2) end

    if entry.build then -- musica de boas-vindas: nao da pra apagar
        del.ImageTransparency = 0.8
        del.Active = false
    end
    if locked then -- Roblox privado/apagado: fica apagado e nao toca
        row.BackgroundTransparency, icon.BackgroundTransparency, icon.ImageTransparency = 0.9, 0.9, 0.9
        tag.TextColor3 = Color3.fromRGB(20, 20, 20)
    end

    row.MouseButton1Click:Connect(function()
        if locked then notify("Error", "This audio has been set to private or deleted, It cannot be played", 10) return end
        playEntry(entry)
    end)
    fav.MouseButton1Click:Connect(function()
        local on = not isFavorite(entry.id)
        setFavorite(entry.id, on)
        fav.Image = on and "rbxassetid://122765197997575" or "rbxassetid://102097543764342"
        notify(on and "Added to favorites" or "Removed from favorites", entry.name, 8)
        refreshPlaylist()
    end)
    del.MouseButton1Click:Connect(function()
        if not del.Active then return end
        removeEntry(entry)
    end)
    rows[key] = row
    if playingKey == key then highlightEntry(key) end
end

-- ===== le as pastas e monta a playlist =====
local updating, updateAgain = false, false

local function fixLongLocalNames()
    local dir = ROOT .. "/Local Audios"
    for _, path in ipairs(listfiles(dir)) do
        pcall(function()
            local file = path:match("[^/\\]+$")
            if file and file:sub(-4) == ".mp3" then
                local base = file:sub(1, -5)
                if #base > 90 then
                    local target = dir .. "/" .. base:sub(1, 80) .. "_" .. tostring(math.random(10000, 99999)) .. ".mp3"
                    if not isfile(target) then
                        writefile(target, readfile(path))
                        delfile(path)
                    end
                end
            end
        end)
    end
end

function UpdatePlaylist()
    if updating then updateAgain = true return end
    updating = true
    task.spawn(function()
        repeat
            updateAgain = false
            pcall(fixLongLocalNames)
            local sets = {
                { dir = ROOT .. "/Musics", ext = ".mp3", kind = "Musica" },
                { dir = ROOT .. "/Videos", ext = ".webm", kind = "Video" },
                { dir = ROOT .. "/Roblox IDS", ext = ".rbx", kind = "Roblox" },
                { dir = ROOT .. "/Local Audios", ext = ".mp3", kind = "Local" },
            }
            local found = {}
            -- 1) lista os arquivos
            for _, s in ipairs(sets) do
                if not isfolder(s.dir) then makefolder(s.dir) end
                local ok, files = pcall(listfiles, s.dir)
                for _, path in ipairs(ok and files or {}) do
                    local file = tostring(path):match("[^/\\]+$")
                    if file and file:sub(-#s.ext) == s.ext then
                        table.insert(found, { kind = s.kind, id = file:sub(1, -#s.ext - 1) })
                    end
                end
            end
            -- 2) pede os nomes que faltam (YouTube) de uma vez so
            local missing, seen = {}, {}
            for _, f in ipairs(found) do
                if (f.kind == "Musica" or f.kind == "Video") and isYtId(f.id) and not seen[f.id]
                    and not (trackMeta[f.id] and trackMeta[f.id].infoCached
                        and not tostring(trackMeta[f.id].name or ""):find("^YouTube video ")) then
                    seen[f.id] = true
                    table.insert(missing, f.id)
                end
            end
            if #missing > 0 then pcall(fetchInfos, missing) end
            -- 3) monta a biblioteca
            local have = {}
            for _, f in ipairs(found) do
                local key = f.kind .. ":" .. f.id
                have[key] = true
                if not rows[key] then
                    local meta = trackMeta[f.id] or {}
                    local entry = { kind = f.kind, id = f.id, name = meta.name or f.id, author = meta.author or "?",
                        thumb = meta.thumbnail, authorUrl = meta.authorUrl, source = meta.source, url = meta.url,
                        directUrl = meta.directUrl, build = (f.id == WELCOME_ID and f.kind == "Musica") or nil }
                    if f.kind == "Roblox" then
                        if not meta.name then
                            local ok, res = pcall(function()
                                return HttpService:JSONDecode(apiGet(API_BASE .. "/roblox?assetId=" .. f.id))
                            end)
                            if ok and type(res) == "table" and res.Name then
                                meta = { name = res.Name, creatorId = res.Creator and res.Creator.Id or 0,
                                    creatorName = res.Creator and res.Creator.Name or "?", public = res.Public }
                                trackMeta[f.id] = meta
                            end
                        end
                        entry.name = meta.name or f.id
                        entry.creatorId, entry.creatorName = meta.creatorId or 0, meta.creatorName or "?"
                        entry.private = (meta.public == false) or nil
                    elseif f.kind == "Local" then
                        entry.name = f.id
                    end
                    table.insert(library, entry)
                    addRow(entry)
                end
            end
            -- 4) tira o que nao existe mais
            for i = #library, 1, -1 do
                local e = library[i]
                local key = e.kind .. ":" .. e.id
                if not have[key] then
                    table.remove(library, i)
                    if rows[key] then rows[key]:Destroy() rows[key] = nil end
                end
            end
            saveMeta()
            refreshPlaylist()
        until not updateAgain
        updating = false
    end)
end

-- ===== abas da playlist =====
local function shiftTab(step)
    pcall(playUiSound, "88442833509532")
    local idx = table.find(TAB_ORDER, currentTab) or 1
    idx += step
    if idx > #TAB_ORDER then idx = 1 end
    if idx < 1 then idx = #TAB_ORDER end
    currentTab = TAB_ORDER[idx]
    if currentTab == "Pesquisar" then searchText, playlistSearchBox.Text = "", "" end
    refreshPlaylist()
end
playlistRight.MouseButton1Click:Connect(function() shiftTab(1) end)
playlistLeft.MouseButton1Click:Connect(function() shiftTab(-1) end)
playlistSearchBox.FocusLost:Connect(function()
    searchText = playlistSearchBox.Text:match("^%s*(.-)%s*$") or ""
    playlistSearchBox.Text = searchText
    refreshPlaylist()
end)

-- ===================== TELA "ADD NEW": busca e download =====================
local ALL_STATES
local function allStates()
    return { downloadText, waitingIcon, loadingIcon, noResultIcon, errorIcon, workingIcon, doneIcon,
        tutorialButton, retryButton, formatFrame, filterFrame, resultsScroll }
end
local function hideStates()
    for _, o in ipairs(allStates()) do o.Visible = false end
end
local function showMessage(title, text)
    downloadText.Text = rich(title, text)
    downloadText.Visible = true
end

-- giro continuo de um icone (spinner)
local spinFlags = {}
local function startSpin(icon)
    spinFlags[icon] = true
    task.spawn(function()
        while spinFlags[icon] do
            icon.Rotation = (icon.Rotation + 5) % 360
            task.wait(0.04)
        end
        icon.Rotation = 0
    end)
end
local function stopSpin(icon) spinFlags[icon] = nil end

lastQuery = ""
local searching, downloading = false, false

local function setBusy(on)
    if on then
        searchBox.Text = "Processing..."
        searchBox.Active = false
        pageFrame.Visible, pageWaitFrame.Visible = false, true
    else
        searchBox.Text = lastQuery
        searchBox.Active = true
        pageFrame.Visible, pageWaitFrame.Visible = true, false
    end
end

local function clearResults()
    for _, c in ipairs(resultsScroll:GetChildren()) do if c:IsA("Frame") then c:Destroy() end end
end

-- volta a tela de busca ao estado inicial (acontece quando voce clica na caixa de busca)
local function cancelSearchUi()
    hideStates()
    clearResults()
    resultsScroll.CanvasPosition = Vector2.new(0, 0)
    waitingIcon.Visible = true
    showMessage("Start a search", "We'll do our best to find your video or music")
    pageFrame.Visible, pageWaitFrame.Visible = false, true
    formatTitle.Text = ""
    formatThumb.Image = "rbxassetid://0"
    pendingTrack = nil
end

local function relayoutResults()
    local y = 0
    for _, c in ipairs(resultsScroll:GetChildren()) do
        if c:IsA("Frame") then c.Position = UDim2.new(0, 7, 0, y + 5) y += 58 end
    end
    resultsScroll.CanvasSize = UDim2.new(0, 0, 0, math.max(y - 3, 0))
end

local function normalizeRow(r)
    if type(r) ~= "table" then return nil end
    local rawId = tostring(r.id or "")
    if rawId == "" then return nil end
    local source = tostring(r.source or YmpSource or "youtube"):lower()
    rawId = rawId:gsub("^youtube:", "")
    local thumb = r.thumbnail or r.cover or r.Thumbnail or ""
    if type(thumb) == "table" then thumb = thumb.url or "" end
    local author = r.author
    if type(author) == "table" then author = author.nickname or author.unique_id or author.name or "" end
    local url = tostring(r.url or r.share_url or r.permalink or "")
    if source == "youtube" and url == "" then url = "https://youtu.be/" .. rawId end
    local clean = rawId:gsub("[^%w_-]", "_"):gsub("_+", "_"):gsub("^_+", ""):gsub("_+$", "")
    if clean == "" then clean = source .. "_" .. tostring(math.random(100000, 999999)) end
    if #clean > 72 then clean = clean:sub(1, 56) end
    local directUrl = r.directUrl or r.direct_url
    if source == "audius" and not directUrl then
        directUrl = "https://api.audius.co/v1/tracks/" .. HttpService:UrlEncode((rawId:gsub("^audius:", ""))) .. "/stream"
    end
    local dur = r.duration
    if type(dur) == "number" then
        local s = math.floor(dur)
        dur = s >= 3600 and string.format("%d:%02d:%02d", s // 3600, s % 3600 // 60, s % 60) or string.format("%d:%02d", s // 60, s % 60)
    end
    return {
        id = clean, source = source,
        name = tostring(r.name or r.title or r.Name or "Unknown"):gsub("[<>]", ""):sub(1, 90),
        author = tostring(author or r.author_name or r.artist or r.CreatorName or source):gsub("[<>]", ""):sub(1, 60),
        thumbnail = tostring(thumb or ""), authorUrl = tostring(r.AuthorUrl or r.authorUrl or ""),
        duration = (dur and dur ~= "") and tostring(dur) or "0:00", url = url, directUrl = directUrl,
        kind = tostring(r.kind or ""),
    }
end

-- ----- tela de escolha de formato -----
pendingTrack = nil
local lastKind = nil

local function openFormatScreen(track)
    pendingTrack = track
    resultsScroll.Visible = false
    formatFrame.Visible = true
    local cache = ROOT .. "/Internal/Cache/Search_" .. track.id .. ".jpg"
    if isfile(cache) then
        formatThumb.Image = getcustomasset(cache)
        if track.source == "youtube" then
            formatThumb.ImageRectOffset, formatThumb.ImageRectSize = Vector2.new(0, 45), Vector2.new(480, 270)
        else
            formatThumb.ImageRectOffset, formatThumb.ImageRectSize = Vector2.new(0, 0), Vector2.new(0, 0)
        end
    else
        formatThumb.Image = "rbxassetid://110787075859454"
        formatThumb.ImageRectOffset, formatThumb.ImageRectSize = Vector2.new(0, 0), Vector2.new(0, 0)
    end
    local haveMp3 = isfile(ROOT .. "/Musics/" .. track.id .. ".mp3")
    local haveMp4 = isfile(ROOT .. "/Videos/" .. track.id .. ".webm")
    local audioOnly = (YmpAudioOnly and YmpAudioOnly[track.source]) or track.kind == "file"
    mp3Button.BackgroundTransparency = haveMp3 and 0.9 or 0
    mp3Button.AutoButtonColor = not haveMp3
    mp3Text.TextColor3 = haveMp3 and DARK or Color3.fromRGB(0, 191, 255)
    local blockVideo = haveMp4 or audioOnly
    mp4Button.BackgroundTransparency = blockVideo and 0.9 or 0
    mp4Button.AutoButtonColor = not blockVideo
    mp4Text.TextColor3 = blockVideo and DARK or Color3.fromRGB(154, 205, 50)
    formatTitle.Text = rich(track.name, track.author)
end

local function addResultRow(track)
    local f = new("Frame", { Size = UDim2.new(0, 221, 0, 43), BackgroundColor3 = DARK, BorderSizePixel = 0 }, resultsScroll)
    Corner(f, 5)
    Stroke(f, 50, 50, 50, 2)
    local thumb = new("ImageLabel", { Size = UDim2.new(0, 60, 0, 43), BackgroundColor3 = DARK }, f)
    Corner(thumb, 5)
    Stroke(thumb, 50, 50, 50, 2)
    local dur = new("Frame", { Size = UDim2.new(0, 25, 0, 10), Position = UDim2.new(0, 3, 0, 3),
        BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.5, BorderSizePixel = 0 }, thumb)
    Corner(dur, 5)
    makeText(dur, track.duration, UDim2.new(1, 0, 1, 0), UDim2.new(0, 0, 0, 0))
    new("Frame", { Size = UDim2.new(0, 2, 1, 0), Position = UDim2.new(0, 60, 0, 0),
        BackgroundColor3 = Color3.fromRGB(50, 50, 50), BorderSizePixel = 0 }, f)
    new("TextLabel", { Size = UDim2.new(0, 108, 1, -6), Position = UDim2.new(0, 65, 0, 3), BackgroundTransparency = 1,
        RichText = true, Font = Enum.Font.SourceSansBold, TextScaled = true,
        Text = '<font color="rgb(255,255,255)">' .. track.name .. '</font>\n<font color="rgb(192,192,192)">By ' .. track.author .. "</font>" }, f)
    new("Frame", { Size = UDim2.new(0, 2, 1, 0), Position = UDim2.new(0, 176, 0, 0),
        BackgroundColor3 = Color3.fromRGB(50, 50, 50), BorderSizePixel = 0 }, f)
    local btn = new("ImageButton", { Size = UDim2.new(0, 33, 0, 33), Position = UDim2.new(0, 183, 0, 5), BackgroundColor3 = DARK,
        AutoButtonColor = false, Image = "rbxassetid://126311565377599" }, f)
    Corner(btn, 5)
    Stroke(btn, 50, 50, 50, 2)

    -- miniatura baixada em segundo plano (e apagada quando a linha some)
    local cache = ROOT .. "/Internal/Cache/Search_" .. track.id .. ".jpg"
    task.spawn(function()
        local ok = pcall(function()
            local data = game:HttpGet(track.thumbnail)
            writefile(cache, data)
            thumb.Image = getcustomasset(cache)
            if track.source == "youtube" then
                thumb.ImageRectOffset, thumb.ImageRectSize = Vector2.new(0, 45), Vector2.new(480, 270)
            end
        end)
        if not ok then thumb.Image = "rbxassetid://110787075859454" end
    end)
    f.Destroying:Connect(function() pcall(function() if isfile(cache) and not pendingTrack then delfile(cache) end end) end)
    btn.MouseButton1Click:Connect(function() openFormatScreen(track) end)
    relayoutResults()
end

local function addRobloxResult(info)
    local f = new("Frame", { Size = UDim2.new(0, 221, 0, 43), BackgroundColor3 = DARK, BorderSizePixel = 0 }, resultsScroll)
    Corner(f, 5)
    Stroke(f, 50, 50, 50, 2)
    local thumb = new("ImageLabel", { Size = UDim2.new(0, 60, 0, 43), BackgroundColor3 = DARK,
        Image = "rbxassetid://112075012925512" }, f)
    Corner(thumb, 5)
    new("Frame", { Size = UDim2.new(0, 2, 1, 0), Position = UDim2.new(0, 60, 0, 0),
        BackgroundColor3 = Color3.fromRGB(50, 50, 50), BorderSizePixel = 0 }, f)
    new("TextLabel", { Size = UDim2.new(0, 108, 1, -6), Position = UDim2.new(0, 65, 0, 3), BackgroundTransparency = 1,
        RichText = true, Font = Enum.Font.SourceSansBold, TextScaled = true,
        Text = '<font color="rgb(255,255,255)">' .. info.name .. '</font>\n<font color="rgb(192,192,192)">By ' .. info.creatorName .. "</font>" }, f)
    new("Frame", { Size = UDim2.new(0, 2, 1, 0), Position = UDim2.new(0, 176, 0, 0),
        BackgroundColor3 = Color3.fromRGB(50, 50, 50), BorderSizePixel = 0 }, f)
    local have = isfile(ROOT .. "/Roblox IDS/" .. info.id .. ".rbx")
    local btn = new("ImageButton", { Size = UDim2.new(0, 33, 0, 33), Position = UDim2.new(0, 183, 0, 5), BackgroundColor3 = DARK,
        AutoButtonColor = false, Image = have and "rbxassetid://75203635436406" or "rbxassetid://125446601626694" }, f)
    Corner(btn, 5)
    Stroke(btn, 50, 50, 50, 2)
    btn.MouseButton1Click:Connect(function()
        if isfile(ROOT .. "/Roblox IDS/" .. info.id .. ".rbx") then
            notify("Error", "You already have this Roblox ID in your playlist!", 5)
            return
        end
        pcall(writefile, ROOT .. "/Roblox IDS/" .. info.id .. ".rbx", "")
        trackMeta[info.id] = { name = info.name, creatorId = info.creatorId, creatorName = info.creatorName, public = info.public }
        saveMeta()
        cancelSearchUi()
        UpdatePlaylist()
    end)
    relayoutResults()
end

-- ----- busca -----
local function showSearchError(title, text, isNoResult)
    resultsScroll.Visible = false
    if isNoResult then noResultIcon.Visible = true else errorIcon.Visible = true tutorialButton.Visible = true end
    showMessage(title, text)
end

-- acha o id do video em qualquer formato de link do YouTube (watch, youtu.be, shorts, embed, live)
local function ytIdFromLink(q)
    local id = q:match("youtu%.be/([%w_-]+)") or q:match("[?&]v=([%w_-]+)")
        or q:match("youtube%.com/shorts/([%w_-]+)") or q:match("youtube%.com/embed/([%w_-]+)")
        or q:match("youtube%.com/live/([%w_-]+)")
    if id and #id > 11 then id = id:sub(1, 11) end
    return id
end

-- link colado: busca o titulo, autor e foto de verdade na API (em vez de mostrar o link/id)
local function ytLinkResult(vid)
    local meta = trackMeta[vid]
    if not (meta and meta.infoCached and meta.name and not tostring(meta.name):find("^YouTube video ")) then
        pcall(fetchInfos, { vid })
        meta = trackMeta[vid]
    end
    if meta and meta.infoCached and meta.name and meta.name ~= "" then
        return { { id = vid, name = meta.name, author = meta.author or "YouTube",
            thumbnail = meta.thumbnail or ("https://i.ytimg.com/vi/" .. vid .. "/hqdefault.jpg"),
            authorUrl = meta.authorUrl or "", duration = meta.duration, url = "https://youtu.be/" .. vid } }
    end
    -- a API nao respondeu: mostra o generico (o nome certo entra depois, quando a API voltar)
    return { { id = vid, name = "YouTube video " .. vid, author = "YouTube", url = "https://youtu.be/" .. vid,
        thumbnail = "https://i.ytimg.com/vi/" .. vid .. "/hqdefault.jpg" } }
end

function runSearch(query)
    if searching or downloading then return end
    searching = true
    lastQuery = query
    clearResults()
    hideStates()
    setBusy(true)
    loadingIcon.Visible = true
    startSpin(loadingIcon)

    local function finish()
        stopSpin(loadingIcon)
        loadingIcon.Visible = false
        setBusy(false)
        searching = false
    end

    task.spawn(function()
        local results, done = nil, false
        task.spawn(function()
            local source = YmpSource or "youtube"
            if query:match("^%d+$") and #query >= 5 then
                -- numero = ID de audio do Roblox
                local ok, res = pcall(function()
                    return HttpService:JSONDecode(apiGet(API_BASE .. "/roblox?assetId=" .. query))
                end)
                if ok and type(res) == "table" and res.Name then
                    results = { { type = "roblox", id = query, Name = res.Name,
                        CreatorName = res.Creator and res.Creator.Name or "?", CreatorId = res.Creator and res.Creator.Id or 0,
                        Public = res.Public } }
                else
                    results = "sem"
                end
            elseif source ~= "youtube" and searchBySource and not ytIdFromLink(query) then
                results = searchBySource(source, query, filters.Pagina)
            else
                local vid = ytIdFromLink(query)
                if vid then
                    results = ytLinkResult(vid)
                else
                    results = searchYoutubePremium(filters.Ordem, filters.Data, filters.Duracao, filters.Pagina, "", "0", query)
                    if results == "denied" or results == "error" then results = searchYoutubeFree(query) end
                end
            end
            done = true
        end)
        local t0 = tick()
        while not done and tick() - t0 < ((YmpSource == "youtube" or not YmpSource) and 15 or 45) do task.wait(0.1) end
        finish()
        if not done or results == "error" or not results then
            showSearchError("Something went wrong", "There was an instability on our servers or in your internet connection, Please try again")
            return
        end
        if results == "rate" then showSearchError("Too many requests", "You are making too many requests, Wait a few seconds and try again!") return end
        if results == "sem" then showSearchError("No results", "We checked everywhere possible, but we couldn't find any results for that search", true) return end
        if type(results) ~= "table" then showSearchError("Something went wrong", "Please try again") return end

        local count = 0
        for _, r in ipairs(results) do
            if r.type == "roblox" then
                addRobloxResult({ id = tostring(r.id), name = tostring(r.Name or r.name or r.id),
                    creatorName = tostring(r.CreatorName or "?"), creatorId = r.CreatorId or 0, public = r.Public })
                count += 1
            else
                local track = normalizeRow(r)
                if track then
                    trackMeta[track.id] = { name = track.name, author = track.author, thumbnail = track.thumbnail,
                        authorUrl = track.authorUrl, source = track.source, url = track.url, directUrl = track.directUrl,
                        kind = track.kind }
                    addResultRow(track)
                    count += 1
                end
            end
        end
        if count == 0 then showSearchError("No results", "We checked everywhere possible, but we couldn't find any results for that search", true) return end
        resultsScroll.CanvasPosition = Vector2.new(0, 0)
        resultsScroll.Visible = true
    end)
end

-- ----- download -----
local function showDownloadError(reason)
    stopSpin(workingIcon)
    workingIcon.Visible = false
    errorIcon.Visible, tutorialButton.Visible, retryButton.Visible = true, true, true
    showMessage("Something went wrong", reason or "There was an instability on our servers or in your internet connection, Please try again")
    setBusy(false)
    downloading = false
    if not mainFrame.Visible or not screens[4].Visible then
        notify("Something went wrong", reason or "There was an instability on our servers or in your internet connection, Please try again", 10)
    end
end

local function startDownload(kind)
    local track = pendingTrack
    if not track or downloading then return end
    downloading = true
    lastKind = kind
    formatFrame.Visible, filterFrame.Visible = false, false
    errorIcon.Visible, tutorialButton.Visible, retryButton.Visible = false, false, false
    setBusy(true)
    workingIcon.Visible = true
    startSpin(workingIcon)
    showMessage("Please wait", "We are obtaining data from your file")

    task.spawn(function()
        local url = (track.url and track.url ~= "" and track.url) or ("https://youtu.be/" .. track.id)
        local direct = track.directUrl
        if (not direct or direct == "") and track.audioUrl then
            local low = tostring(track.audioUrl):lower()
            if low:find("mime_type=audio_mpeg", 1, true) or low:match("%.mp3[%?#]") or low:match("%.mp3$") then direct = track.audioUrl end
        end

        local raw
        if kind == "Musica" then
            raw = (direct and direct ~= "") and ("Download1: " .. direct) or DownloadMusic(url)
        else
            -- no original, baixar video tambem baixa o mp3 em segundo plano (e ele que toca)
            task.spawn(function()
                pcall(function()
                    local mraw = (direct and direct ~= "") and ("Download1: " .. direct) or DownloadMusic(url)
                    if mraw ~= "error" and mraw ~= "rate" then
                        local data = fetchValidFile(mraw, "audio")
                        if data then writefile(ROOT .. "/Musics/" .. track.id .. ".mp3", data) end
                    end
                end)
            end)
            raw = DownloadVideo(url)
        end

        if raw == "error" or raw == "rate" or raw == "denied" or type(raw) ~= "string" then showDownloadError() return end
        showMessage("Almost ready", "We are downloading your file to add it to your playlist")

        local data, why = fetchValidFile(raw, kind == "Musica" and "audio" or "video")
        if not data then showDownloadError(why) return end

        local folder = ROOT .. (kind == "Video" and "/Videos" or "/Musics")
        local target = folder .. "/" .. track.id .. (kind == "Video" and ".webm" or ".mp3")
        local okW = pcall(function()
            if not isfolder(folder) then makefolder(folder) end
            writefile(target, data)
        end)
        if not okW or not isfile(target) then showDownloadError("Could not save the file (writefile failed)") return end

        trackMeta[track.id] = { name = track.name, author = track.author, thumbnail = track.thumbnail,
            authorUrl = track.authorUrl, source = track.source, url = track.url, directUrl = track.directUrl,
            kind = track.kind, infoCached = not tostring(track.name):find("^YouTube video ") }
        saveMeta()
        task.wait(1)
        UpdatePlaylist()

        stopSpin(workingIcon)
        workingIcon.Visible = false
        doneIcon.Visible = true
        showMessage("Download complete!", "Everything went well, and it's already been added to your playlist")
        setBusy(false)
        downloading = false
        if not mainFrame.Visible or not screens[4].Visible then
            notify("Download complete!", "Everything went well, and it's already been added to your playlist", 10)
        end
    end)
end

mp3Button.MouseButton1Click:Connect(function()
    if not pendingTrack then return end
    if isfile(ROOT .. "/Musics/" .. pendingTrack.id .. ".mp3") then
        notify("Error", "You already have this song in your playlist!", 5)
        return
    end
    startDownload("Musica")
end)
mp4Button.MouseButton1Click:Connect(function()
    if not pendingTrack then return end
    if (YmpAudioOnly and YmpAudioOnly[pendingTrack.source]) or pendingTrack.kind == "file" then
        notify("Error", "Audio only: " .. tostring(pendingTrack.source), 5)
        return
    end
    if isfile(ROOT .. "/Videos/" .. pendingTrack.id .. ".webm") then
        notify("Error", "You already have this video in your playlist!", 5)
        return
    end
    startDownload("Video")
end)
cancelFormatButton.MouseButton1Click:Connect(function()
    formatFrame.Visible = false
    resultsScroll.Visible = true
    formatTitle.Text = ""
    formatThumb.Image = "rbxassetid://0"
end)
retryButton.MouseButton1Click:Connect(function()
    if lastKind then
        notify("Trying Again", "We will try downloading again", 7)
        startDownload(lastKind)
    end
end)
tutorialButton.MouseButton1Click:Connect(function()
    notify("Link copied!", "The link has been copied successfully \u{2014} Paste it into your browser for instructions on how to resolve download errors", 8)
    copyToClipboard("https://raw.githubusercontent.com/zxcursedsocute/Youtube-Music-Player-Free/refs/heads/main/Tutorial.txt")
end)

-- ----- filtros: abre por cima e restaura o que estava visivel -----
local hiddenByFilter = {}
filterButton.MouseButton1Click:Connect(function()
    if searching or downloading then return end
    if not filterFrame.Visible then
        hiddenByFilter = {}
        for _, o in ipairs({ downloadText, waitingIcon, loadingIcon, noResultIcon, formatFrame, resultsScroll, doneIcon, errorIcon }) do
            if o.Visible then table.insert(hiddenByFilter, o) o.Visible = false end
        end
        filterFrame.Visible = true
    else
        for _, o in ipairs(hiddenByFilter) do o.Visible = true end
        hiddenByFilter = {}
        filterFrame.Visible = false
    end
end)

-- ----- caixa de busca -----
searchBox.Focused:Connect(function() cancelSearchUi() end)
searchBox.FocusLost:Connect(function()
    local q = searchBox.Text:match("^%s*(.-)%s*$") or ""
    if q == "" or q == "Processing..." then searchBox.Text = "" return end
    -- limpa miniaturas antigas de busca
    pcall(function()
        for _, p in ipairs(listfiles(ROOT .. "/Internal/Cache")) do
            if string.find(p, "Search_") then delfile(p) end
        end
    end)
    if setPage then setPage(1, true) else filters.Pagina = 1 end
    runSearch(q)
end)

pageFrame.Visible, pageWaitFrame.Visible = false, true
refreshPlaylist()

end


do -- ymp2_07_fontes_filtros.lua
-- YouTube Music Player - PARTE 7a: fontes de busca (YouTube, SoundCloud, TikTok, Audius...)
-- Usa sourceButton / searchBox / screens[4] da parte 4 e apiGet / API_BASE da parte 1

YmpSourceList = {
    { id = "youtube",    label = "YouTube",      short = "YT",  color = { 205, 32, 31 },  domain = "youtube.com",      tag = "" },
    { id = "soundcloud", label = "SoundCloud",   short = "SC",  color = { 238, 94, 20 },  domain = "soundcloud.com",   tag = "" },
    { id = "tiktok",     label = "TikTok",       short = "TT",  color = { 25, 25, 25 },   domain = "tiktok.com",       tag = "" },
    { id = "audius",     label = "Audius",       short = "AU",  color = { 126, 86, 204 }, domain = "audius.co",        tag = "" },
    { id = "audiomack",  label = "Audiomack",    short = "AM",  color = { 214, 140, 10 }, domain = "audiomack.com",    tag = "beta" },
    { id = "facebook",   label = "Facebook",     short = "FB",  color = { 24, 119, 242 }, domain = "facebook.com",     tag = "beta" },
    { id = "x",          label = "X (Twitter)",  short = "X",   color = { 15, 15, 15 },   domain = "x.com",            tag = "beta" },
    { id = "mixcloud",   label = "Mixcloud",     short = "MX",  color = { 45, 90, 200 },  domain = "mixcloud.com",     tag = "beta" },
    { id = "archive",    label = "Archive",      short = "AR",  color = { 100, 100, 100 }, domain = "archive.org",     tag = "beta" },
    { id = "peertube",   label = "PeerTube",     short = "PT",  color = { 240, 120, 50 }, domain = "joinpeertube.org", tag = "beta" },
    { id = "openverse",  label = "Openverse",    short = "OV",  color = { 40, 160, 120 }, domain = "openverse.org",    tag = "beta" },
    { id = "link",       label = "Link / URL",   short = "URL", color = { 0, 170, 160 },  domain = "",                 tag = "" },
}
YmpAudioOnly = { soundcloud = true, audius = true, audiomack = true, mixcloud = true, archive = true, openverse = true }
YmpLinkOnly  = { facebook = true, link = true }

YmpSourceIndex = 1
YmpSource = "youtube"
local SOURCE_FILE = ROOT .. "/Internal/Source.txt"

-- fonte escolhida da ultima vez (ou getgenv().YMP_SOURCE)
do
    local wanted = type(getgenv) == "function" and getgenv().YMP_SOURCE
    if type(wanted) ~= "string" or wanted == "" then
        pcall(function() if isfile(SOURCE_FILE) then wanted = tostring(readfile(SOURCE_FILE)) end end)
    end
    if type(wanted) == "string" then
        wanted = wanted:lower():gsub("%s+", "")
        for i, it in ipairs(YmpSourceList) do
            if it.id == wanted then YmpSourceIndex = i YmpSource = it.id break end
        end
    end
end

-- hash simples pra gerar id de link
local function hashStr(s)
    local h = 5381
    s = tostring(s or "")
    for i = 1, #s do h = (h * 33 + s:byte(i)) % 4294967296 end
    return string.format("%x", h)
end

-- ===== busca por fonte =====
function searchBySource(source, query, page)
    source = tostring(source or "youtube"):lower()
    local q = tostring(query or ""):match("^%s*(.-)%s*$") or ""
    if q == "" then return "sem" end

    -- "site.com/algo" sem http vira link
    if not q:match("^https?://") and not q:find("%s") and q:match("^[%w%-%.]+%.%a+/.+") then
        q = "https://" .. q
    end

    -- link colado: vira um resultado direto, detectando a fonte pelo dominio
    if q:match("^https?://") then
        local host = q:lower():match("^https?://([^/]+)") or source
        local detected = source
        local map = { { "tiktok.com", "tiktok" }, { "soundcloud.com", "soundcloud" }, { "audius.co", "audius" },
            { "audiomack.com", "audiomack" }, { "mixcloud.com", "mixcloud" }, { "facebook.com", "facebook" },
            { "fb.watch", "facebook" }, { "x.com", "x" }, { "twitter.com", "x" } }
        for _, m in ipairs(map) do
            if host:find(m[1], 1, true) then detected = m[2] break end
        end
        local low = q:lower()
        local isMp3 = low:match("%.mp3[%?#]") or low:match("%.mp3$") or low:find("mime_type=audio_mpeg", 1, true)
        local tail = q:gsub("[%?#].*$", ""):match("([^/]+)$") or ""
        tail = tail:gsub("%.[%w]+$", ""):gsub("%%(%x%x)", function(hex)
            return string.char(tonumber(hex, 16) or 32)
        end):gsub("[-_+]+", " ")
        if tail == "" then tail = "Link from " .. host end
        return { {
            id = detected .. ":" .. hashStr(q), name = tail, author = host, thumbnail = "", duration = "0:00",
            source = detected, url = q, kind = isMp3 and "file" or "link", directUrl = isMp3 and q or nil,
        } }
    end

    if YmpLinkOnly[source] then return "sem" end -- Facebook / Link so aceitam URL

    local pageN = math.max(1, math.min(10, tonumber(page) or 1))
    local url = API_BASE .. "/search/" .. source .. "/" .. HttpService:UrlEncode(q) .. "?page=" .. tostring(pageN)
    local ok, res = pcall(apiGet, url)
    if not ok or not res then return "error" end
    local okJ, data = pcall(HttpService.JSONDecode, HttpService, res)
    if okJ and type(data) == "table" then
        if data.results then return data.results end
        if data[1] then return data end
    end
    local low = string.lower(tostring(res))
    if low:find("too many requests") then return "rate" end
    if low:find("no results") or low:find("not found") then return "sem" end
    return "error"
end

-- ===== UI do seletor =====
local sourceChipBadge = new("TextLabel", {
    Size = UDim2.new(0, 24, 0, 24), Position = UDim2.new(0, 5, 0, 7), BackgroundColor3 = Color3.fromRGB(205, 32, 31),
    TextColor3 = WHITE, Font = Enum.Font.SourceSansBold, TextScaled = true, Text = "YT",
}, sourceButton)
Corner(sourceChipBadge, 5)
local sourceChipIcon = new("ImageLabel", {
    Size = UDim2.new(0, 24, 0, 24), Position = UDim2.new(0, 5, 0, 7), BackgroundTransparency = 1,
    ScaleType = Enum.ScaleType.Fit,
}, sourceButton)
new("TextLabel", { Size = UDim2.new(0, 11, 0, 16), Position = UDim2.new(0, 29, 0, 11), BackgroundTransparency = 1,
    Text = "\u{25bc}", TextColor3 = Color3.fromRGB(0, 191, 255), Font = Enum.Font.SourceSansBold, TextScaled = true }, sourceButton)

local sourcePanel = new("Frame", { Size = UDim2.new(0, 235, 0, 192), Position = UDim2.new(0, 6, 0, 52),
    BackgroundColor3 = Color3.fromRGB(22, 22, 24), BorderSizePixel = 0, Visible = false, Active = true, ZIndex = 60 },
    screens[4])
Corner(sourcePanel, 6)
Stroke(sourcePanel, 60, 60, 60, 1)
makeText(sourcePanel, "Search on:", UDim2.new(1, -12, 0, 18), UDim2.new(0, 8, 0, 3), Color3.fromRGB(160, 160, 160),
    { TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 61 })
local panelScroll = new("ScrollingFrame", { Size = UDim2.new(1, -4, 1, -24), Position = UDim2.new(0, 2, 0, 22),
    BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 2,
    CanvasSize = UDim2.new(0, 0, 0, #YmpSourceList * 30 + 4), ZIndex = 61 }, sourcePanel)
new("UIListLayout", { Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder }, panelScroll)
new("UIPadding", { PaddingLeft = UDim.new(0, 3), PaddingTop = UDim.new(0, 2) }, panelScroll)

local sourceIcons, sourceRows = {}, {}

local function refreshRows()
    for i, row in ipairs(sourceRows) do
        local on = (i == YmpSourceIndex)
        row.btn.BackgroundColor3 = on and Color3.fromRGB(38, 38, 42) or Color3.fromRGB(22, 22, 24)
        row.name.TextColor3 = on and Color3.fromRGB(0, 191, 255) or WHITE
        row.dot.Visible = on
    end
end

local function updateSourceButton()
    local it = YmpSourceList[YmpSourceIndex] or YmpSourceList[1]
    YmpSource = it.id
    sourceChipBadge.Text = it.short
    sourceChipBadge.BackgroundColor3 = Color3.fromRGB(it.color[1], it.color[2], it.color[3])
    sourceChipIcon.Image = sourceIcons[it.id] or ""
    if it.id == "link" then searchBox.PlaceholderText = "Paste any link"
    elseif YmpLinkOnly[it.id] then searchBox.PlaceholderText = "Paste link: " .. it.label
    else searchBox.PlaceholderText = "Search: " .. it.label end
    refreshRows()
end

local function selectSource(i)
    YmpSourceIndex = i
    filters.Pagina = 1
    updateSourceButton()
    sourcePanel.Visible = false
    pcall(function() writefile(SOURCE_FILE, YmpSource) end)
    notify("Search", YmpSourceList[i].label, 2)
end

for i, it in ipairs(YmpSourceList) do
    local btn = new("TextButton", { Name = "YmpSrc_" .. it.id, Size = UDim2.new(1, -6, 0, 28),
        BackgroundColor3 = Color3.fromRGB(22, 22, 24), AutoButtonColor = false, Text = "", LayoutOrder = i, ZIndex = 62 },
        panelScroll)
    Corner(btn, 5)
    local badge = new("TextLabel", { Size = UDim2.new(0, 20, 0, 20), Position = UDim2.new(0, 4, 0, 4),
        BackgroundColor3 = Color3.fromRGB(it.color[1], it.color[2], it.color[3]), TextColor3 = WHITE,
        Font = Enum.Font.SourceSansBold, TextScaled = true, Text = it.short, ZIndex = 63 }, btn)
    Corner(badge, 5)
    local icon = new("ImageLabel", { Size = UDim2.new(0, 20, 0, 20), Position = UDim2.new(0, 4, 0, 4),
        BackgroundTransparency = 1, ScaleType = Enum.ScaleType.Fit, ZIndex = 64 }, btn)
    local nameLbl = makeText(btn, it.label, UDim2.new(0, 118, 1, 0), UDim2.new(0, 30, 0, 0), WHITE,
        { TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 63 })
    makeText(btn, it.tag, UDim2.new(0, 62, 1, 0), UDim2.new(1, -90, 0, 0), Color3.fromRGB(140, 140, 140),
        { TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 63 })
    local dot = new("Frame", { Size = UDim2.new(0, 8, 0, 8), Position = UDim2.new(1, -18, 0, 10),
        BackgroundColor3 = Color3.fromRGB(0, 191, 255), BorderSizePixel = 0, ZIndex = 63 }, btn)
    Corner(dot, 8)
    sourceRows[i] = { btn = btn, name = nameLbl, dot = dot, icon = icon }
    btn.MouseButton1Click:Connect(function() selectSource(i) end)
end

-- favicons de cada site (baixados uma vez e guardados no cache)
local iconsRequested = false
local function loadIcons()
    if iconsRequested then return end
    iconsRequested = true
    task.spawn(function()
        for i, it in ipairs(YmpSourceList) do
            pcall(function()
                if it.domain == "" then return end
                local path = ROOT .. "/Internal/Cache/src_" .. it.id .. ".png"
                if not isfile(path) then
                    local urls = {
                        "https://t2.gstatic.com/faviconV2?client=SOCIAL&type=FAVICON&fallback_opts=TYPE,SIZE,URL&url=http://"
                            .. it.domain .. "&size=64",
                        "https://icons.duckduckgo.com/ip3/" .. it.domain .. ".ico",
                    }
                    for _, u in ipairs(urls) do
                        local ok, data = pcall(game.HttpGet, game, u)
                        if ok and type(data) == "string" and data:sub(1, 4) == "\137PNG" then
                            writefile(path, data)
                            break
                        end
                    end
                end
                if isfile(path) then
                    local asset = getcustomasset(path)
                    sourceIcons[it.id] = asset
                    sourceRows[i].icon.Image = asset
                    if YmpSource == it.id then sourceChipIcon.Image = asset end
                end
            end)
        end
    end)
end

sourceButton.MouseButton1Click:Connect(function()
    sourcePanel.Visible = not sourcePanel.Visible
    if sourcePanel.Visible then loadIcons() end
end)
searchBox.Focused:Connect(function() sourcePanel.Visible = false end)
if filterButton then filterButton.MouseButton1Click:Connect(function() sourcePanel.Visible = false end) end

updateSourceButton()
loadIcons()


-- YouTube Music Player - PARTE 7b: filtros de busca e paginacao (1 a 10)
-- Usa filterButton, filterFrame*, pageFrame da parte 4 e runSearch / lastQuery da parte 6

local ORDER_OPTS    = { "relevance", "view" }
local DATE_OPTS     = { "any", "hours", "today", "week", "month", "year" }
local DURATION_OPTS = { "any", "short", "medium", "long" }

local LABELS = {
    relevance = "Relevance", view = "Most viewed", any = "Any", hours = "Last hours", today = "Today",
    week = "This week", month = "This month", year = "This year", short = "Short(less than 4 minutes)",
    medium = "Medium(4 to 20 minutes)", long = "Long(more than 20 minutes)",
}

-- valores escolhidos na tela (so valem depois de "Apply filters")
local pending = { Ordem = "relevance", Data = "any", Duracao = "any" }

local function cycle(list, current)
    for i, v in ipairs(list) do
        if v == current then return list[i % #list + 1] end
    end
    return list[1]
end

local orderBtn = makeButton(filterScroll, "", UDim2.new(0, 221, 0, 35), UDim2.new(0, 7, 0, 5))
local dateBtn  = makeButton(filterScroll, "", UDim2.new(0, 221, 0, 35), UDim2.new(0, 7, 0, 50))
local durBtn   = makeButton(filterScroll, "", UDim2.new(0, 221, 0, 35), UDim2.new(0, 7, 0, 95))
local applyBtn  = makeButton(filterScroll, "Apply filters", UDim2.new(0, 100, 0, 35), UDim2.new(0, 7, 0, 145),
    Color3.fromRGB(154, 205, 50))
local removeBtn = makeButton(filterScroll, "Remove filters", UDim2.new(0, 100, 0, 35), UDim2.new(0, 121, 0, 145),
    Color3.fromRGB(178, 34, 34))
for _, b in ipairs({ orderBtn, dateBtn, durBtn, applyBtn, removeBtn }) do Stroke(b, 50, 50, 50, 2) end

local function refreshTexts()
    orderBtn.Text = "Order:\n" .. LABELS[pending.Ordem]
    dateBtn.Text  = "Upload Date:\n" .. LABELS[pending.Data]
    durBtn.Text   = "Duration:\n" .. LABELS[pending.Duracao]
end
refreshTexts()

orderBtn.MouseButton1Click:Connect(function() pending.Ordem = cycle(ORDER_OPTS, pending.Ordem) refreshTexts() end)
dateBtn.MouseButton1Click:Connect(function() pending.Data = cycle(DATE_OPTS, pending.Data) refreshTexts() end)
durBtn.MouseButton1Click:Connect(function() pending.Duracao = cycle(DURATION_OPTS, pending.Duracao) refreshTexts() end)

-- (o botao de filtro e ligado na parte 6, que restaura o que estava na tela)

applyBtn.MouseButton1Click:Connect(function()
    if not state.isPremium then notify("Option blocked", "Get a Premium key to use this!", 6) return end
    if lastQuery == "" then notify("Error", "Do a search before applying filters!", 6) return end
    filters.Ordem, filters.Data, filters.Duracao = pending.Ordem, pending.Data, pending.Duracao
    filters.Pagina = 1
    filterFrame.Visible = false
    setPage(1, true)
    runSearch(lastQuery)
end)

removeBtn.MouseButton1Click:Connect(function()
    if pending.Ordem == "relevance" and pending.Data == "any" and pending.Duracao == "any" then
        notify("Error", "All filters are already defined by default!", 6)
        return
    end
    pending.Ordem, pending.Data, pending.Duracao = "relevance", "any", "any"
    filters.Ordem, filters.Data, filters.Duracao = "relevance", "any", "any"
    refreshTexts()
    notify("Success", "All applied filters have been removed!", 5)
    if lastQuery ~= "" then
        filterFrame.Visible = false
        setPage(1, true)
        runSearch(lastQuery)
    end
end)

-- ===== paginacao =====
local pageButtons = {}
for i = 1, 10 do
    local b = new("TextButton", { Name = tostring(i), Size = UDim2.new(0, 21, 0, 21),
        Position = UDim2.new(0, 3 + (i - 1) * 28, 0, 3), BackgroundColor3 = DARK, Text = tostring(i),
        TextColor3 = WHITE, Font = Enum.Font.SourceSansBold, TextScaled = true, AutoButtonColor = false }, pageScroll)
    Corner(b, 20)
    Stroke(b, 50, 50, 50, 1)
    pageButtons[i] = b
    b.MouseButton1Click:Connect(function()
        if i == filters.Pagina then return end
        if lastQuery == "" then notify("Error", "You cannot change pages at the moment", 5) return end
        setPage(i, true)
        runSearch(lastQuery)
    end)
end

function setPage(n, silent)
    filters.Pagina = n
    resultsScroll.CanvasPosition = Vector2.new(0, 0)
    for i, b in ipairs(pageButtons) do
        local on = (i == n)
        b.BackgroundColor3 = on and Color3.fromRGB(139, 0, 0) or DARK
        Stroke(b, on and 255 or 50, on and 0 or 50, on and 0 or 50, 1)
    end
end
setPage(1, true)

end


do -- ymp2_08_traducao.lua
-- YouTube Music Player - PARTE 8: traducao
-- Tabela original de textos (ingles) + traducao automatica pelo Google Translate
-- Roda DEPOIS de toda a UI estar criada e ANTES da parte 8 (init)

TraducaoEN = {
    Sucesso = "Success", Erro = "Error", Imcompativel = "Your executor does not have support",
    Navegacao = "Navigation", Player = "Media Player", Add = "Add New", Equalizador = "Audio adjustment",
    Welcome = "Welcome", Dev = "Creator", Hey = "Hey you!", Play = "Play a song for me",
    Volume = "Volume", Freque = "Sound frequencies", Efeitos = "Sound effects", Graves = "Bass",
    Medios = "Mids", Agudos = "Treble", Nenhum = "None", Todos = "All", Musicas = "Musics",
    Favoritos = "Favorites", Favoritado = "Added to favorites", Desfavoritado = "Removed from favorites",
    Excluido = "Content deleted", Vazio = "Empty", VazioTexto = "There is nothing in this category at the moment",
    Search = "Search", Pesquisar = "Search for a YouTube title or link",
    Pesquisar2 = "Search for a YouTube title or link, or a Roblox ID",
    PesquiseTitle = "Start a search", PesquiseText = "We'll do our best to find your video or music",
    PesquiseTextPL = "We'll search through your entire playlist", SemResutadoTitle = "No results",
    SemResutadoText = "We checked everywhere possible, but we couldn't find any results for that search",
    SemResutadoTextPL = "We didn't find any results for that search in your playlist",
    LocalTitle = "Local Audios",
    LocalText = "There's nothing here yet, Add new audio files to the 'Local Audio' folder of the script",
    EscolhaFor = "Select the desired format", Musica = "Music", Cancelar = "Cancel", De = "By", In = "In",
    ErroCrackTitle = "Request denied", ErroCrackText = "It appears you do not have a valid Premium key",
    ErroTitle = "Something went wrong",
    ErroText = "There was an instability on our servers or in your internet connection, Please try again",
    Aguarde = "Please wait", Dados = "We are obtaining data from your file", MaisUmPauco = "Almost ready",
    Baixando = "We are downloading your file to add it to your playlist", Baixado = "Download complete!",
    Terminou = "Everything went well, and it's already been added to your playlist",
    Priv1 = "Download and play videos", Priv2 = "Advanced search", PP = "Premium Privilege",
    Key = "Enter the Premium key here", Link = "Get a free key", Robux = "Buy a key with Robux",
    KeyInvalida = "The key you provided is invalid or has expired!",
    KeyErro = "An error occurred while validating your key, Please try again in a few seconds",
    JaTemKey = "It seems to me that you already have a registered key", LinkCopiado = "Link copied!",
    Navegador = "Paste the link into your browser to get the key", TooMany = "Too many requests",
    RateLi = "You are making too many requests, Wait a few seconds and try again!",
    KeyError = "An error occurred in the key system, Please try again",
    OpcaoBloqueadaTitle = "Option blocked", OpcaoBloqueadaText = "Get a Premium key to use this!",
    NenhumaMidia = "No valid tracks found in your playlist's current category!", PlayMode = "Playback mode",
    Auto = "Auto-skip: The next track from the current category in your playlist will be selected automatically",
    Repetir = "Repeat: The current track you are listening to will be repeated on a loop",
    Random = "Random: The system will randomly select a track from the current category of your playlist",
    PlayModeRepetir = "No valid tracks found in your playlist's current category, Repeating...",
    DownloadFazendo = "Wait for the system to finish loading the images", RecursoTi = "Resource unavailable",
    RecursoTe = "The main equalizer options are not compatible with video",
    RsetadoEqua = "All the changes you made to the equalizer have been removed!",
    NaoPodePagina = "You cannot change pages at the moment", NaoPodeFiltro = "Do a search before applying filters!",
    Processando = "Processing...", Filter = "Search filters", Order = "Order:", UploaDate = "Upload Date:",
    Duration = "Duration:", AplicarF = "Apply filters", RemoverF = "Remove filters", Relevance = "Relevance",
    View = "Most viewed", Any = "Any", Hours = "Last hours", Today = "Today", Week = "This week",
    Month = "This month", Year = "This year", Short = "Short(less than 4 minutes)",
    Long = "Long(more than 20 minutes)", Medium = "Medium(4 to 20 minutes)",
    JaTemRoblox = "You already have this Roblox ID in your playlist!",
    JaTemMusica = "You already have this song in your playlist!",
    JaTemVideo = "You already have this video in your playlist!",
    FiltrosRemovidos = "All applied filters have been removed!",
    FiltrosJaPadrao = "All filters are already defined by default!",
    Privado = "This audio has been set to private or deleted, It cannot be played",
    VocePremium = "Validated Key", Keyless = "Global Chat keyless",
    KeylessOn = "Keyless mode is enabled, Global chat is now unlocked!",
    KeylessOff = "Keyless mode has been disabled, Global Chat is blocked!",
    Respeito = "NoRules", RegrasTi = "Chat Rules",
    Regras = "Don't it please: insults, racism, inappropriate or malicious content, spam, suspicious links",
    Sistema = "System", EnvieGc = "Write something...", CoCreator = "Co-Creator", CoCreatorYou = "You",
    ThxTitle = "Hope you're having a good day!", ThxText = "Have a great day, %s!",
    GifTitle = "GIF", GifSearchPlaceholder = "Search GIF (cat, hello, lol...)", GifSearchBtn = "Search",
    GifLinkPlaceholder = "Or paste a direct image link...", GifSendBtn = "Send", GifLoading = "Loading...",
    GifBadLink = "Link rejected: only direct image links (.gif/.png/.jpg) from trusted hosts are allowed",
    GifOffline = "GIF search is unavailable right now, try later",
    GifNoSupport = "Your executor cannot show images: it needs writefile and getcustomasset",
    GifSent = "GIF sent!", GifFound = "Found %d GIFs, loading...", GifShownOk = "Showing %d of %d GIFs",
    GifProgresso = "Loading %d of %d...", GifMore = "More", GifNoMore = "That is all for this search",
    GifImgFailHint = "Picture did not load. Tap to copy the link:",
    GcKey = "Connecting to Global Chat...",
    GcBan = "You have been banned from Global Chat, You can appeal on Discord using your ID:",
    GcUnban = "You have been unbanned from global chat, Behave yourself to avoid being banned again!",
    Banido = "You have been banned", Desbanido = "You have been unbanned",
    ExploitIcomGC = "Your executor does not support Global Chat!", TraducaoSystem = "Translation",
    TraduOn = "The Global Chat translation system has been enabled",
    TraduOff = "The Global Chat translation system has been disabled", TextoCopiado = "Copied message",
    Mutado = "Sounds Removed", Desmutado = "Sounds Restored",
    SobreMute = "All game sounds have been removed", SobreUnmute = "All the game sounds have been restored",
    AvisoReport1 = "Report Notice \u{2014} You are about to report the user",
    AvisoReport2 = "on Global Chat, Are you sure you want to continue? False reports that do not involve an actual rule violation may result in a ban.",
    ReportSucesso = "Report sent!",
    ReportSucesso2 = "Your report has been submitted to our staff team, We will review it and take the necessary actions",
    MotivoReport = "Enter the reason for the report here", ReportErro = "Report Error",
    ReportErro1 = "For security reasons, you must have a valid Premium key to submit reports",
    ReportErro2 = "The reported message could not be found, Are you attempting to submit a false report?",
    ReportErro3 = "An error occurred while processing the report, Please try again",
    ReportErro4 = "You can only submit new reports every 2 minutes",
    ReportErro5 = "Are you seriously trying to report yourself?",
    ReportErro6 = "You have already reported this message",
    ReportErro7 = "This message has already been reported by another user",
    ReportErro8 = "You are banned and cannot submit reports", ReportErro10 = "Write a reason in your report!",
    ReportErro11 = "The reason must be a minimum of 10 characters and a maximum of 200 characters",
    Aviso = "Warning", FecharAviso = "Close warn", MsgMod = "Message from the moderator:",
    Tutorial = "The link has been copied successfully \u{2014} Paste it into your browser for instructions on how to resolve download errors",
    Tentando = "Trying Again", TentandoTexto = "We will try downloading again",
    GCmudo = "Global Chat muted", GCmudoTexto = "New messages will not be notified via the floating button",
    GCunmudo = "Global Chat unmuted", GCunmudoTexto = "You will be notified of each new message",
    MidiaErro = "Error loading media", MidiaErroMsg = "Could not load: Unsupported executor or corrupted file",
}

Traducao = {}
for k, v in pairs(TraducaoEN) do Traducao[k] = v end

local enToLocal = {}
local langCode = (locale or "en-us"):sub(1, 2)

-- Traduz texto avulso (usado pelo notify e pelo chat)
function T(text)
    return enToLocal[text] or text
end

-- Traducao de uma mensagem do chat (botao T do chat)
function TraduzirMsg(msg)
    local ok, result = pcall(function()
        local res = game:HttpGet("https://translate.googleapis.com/translate_a/single?client=gtx&sl=auto&tl="
            .. langCode .. "&dt=t&q=" .. HttpService:UrlEncode(msg))
        local data = HttpService:JSONDecode(res)
        if data and data[1] then
            if data[2] == langCode then return msg end
            local parts = {}
            for _, seg in ipairs(data[1]) do table.insert(parts, seg[1] or "") end
            return table.concat(parts):match("^%s*(.-)%s*$")
        end
        return msg
    end)
    return ok and result or msg
end

local function escapePattern(s) return (s:gsub("[%^%$%(%)%%%.%[%]%*%+%-%?]", "%%%0")) end

-- Troca os textos em ingles ja desenhados na UI pelos traduzidos
local function applyToGui(root, pairsList)
    for _, obj in ipairs(root:GetDescendants()) do
        if obj:IsA("TextLabel") or obj:IsA("TextButton") or obj:IsA("TextBox") then
            local txt, ph = obj.Text, obj.PlaceholderText
            for _, p in ipairs(pairsList) do
                local pat = escapePattern(p[1])
                if txt ~= "" and txt:find(p[1], 1, true) then txt = txt:gsub(pat, function() return p[2] end) end
                if obj:IsA("TextBox") and ph ~= "" and ph:find(p[1], 1, true) then
                    ph = ph:gsub(pat, function() return p[2] end)
                end
            end
            if txt ~= obj.Text then obj.Text = txt end
            if obj:IsA("TextBox") and ph ~= obj.PlaceholderText then obj.PlaceholderText = ph end
        end
    end
end

task.spawn(function()
    if locale == "en-us" or langCode == "en" then return end
    local keys, values = {}, {}
    for k, v in pairs(TraducaoEN) do keys[#keys + 1] = k values[#values + 1] = v end
    local joined = table.concat(values, " || ")
    local ok, res = pcall(function()
        return game:HttpGet("https://translate.googleapis.com/translate_a/single?client=gtx&sl=auto&tl="
            .. langCode .. "&dt=t&q=" .. HttpService:UrlEncode(joined))
    end)
    if not ok or not res then return end
    local okJ, data = pcall(HttpService.JSONDecode, HttpService, res)
    if not okJ or not data or not data[1] then return end
    local out = ""
    for _, seg in ipairs(data[1]) do out ..= (seg[1] or "") end
    local parts = out:split("||")
    local list = {}
    for i = 1, #keys do
        local p = parts[i]
        if p then
            local tr = p:match("^%s*(.-)%s*$")
            Traducao[keys[i]] = tr
            enToLocal[values[i]] = tr
            if #values[i] >= 3 and tr ~= values[i] then list[#list + 1] = { values[i], tr } end
        end
    end
    -- frases mais longas primeiro, pra nao trocar pedaco de frase maior
    table.sort(list, function(a, b) return #a[1] > #b[1] end)
    applyToGui(screenGui, list)
end)

end


do -- ymp2_09_main.lua
-- YouTube Music Player - PARTE 9: liga tudo e inicia
-- ORDEM PRA JUNTAR NUM ARQUIVO SO: 01, 02, 03, 04, 05, 06, 07, 08, 09

-- ===== trocar de tela =====
currentScreen = 1
function showScreen(i)
    if i == currentScreen then return end
    currentScreen = i
    for idx, s in ipairs(screens) do s.Visible = (idx == i) end
    pcall(playUiSound, "102702078778790")
    for idx, b in ipairs(navButtons) do
        local on = (idx == i)
        b.BackgroundColor3 = on and Color3.fromRGB(139, 0, 0) or DARK
        Stroke(b, on and 255 or 50, on and 0 or 50, on and 0 or 50, 2)
        local icon = b:FindFirstChildWhichIsA("ImageLabel")
        if icon then Stroke(icon, on and 255 or 50, on and 0 or 50, on and 0 or 50, 2) end
    end
end
for i, b in ipairs(navButtons) do
    b.MouseButton1Click:Connect(function() showScreen(i) end)
end

-- ===== abrir / fechar a janela =====
closeButton.MouseButton1Click:Connect(function()
    mainFrame.Visible = false
    task.wait(0.2)
    toggleButton.Visible = true
end)
toggleButton.MouseButton1Click:Connect(function()
    if toggleButton:GetAttribute("Blocked") then return end
    if toggleButton:GetAttribute("Moved") then toggleButton:SetAttribute("Moved", false) return end
    toggleButton.Visible = false
    mainFrame.Visible = true
    pcall(playUiSound, "122954374321453")
end)

-- abrir o menu do Roblox fecha a janela (se nao for o carregamento inicial)
game:GetService("GuiService").MenuOpened:Connect(function()
    if splashOn or not mainFrame.Visible then return end
    mainFrame.Visible = false
    toggleButton.Visible = true
end)

-- ===== mutar os sons do jogo =====
local muted, savedVolumes, muteConn = false, {}, nil
local function setGlobalMute(on)
    pcall(function()
        if on then
            if muted then return end
            muted = true
            local function mute(s)
                pcall(function()
                    if not s:IsA("Sound") or s == mainSound or s == uiSound then return end
                    if savedVolumes[s] == nil then savedVolumes[s] = s.Volume end
                    s.Volume = 0
                end)
            end
            for _, d in ipairs(game:GetDescendants()) do mute(d) end
            muteConn = game.DescendantAdded:Connect(function(d) if muted then mute(d) end end)
        else
            if not muted then return end
            muted = false
            if muteConn then muteConn:Disconnect() muteConn = nil end
            for s, v in pairs(savedVolumes) do
                pcall(function() if s and s.Parent and s ~= mainSound then s.Volume = v end end)
            end
            table.clear(savedVolumes)
        end
    end)
end
UT.musicUnmute = function() setGlobalMute(false) end
muteButton.MouseButton1Click:Connect(function()
    if muteButton.Image == "rbxassetid://109518972658686" then
        muteButton.Image = "rbxassetid://139303337799549"
        notify("Sounds Removed", "All game sounds have been removed", 5)
        setGlobalMute(true)
    else
        muteButton.Image = "rbxassetid://109518972658686"
        notify("Sounds Restored", "All the game sounds have been restored", 5)
        setGlobalMute(false)
    end
end)

-- ===== reset do equalizador =====
resetEqButton.MouseButton1Click:Connect(function()
    SetVolume(1)
    SetPitch(1)
    SelectEffectButton(effectButtons.Nenhum)
    notify("Success", "All the changes you made to the equalizer have been removed!", 5)
end)

-- ===== escala da janela conforme o tamanho da tela =====
local uiScale = mainFrame:FindFirstChildOfClass("UIScale") or Instance.new("UIScale", mainFrame)
local function resize()
    local vp = camera.ViewportSize
    uiScale.Scale = math.min(vp.X * 0.8 / 587, vp.Y * 0.8 / 300, 1)
    mainFrame.Position = UDim2.new(0.5, 0, 0.5, 0)
    toggleButton.AnchorPoint = Vector2.new(0.5, 0)
    toggleButton.Position = UDim2.new(0.5, 0, 0, 20)
    resizeMiniPlayer()
end
camera:GetPropertyChangedSignal("ViewportSize"):Connect(resize)
resize()

-- ===== erro de midia (arquivo invalido) aparece no console do Roblox =====
LogService.MessageOut:Connect(function(msg)
    if type(msg) ~= "string" then return end
    local s = msg:lower():gsub("%s+", "")
    if s:match("^failedtoloadrbxasset://.+%.mp3$") or s:match("^failedtoloadrbxasset://.+%.webm$") then
        notify("Error loading media", "Could not load: Unsupported executor or corrupted file", 10)
    end
end)

-- ===== inicio =====
UpdatePlaylist()
local lp = Players.LocalPlayer
local shown = (lp.DisplayName ~= "" and lp.DisplayName) or lp.Name
notify("Hope you're having a good day!", string.format("Have a great day, %s!", tostring(shown)), 15, "93360393539898")
toggleSplash()
task.wait(0.5)
mainFrame.Visible = true

end

end -- carregarYmp

function UT.openMusic()
    -- ja carregado: so mostra a janela de novo
    if getgenv().YMP and UT.musicGui and UT.musicGui.Parent then
        if mainFrame and toggleButton then
            mainFrame.Visible = true
            toggleButton.Visible = false
        end
        return
    end
    notify("Música carregando...")
    getgenv().YMP = false -- libera caso uma tentativa anterior tenha travado
    local ok, err = pcall(carregarYmp)
    if not ok then
        getgenv().YMP = false
        pcall(function() if UT.musicGui then UT.musicGui:Destroy() end end)
        UT.musicGui = nil
        notify("[MUSIC] Erro: " .. tostring(err):sub(1, 90))
        warn("[MUSIC] " .. tostring(err))
    end
end

function UT.musicStop()
    pcall(function() if UT.musicUnmute then UT.musicUnmute() end end)
    pcall(function() if mainSound then mainSound:Stop() mainSound:Destroy() end end)
    pcall(function() if UT.musicUiSound then UT.musicUiSound:Destroy() end end)
    pcall(function() if UT.musicGui then UT.musicGui:Destroy() end end)
    pcall(function() local n = game:GetService("CoreGui"):FindFirstChild("YmpNotif") if n then n:Destroy() end end)
    UT.musicGui, UT.musicUiSound, UT.musicUnmute = nil, nil, nil
    getgenv().YMP = false
end

-- o killgui ja chama UT.cleanup: agora ele tambem fecha o player
do
    local oldCleanup = UT.cleanup
    UT.cleanup = function()
        pcall(oldCleanup)
        pcall(UT.musicStop)
    end
end
end -- bloco do music player

-- ====================
-- TRATADOR DE COMANDOS
-- ====================
local prefix = ";"

function handleCommand(msg)
    if guiKilled then return end
    if msg:sub(1, 1) ~= prefix then return end
    local args = {}
    for w in msg:sub(2):gmatch("%S+") do table.insert(args, w) end
    if #args == 0 then return end
    local cmd = args[1]:lower()

    if cmd == "fly" then
        local s = tonumber(args[2])
        if s and s > 0 then flySpeed = s end
        if not flying then startFlying() end
        showFlyPanel()
        notify("[FLY ON] velocidade: " .. flySpeed)

    elseif cmd == "unfly" then
        stopFlying()
        if flyPanel then
            flyPanel:Destroy()
            flyPanel = nil
            for _, c in pairs(flyPanelRGBConns) do c:Disconnect() end
            flyPanelRGBConns = {}
        end
        notify("[FLY OFF]")

    elseif cmd == "vfly" then
        local s = tonumber(args[2])
        if s and s > 0 then vflySpeed = s end
        startVFly()

    elseif cmd == "unvfly" then
        stopVFly()

    elseif cmd == "speed" or cmd == "ws" then
        local s = tonumber(args[2])
        if s and player.Character and player.Character:FindFirstChild("Humanoid") then
            player.Character.Humanoid.WalkSpeed = s
            savedSpeed = s
            notify("[SPEED] " .. s .. (persistEnabled and " (persistência ativada)" or ""))
        end

    elseif cmd == "jp" or cmd == "jumppower" then
        local j = tonumber(args[2])
        if j and player.Character and player.Character:FindFirstChild("Humanoid") then
            player.Character.Humanoid.JumpPower = j
            savedJump = j
            notify("[JUMP] " .. j .. (persistEnabled and " (persistência ativada)" or ""))
        end

    elseif cmd == "persist" then
        persistEnabled = true
        notify("[PERSIST ON]")
    elseif cmd == "unpersist" then
        persistEnabled = false
        notify("[PERSIST OFF]")

    elseif cmd == "sit" then
        if player.Character and player.Character:FindFirstChild("Humanoid") then
            player.Character.Humanoid.Sit = true
            notify("[SENTOU]")
        end
    elseif cmd == "unsit" then
        if player.Character and player.Character:FindFirstChild("Humanoid") then
            player.Character.Humanoid.Sit = false
            notify("[LEVANTOU]")
        end

    elseif cmd == "spin" then
        local s = tonumber(args[2])
        if s then
            spinSpeed = s
            updateSpinSpeed()
        end
        if not spinning then
            startSpin()
            notify("[SPIN ON] velocidade: " .. spinSpeed)
        else
            notify("[SPIN] velocidade: " .. spinSpeed)
        end
    elseif cmd == "unspin" then
        stopSpin()
        notify("[SPIN OFF]")

    elseif cmd == "noclip" then
        enableNoclip()
        notify("[NOCLIP ON]")
    elseif cmd == "clip" then
        disableNoclip()
        notify("[NOCLIP OFF]")

    elseif cmd == "to" then
        if args[2] then
            local n = tpTo(args[2])
            notify(n and ("[TP] " .. n) or "[TP] Jogador não encontrado")
        end

    elseif cmd == "tptool" then
        tpTool()
        notify("[TP TOOL]")

    elseif cmd == "view" then
        if args[2] then
            local n = viewPlayer(args[2])
            notify(n and ("[VIEW] " .. n) or "[VIEW] Jogador não encontrado")
        end
    elseif cmd == "unview" then
        unview()
        notify("[UNVIEW]")

    elseif cmd == "esp" then
        enableESP()
        notify("[ESP ON]")
    elseif cmd == "unesp" then
        disableESP()
        notify("[ESP OFF]")

    elseif cmd == "zzfe" then
        zzfeEnabled = true
        enableZzFE()
        notify("[ZzFE ON] tag: " .. zzfeTag)
    elseif cmd == "unzzfe" then
        zzfeEnabled = false
        disableZzFE()
        notify("[ZzFE OFF]")

    elseif cmd == "tag" then
        local t = msg:sub(#prefix + #cmd + 2)
        if t and #t > 0 then
            zzfeTag = t
            if zzfeEnabled then
                local char = player.Character
                if char then
                    local head = char:FindFirstChild("Head")
                    if head and head:FindFirstChild("ZzFE_Admin") then
                        local lbl = head.ZzFE_Admin:FindFirstChildOfClass("TextLabel")
                        if lbl then lbl.Text = zzfeTag end
                    end
                end
            end
            notify("[TAG] " .. zzfeTag)
        else
            notify("[TAG] Atual: " .. zzfeTag)
        end

    elseif cmd == "music" then
        UT.openMusic()

    elseif cmd == "exe" then
        notify("[EXE] Carregando...")
        loadstring(game:HttpGet("https://rawscripts.net/raw/Universal-Script-FE-R15-Sonic-exe-63788"))()

    elseif cmd == "rj" or cmd == "rejoin" then
        notify("[REJOIN] Reconectando...")
        rejoin()

    elseif cmd == "exit" then
        player:Kick("Sessão encerrada pelo script.")

    elseif cmd == "antisit" then
        enableAntisit()
        notify("[ANTISIT ON]")
    elseif cmd == "normalsit" then
        disableAntisit()
        notify("[ANTISIT OFF]")

    elseif cmd == "cmdbar" or cmd == "commandbar" then
        openCmdBar()

    elseif cmd == "killgui" then
        killGui()

    elseif cmd == "emotes" then
        if EH_gui and EH_mainFrame then
            EH_gui:Destroy()
            EH_gui = nil
            EH_mainFrame = nil
            notify("[EMOTES] Fechado")
        else
            EH_buildGui()
            notify("[EMOTES] Aberto")
        end

    elseif cmd == "infjump" then
        UT.infjumpOn()
        notify("[INFJUMP ON]")
    elseif cmd == "uninfjump" then
        UT.infjumpOff()
        notify("[INFJUMP OFF]")

    elseif cmd == "fov" then
        local n = tonumber(args[2])
        if n then
            n = math.clamp(n, 1, 120)
            UT.setFov(n)
            notify("[FOV] " .. n)
        else
            UT.resetFov()
            notify("[FOV] Restaurado")
        end

    elseif cmd == "gravity" then
        local n = tonumber(args[2])
        if n then
            UT.setGravity(math.max(n, 0))
            notify("[GRAVITY] " .. n)
        else
            UT.resetGravity()
            notify("[GRAVITY] Restaurada")
        end
    elseif cmd == "ungravity" then
        UT.resetGravity()
        notify("[GRAVITY] Restaurada")

    elseif cmd == "fullbright" then
        UT.fullbrightOn()
        notify("[FULLBRIGHT ON]")
    elseif cmd == "unfullbright" then
        UT.fullbrightOff()
        notify("[FULLBRIGHT OFF]")

    elseif cmd == "antiafk" then
        UT.antiAfkOn()
        notify("[ANTIAFK ON]")
    elseif cmd == "unantiafk" then
        UT.antiAfkOff()
        notify("[ANTIAFK OFF]")

    elseif cmd == "freecam" then
        local s = tonumber(args[2])
        UT.freecamOn(s)
        if UT.fc then
            notify("[FREECAM ON] WASD + QE; botão direito para olhar")
        end
    elseif cmd == "unfreecam" then
        UT.freecamOff()
        notify("[FREECAM OFF]")

    elseif cmd == "reset" or cmd == "re" then
        UT.resetChar()

    elseif cmd == "emote" then
        local q = msg:sub(#prefix + #cmd + 2)
        q = q:gsub("^%s+", ""):gsub("%s+$", "")
        if q == "" then
            notify("[EMOTE] Uso: ;emote [nome, ID ou atalho 1-5]")
        elseif not EH_playByQuery(q) then
            notify("[EMOTE] Não encontrado")
        end
    elseif cmd == "autostop" then
        local a = (args[2] or ""):lower()
        if a == "on" then
            EH_autoStop = true
        elseif a == "off" then
            EH_autoStop = false
        else
            EH_autoStop = not EH_autoStop
        end
        EH_save()
        if EHUI.refreshToggles then EHUI.refreshToggles() end
        notify("[AUTOSTOP] " .. (EH_autoStop and "ON" or "OFF"))
    elseif cmd == "unemote" then
        EH_stopCurrent()
        notify("[EMOTE] Interrompido")

    elseif cmd == "syncemote" then
        local a = (args[2] or ""):lower()
        if a == "on" then
            EH_syncEnabled = true
        elseif a == "off" then
            EH_syncEnabled = false
        else
            EH_syncEnabled = not EH_syncEnabled
        end
        if EHUI.refreshSync then EHUI.refreshSync() end
        notify("[COPYEMOTE] Sincronização " .. (EH_syncEnabled and "ON" or "OFF"))

    elseif cmd == "followemote" then
        local a = (args[2] or ""):lower()
        if a == "on" then
            EHF.enabled = true
        elseif a == "off" then
            EHF.enabled = false
        else
            EHF.enabled = not EHF.enabled
        end
        if not EHF.enabled then EHF.clear() end
        EH_save()
        if EHUI.refreshFollow then EHUI.refreshFollow() end
        notify("[COPYEMOTE] Acompanhar " .. (EHF.enabled and "ON" or "OFF"))

    elseif cmd == "copyemote" then
        local q = msg:sub(#prefix + #cmd + 2)
        q = q:gsub("^%s+", ""):gsub("%s+$", "")
        if q == "" then
            notify("[COPYEMOTE] Uso: ;copyemote [jogador]")
        else
            EH_copyFrom(q)
        end

    elseif cmd == "auto" then
        GFX.setAuto()
        notify("[GFX] Automático  (" .. GFX.current() .. ")")

    elseif cmd == "gajust" then
        local n = tonumber(args[2])
        if n and n >= GFX.min and n <= GFX.max then
            GFX.setLevel(n)
            notify("[GFX] Nível " .. GFX.level .. "  (" .. GFX.current() .. ")")
        else
            notify("[GFX] Uso: ;gajust [1-10]  atual: " .. GFX.current())
        end

    elseif cmd == "cmds" or cmd == "help" then
        showCommandsPanel()
    end
end

-- =====================
-- TRATADOR DE CHAT
-- =====================
mainConns[#mainConns + 1] = player.Chatted:Connect(function(msg)
    handleCommand(msg)
end)

-- =====================
-- EVENTOS DO PERSONAGEM
-- =====================
mainConns[#mainConns + 1] = player.CharacterAdded:Connect(function(char)
    fixRagdoll(char)
    char:WaitForChild("Humanoid", 5)
    applyPersist(char)
    noclipOriginal = {}
    if noclipEnabled then wait(0.2); enableNoclip() end
    if zzfeEnabled   then wait(1);   enableZzFE()  end
end)

if player.Character then fixRagdoll(player.Character) end

-- =====================
-- INTRODUÇÃO
-- =====================
-- inicia painel OWNER se for king
pcall(function()
    if OwnerHub and OwnerHub.init then OwnerHub.init() end
end)

spawn(function()
    wait(1.5)
    game:GetService("StarterGui"):SetCore("SendNotification", {
        Title    = "Admin Hub OWNER",
        Text     = "Script carregado! Digite ;cmds. Painel OWNER ativo se você for king.",
        Duration = 6,
    })
    print("Admin Hub OWNER + ITZNPC - ativo!")
end)
