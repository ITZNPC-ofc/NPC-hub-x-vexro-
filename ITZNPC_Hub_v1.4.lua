-- ==============================================
--  ITZNPC_ofc Hub  v1.4
--  by @ITZNPC_ofc & Claude AI
-- ==============================================
--
--  PARTNERSHIP / PARCERIA
--  Vexro Emotes integration via ;emotes
--  Original Vexro Emotes by Zyrovell (Roblox: Oyuncu15q | Discord: _ege. / Egee)
--  Official site: https://vexroscripts.com.tr
--  This hub only loads the public Vexro script. All emote/catalog
--  features remain property of the original author.
--  Partnership arranged between @ITZNPC_ofc (Npc Hub) and Egee (Vexro).
-- ==============================================

local CoreGui      = game:GetService("CoreGui")
local Players      = game:GetService("Players")
local RunService   = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local TeleportService = game:GetService("TeleportService")
local Lighting     = game:GetService("Lighting")
local player       = Players.LocalPlayer

-- VARIAVEIS
local flySpeed, flying = 100, false
local bodyVelocity, bodyGyro, flightConnection
local espEnabled = false
local spinning, spinGyro, spinSpeed = false, nil, 50
local notifSlots = 0
local savedSpeed, savedJump, persistEnabled = 16, 50, false
local killed = false
local conns = {}
local function track(c)
conns[#conns + 1] = c
return c
end

-- GUI RAIZ
local screenGui = Instance.new("ScreenGui")
screenGui.Name            = "ITZNPCHub"
screenGui.Parent          = CoreGui
screenGui.ResetOnSpawn    = false
screenGui.ZIndexBehavior  = Enum.ZIndexBehavior.Sibling
screenGui.IgnoreGuiInset  = true

-- UTIL TWEEN
local function tw(obj, prop, to, t)
TweenService:Create(obj, TweenInfo.new(t, Enum.EasingStyle.Quad), {[prop]=to}):Play()
end

-- NOTIFICACOES COM FILA
local function notify(text)
spawn(function()
notifSlots = notifSlots + 1
local slot = notifSlots
local notif = Instance.new("Frame")
notif.Size                   = UDim2.new(0,320,0,50)
notif.Position               = UDim2.new(0.5,-160,0,20+(slot-1)*58)
notif.BackgroundColor3       = Color3.fromRGB(15,15,15)
notif.BackgroundTransparency = 1
notif.BorderSizePixel        = 0
notif.ZIndex                 = 200
notif.Parent                 = screenGui
Instance.new("UICorner", notif).CornerRadius = UDim.new(0,8)

local stroke = Instance.new("UIStroke", notif)  
    stroke.Color = Color3.fromRGB(255,255,255)  
    stroke.Thickness = 1.5  
    stroke.Transparency = 1  

    local lbl = Instance.new("TextLabel", notif)  
    lbl.Size             = UDim2.new(1,-16,1,0)  
    lbl.Position         = UDim2.new(0,8,0,0)  
    lbl.BackgroundTransparency = 1  
    lbl.Text             = text  
    lbl.TextColor3       = Color3.fromRGB(255,255,255)  
    lbl.Font             = Enum.Font.GothamBold  
    lbl.TextSize         = 14  
    lbl.TextXAlignment   = Enum.TextXAlignment.Left  
    lbl.TextTransparency = 1  
    lbl.TextWrapped      = true  
    lbl.ZIndex           = 201  

    tw(notif,  "BackgroundTransparency", 0.1, 0.3)  
    tw(lbl,    "TextTransparency",       0,   0.3)  
    tw(stroke, "Transparency",           0.5, 0.3)  

    wait(3)  

    tw(notif,  "BackgroundTransparency", 1, 0.3)  
    tw(lbl,    "TextTransparency",       1, 0.3)  
    tw(stroke, "Transparency",           1, 0.3)  

    wait(0.35)  

    if notif then notif:Destroy() end  
    notifSlots = math.max(0, notifSlots - 1)  
end)

end

-- ==============================================
--  INTRO TELA CHEIA
-- ==============================================
local function playIntro()
local ov = Instance.new("Frame")
ov.Name                   = "Intro"
ov.Size                   = UDim2.new(1, 0, 1, 0)
ov.Position               = UDim2.new(0, 0, 0, 0)
ov.BackgroundColor3       = Color3.fromRGB(0, 0, 0)
ov.BackgroundTransparency = 0
ov.BorderSizePixel        = 0
ov.ZIndex                 = 500
ov.Parent                 = screenGui

local function mkLbl(text, yOff, sz, col, bold)  
    local l = Instance.new("TextLabel", ov)  
    l.Size               = UDim2.new(1, 0, 0, sz + 16)  
    l.Position           = UDim2.new(0, 0, 0.5, yOff)  
    l.BackgroundTransparency = 1  
    l.Text               = text  
    l.TextColor3         = col or Color3.fromRGB(255, 255, 255)  
    l.Font               = bold and Enum.Font.GothamBold or Enum.Font.Gotham  
    l.TextSize           = sz  
    l.TextXAlignment     = Enum.TextXAlignment.Center  
    l.TextTransparency   = 1  
    l.TextWrapped        = true  
    l.ZIndex             = 501  
    return l  
end  

local title   = mkLbl("ITZNPC_ofc Hub", -70, 32, Color3.fromRGB(255, 255, 255), true)  
local version = mkLbl("v1.4", -22, 17, Color3.fromRGB(180, 180, 180), false)  
local creds   = mkLbl("by @ITZNPC_ofc  &  Claude AI", 8, 15, Color3.fromRGB(200, 200, 200), false)  
local divider = mkLbl("- - - - - - - - - - - - - - - - - - - - - - - - - - -", 44, 11, Color3.fromRGB(55, 55, 55), false)  
local hint    = mkLbl("Use  ;info  ou  ;credits  para saber sobre os fundadores,use ;cmds para abrir uma aba de comandos!", 68, 13, Color3.fromRGB(120, 120, 120), false)  

spawn(function()  
    local function fi(l, d)  
        wait(d)  
        tw(l, "TextTransparency", 0, 0.75)  
    end  

    fi(title,   0.2)  
    fi(version, 0.8)  
    fi(creds,   1.2)  
    fi(divider, 1.6)  
    fi(hint,    2.0)  

    wait(4.8)  

    for _, l in ipairs({title, version, creds, hint, divider}) do  
        tw(l, "TextTransparency", 1, 0.6)  
    end  

    wait(0.55)  
    tw(ov, "BackgroundTransparency", 1, 0.9)  
    wait(1.0)  
    ov:Destroy()  
end)

end

-- ==============================================
--  PAINEL DE CREDITOS PT/EN
-- ==============================================
local creditsLang = "PT"

local creditsData = {
PT = {
title    = "[ITZNPC_ofc Hub]",
founders = "Fundadores",
dev1     = "@ITZNPC_ofc  -  Criador, conceito & testes",
dev2     = "Claude AI  -  Engenharia & desenvolvimento do codigo",
partner  = "Parceria Emotes",
partner1 = "Zyrovell / Egee  -  Vexro Emotes (comando ;emotes)",
partner2 = "Discord: _ege.  |  Site: vexroscripts.com.tr",
version  = "Versao: 1.4   |   Jogo principal: Brookhaven RP",
body = {
"Este projeto foi desenvolvido com o objetivo de criar",
"uma solucao completa e funcional para dispositivos",
"moveis dentro do Roblox, algo que ate entao nao",
"existia com qualidade satisfatoria.",
"",
"O desenvolvimento partiu da iniciativa de @ITZNPC_ofc,",
"que identificou as limitacoes das ferramentas disponiveis",
"e decidiu construir uma alternativa propria. O processo",
"envolveu estudo aprofundado de Lua, analise de sistemas",
"como FilteringEnabled, RemoteEvents e mecanicas internas",
"do Brookhaven RP.",
"",
"A parceria com a Claude AI foi essencial para estruturar",
"o codigo, solucionar falhas tecnicas complexas e transformar",
"conceitos em funcionalidades estaveis e otimizadas.",
"",
"Este hub representa mais do que um exploit. E o",
"resultado de dedicacao, aprendizado continuo e a prova",
"de que qualquer entusiasta de Roblox e capaz de",
"desenvolver suas proprias ferramentas com esforco e metodo.",
"",
"PARCERIA: O comando ;emotes carrega o Vexro Emotes,",
"criado por Zyrovell (Egee). Os creditos do sistema de",
"emotes pertencem integralmente ao autor original.",
},
btnSwitch = "EN  English",
},

EN = {  
    title    = "[ ITZNPC_ofc Hub ]",  
    founders = "Founders",  
    dev1     = "@ITZNPC_ofc  -  Creator, concept & testing",  
    dev2     = "Claude AI  -  Code engineering & development",  
    partner  = "Emotes Partnership",  
    partner1 = "Zyrovell / Egee  -  Vexro Emotes (;emotes command)",  
    partner2 = "Discord: _ege.  |  Site: vexroscripts.com.tr",  
    version  = "Version: 1.4   |   Primary game: Brookhaven RP",  
    body = {  
        "This project was developed with the goal of creating a",  
        "complete and functional solution for mobile devices",  
        "within Roblox, something that until now lacked",  
        "satisfactory quality.",  
        "",  
        "Development was initiated by @ITZNPC_ofc, who identified",  
        "the limitations of available tools and decided to build",  
        "a proper alternative. The process involved in-depth study",  
        "of Lua, analysis of systems such as FilteringEnabled,",  
        "RemoteEvents, and internal mechanics of Brookhaven RP.",  
        "",  
        "The partnership with Claude AI was essential in structuring",  
        "the codebase, resolving complex technical issues, and",  
        "transforming concepts into stable, optimized features.",  
        "",  
        "This hub represents more than an exploit. It is the",  
        "result of dedication, continuous learning, and proof that",  
        "any Roblox enthusiast is capable of developing their own",  
        "tools with effort and method.",  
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
panel.Name="CreditsPanel"  
panel.Size=UDim2.new(0,390,0,550)  
panel.Position=UDim2.new(0.5,-195,0.5,-275)  
panel.BackgroundColor3=Color3.fromRGB(10,10,10)  
panel.BorderSizePixel=0  
panel.ZIndex=300  
panel.Parent=screenGui  

Instance.new("UICorner",panel).CornerRadius=UDim.new(0,12)  

local ps=Instance.new("UIStroke",panel)  
ps.Color=Color3.fromRGB(255,255,255)  
ps.Thickness=2  
ps.Transparency=0.5  

local header=Instance.new("Frame",panel)  
header.Size=UDim2.new(1,0,0,44)  
header.BackgroundColor3=Color3.fromRGB(18,18,18)  
header.BorderSizePixel=0  
header.ZIndex=301  

Instance.new("UICorner",header).CornerRadius=UDim.new(0,12)  

local titleLbl=Instance.new("TextLabel",header)  
titleLbl.Size=UDim2.new(0.55,0,1,0)  
titleLbl.Position=UDim2.new(0.04,0,0,0)  
titleLbl.BackgroundTransparency=1  
titleLbl.Text="[ CREDITOS ]"  
titleLbl.TextColor3=Color3.fromRGB(255,255,255)  
titleLbl.Font=Enum.Font.GothamBold  
titleLbl.TextSize=15  
titleLbl.TextXAlignment=Enum.TextXAlignment.Left  
titleLbl.ZIndex=302  

local langBtn=Instance.new("TextButton",header)  
langBtn.Size=UDim2.new(0,95,0,28)  
langBtn.Position=UDim2.new(1,-132,0.5,-14)  
langBtn.BackgroundColor3=Color3.fromRGB(30,30,30)  
langBtn.Text=creditsData[creditsLang].btnSwitch  
langBtn.TextColor3=Color3.fromRGB(210,210,210)  
langBtn.Font=Enum.Font.GothamBold  
langBtn.TextSize=11  
langBtn.BorderSizePixel=0  
langBtn.ZIndex=302  

Instance.new("UICorner",langBtn).CornerRadius=UDim.new(0,6)  

local closeBtn=Instance.new("TextButton",header)  
closeBtn.Size=UDim2.new(0,28,0,28)  
closeBtn.Position=UDim2.new(1,-34,0.5,-14)  
closeBtn.BackgroundColor3=Color3.fromRGB(40,15,15)  
closeBtn.Text="X"  
closeBtn.TextColor3=Color3.fromRGB(255,80,80)  
closeBtn.Font=Enum.Font.GothamBold  
closeBtn.TextSize=14  
closeBtn.BorderSizePixel=0  
closeBtn.ZIndex=302  

Instance.new("UICorner",closeBtn).CornerRadius=UDim.new(0,6)  

closeBtn.MouseButton1Click:Connect(function()  
    panel:Destroy()  
end)  

local scroll=Instance.new("ScrollingFrame",panel)  
scroll.Size=UDim2.new(1,-16,1,-54)  
scroll.Position=UDim2.new(0,8,0,50)  
scroll.BackgroundTransparency=1  
scroll.BorderSizePixel=0  
scroll.ScrollBarThickness=5  
scroll.ScrollBarImageColor3=Color3.fromRGB(90,90,90)  
scroll.ZIndex=301  
scroll.CanvasSize=UDim2.new(0,0,0,0)  

local function rebuildContent(lang)  
    for _,c in ipairs(scroll:GetChildren()) do  
        if c:IsA("GuiObject") then  
            c:Destroy()  
        end  
    end  

    local d=creditsData[lang]  
    local y=10  

    local function addText(text,sz,col,bold)  
        local l=Instance.new("TextLabel",scroll)  
        l.Size=UDim2.new(1,-8,0,sz+10)  
        l.Position=UDim2.new(0,4,0,y)  
        l.BackgroundTransparency=1  
        l.Text=text  
        l.TextColor3=col  
        l.Font=bold and Enum.Font.GothamBold or Enum.Font.Gotham  
        l.TextSize=sz  
        l.TextXAlignment=Enum.TextXAlignment.Center  
        l.TextWrapped=true  
        l.ZIndex=302  
        y=y+sz+12  
    end  

    local function addSep()  
        local s=Instance.new("Frame",scroll)  
        s.Size=UDim2.new(0.88,0,0,1)  
        s.Position=UDim2.new(0.06,0,0,y)  
        s.BackgroundColor3=Color3.fromRGB(50,50,50)  
        s.BorderSizePixel=0  
        s.ZIndex=302  
        y=y+14  
    end  

    addText(d.title,17,Color3.fromRGB(255,255,255),true)  
    addSep()  

    for _,line in ipairs(d.body) do  
        if line=="" then  
            y=y+6  
        else  
            addText(line,12,Color3.fromRGB(185,185,185),false)  
        end  
    end  

    addSep()  
    addText(d.founders,14,Color3.fromRGB(255,215,60),true)  
    addText(d.dev1,12,Color3.fromRGB(210,210,210),false)  
    addText(d.dev2,12,Color3.fromRGB(210,210,210),false)  
    addSep()  
    addText(d.partner or "Parceria Emotes",14,Color3.fromRGB(255,215,60),true)  
    addText(d.partner1 or "",12,Color3.fromRGB(210,210,210),false)  
    addText(d.partner2 or "",12,Color3.fromRGB(210,210,210),false)  
    addSep()  
    addText(d.version,11,Color3.fromRGB(120,120,120),false)  

    scroll.CanvasSize=UDim2.new(0,0,0,y+20)  
end  

rebuildContent(creditsLang)  

langBtn.MouseButton1Click:Connect(function()  
    creditsLang=(creditsLang=="PT") and "EN" or "PT"  
    langBtn.Text=creditsData[creditsLang].btnSwitch  
    rebuildContent(creditsLang)  
end)  

local dragging,dragStart,startPos  

header.InputBegan:Connect(function(i)  
    if i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch then  
        dragging=true  
        dragStart=i.Position  
        startPos=panel.Position  
    end  
end)  

header.InputChanged:Connect(function(i)  
    if dragging and (i.UserInputType==Enum.UserInputType.MouseMovement or i.UserInputType==Enum.UserInputType.Touch) then  
        local d=i.Position-dragStart  
        panel.Position=UDim2.new(  
            startPos.X.Scale,  
            startPos.X.Offset+d.X,  
            startPos.Y.Scale,  
            startPos.Y.Offset+d.Y  
        )  
    end  
end)  

header.InputEnded:Connect(function(i)  
    if i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch then  
        dragging=false  
    end  
end)

end

-- ==============================================
--  ESP  (Nome + Distancia + Persistencia)
-- ==============================================
local espBillboards = {}

local function removeESP(p)
if espBillboards[p] then
pcall(function()
espBillboards[p]:Destroy()
end)
espBillboards[p]=nil
end

if p.Character then  
    local h=p.Character:FindFirstChild("ESP_H")  
    if h then h:Destroy() end  
end

end

local function createESP(p)
if p==player then return end
if not p.Character or not p.Character:FindFirstChild("HumanoidRootPart") then return end

removeESP(p)  

pcall(function()  
    local h=Instance.new("Highlight",p.Character)  
    h.Name="ESP_H"  
    h.Adornee=p.Character  
    h.FillColor=Color3.fromRGB(255,30,30)  
    h.OutlineColor=Color3.fromRGB(255,255,255)  
    h.FillTransparency=0.55  
    h.OutlineTransparency=0  
end)  

pcall(function()  
    local bb=Instance.new("BillboardGui",CoreGui)  
    bb.Name="ESP_BB"  
    bb.Adornee=p.Character.HumanoidRootPart  
    bb.Size=UDim2.new(0,130,0,46)  
    bb.StudsOffset=Vector3.new(0,3.4,0)  
    bb.AlwaysOnTop=true  
    bb.ResetOnSpawn=false  

    local nameLbl=Instance.new("TextLabel",bb)  
    nameLbl.Size=UDim2.new(1,0,0.52,0)  
    nameLbl.BackgroundTransparency=1  
    nameLbl.Text=p.DisplayName  
    nameLbl.TextColor3=Color3.fromRGB(255,255,255)  
    nameLbl.Font=Enum.Font.GothamBold  
    nameLbl.TextSize=14  
    nameLbl.TextStrokeTransparency=0.35  

    local distLbl=Instance.new("TextLabel",bb)  
    distLbl.Size=UDim2.new(1,0,0.48,0)  
    distLbl.Position=UDim2.new(0,0,0.52,0)  
    distLbl.BackgroundTransparency=1  
    distLbl.Text="-- m"  
    distLbl.TextColor3=Color3.fromRGB(200,200,200)  
    distLbl.Font=Enum.Font.Gotham  
    distLbl.TextSize=12  
    distLbl.TextStrokeTransparency=0.35  

    espBillboards[p]=bb  

    local espConn  
    espConn = RunService.RenderStepped:Connect(function()  
        if killed or not bb or not bb.Parent then  
            if espConn then espConn:Disconnect() end  
            return  
        end  
        if not espEnabled then return end  

        local mc=player.Character  
        local tc=p.Character  

        if mc and tc and mc:FindFirstChild("HumanoidRootPart") and tc:FindFirstChild("HumanoidRootPart") then  
            local dist=math.floor((mc.HumanoidRootPart.Position-tc.HumanoidRootPart.Position).Magnitude)  
            distLbl.Text=dist.." m"  

            if dist<20 then  
                distLbl.TextColor3=Color3.fromRGB(255,70,70)  
            elseif dist<60 then  
                distLbl.TextColor3=Color3.fromRGB(255,200,40)  
            else  
                distLbl.TextColor3=Color3.fromRGB(80,220,80)  
            end  
        end  
    end)  
end)

end

local function enableESP()
espEnabled=true
for _,p in pairs(Players:GetPlayers()) do
if p~=player then
createESP(p)
end
end
end

local function disableESP()
espEnabled=false
for _,p in pairs(Players:GetPlayers()) do
removeESP(p)
end
end

for _,p in pairs(Players:GetPlayers()) do
if p~=player then
track(p.CharacterAdded:Connect(function()
wait(0.5)
if espEnabled and not killed then
createESP(p)
end
end))
end
end

track(Players.PlayerAdded:Connect(function(p)
track(p.CharacterAdded:Connect(function()
wait(0.5)
if espEnabled and not killed then
createESP(p)
end
end))
end))

track(Players.PlayerRemoving:Connect(function(p)
removeESP(p)
end))

-- ==============================================
--  FLY
-- ==============================================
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
    if not flying or not char or not char:FindFirstChild("HumanoidRootPart") then  
        return  
    end  

    local h = char:FindFirstChildOfClass("Humanoid")  

    if h and not h.PlatformStand then  
        h.PlatformStand = true  
    end  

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
    if workspace.CurrentCamera.CFrame:VectorToObjectSpace(move).Z < 0 then  
        dir = -1  
    end  

    local tiltCF = CFrame.Angles(  
        math.rad(40) * factor * dir,  
        0,  
        0  
    )  

    local target = CFrame.new(  
        char.HumanoidRootPart.Position,  
        char.HumanoidRootPart.Position + cam  
    ) * tiltCF  

    bodyGyro.CFrame = bodyGyro.CFrame:Lerp(target, 0.3)  
end)

end

local function stopFlying()
if not flying then return end

flying = false  

local char = player.Character  

if flightConnection then  
    flightConnection:Disconnect()  
    flightConnection = nil  
end  

if bodyVelocity then  
    bodyVelocity:Destroy()  
    bodyVelocity = nil  
end  

if bodyGyro then  
    bodyGyro:Destroy()  
    bodyGyro = nil  
end  

if char then  
    local hum = char:FindFirstChildOfClass("Humanoid")  

    if hum then  
        hum.PlatformStand = false  
    end  
end

end

track(player.CharacterAdded:Connect(function()
if flying then
flying = false

if flightConnection then  
        flightConnection:Disconnect()  
        flightConnection = nil  
    end  

    bodyVelocity = nil  
    bodyGyro = nil  
end  

if spinning then  
    spinning = false  
    spinGyro = nil  
end

end))

-- ==============================================
--  TP / VIEW / SPIN
-- ==============================================
local function tpTo(name)
for _,p in pairs(Players:GetPlayers()) do
if p.Name:lower():find(name:lower()) and p~=player then
if p.Character and p.Character:FindFirstChild("HumanoidRootPart") then
if player.Character and player.Character:FindFirstChild("HumanoidRootPart") then
player.Character.HumanoidRootPart.CFrame =
p.Character.HumanoidRootPart.CFrame * CFrame.new(0,0,3)
return p.Name
end
end
end
end
end

local function tpTool()
if player.Backpack:FindFirstChild("TP Tool") or
(player.Character and player.Character:FindFirstChild("TP Tool")) then
notify("TP Tool ja existe!")
return
end

local tool=Instance.new("Tool",player.Backpack)  
tool.Name="TP Tool"  
tool.RequiresHandle=false  

tool.Activated:Connect(function()  
    local mouse=player:GetMouse()  

    if mouse.Target and player.Character and player.Character:FindFirstChild("HumanoidRootPart") then  
        player.Character.HumanoidRootPart.CFrame =  
            CFrame.new(mouse.Hit.Position + Vector3.new(0,3,0))  
    end  
end)

end

local function view(name)
for _,p in pairs(Players:GetPlayers()) do
if p.Name:lower():find(name:lower()) and p.Character and p.Character:FindFirstChild("Humanoid") then
workspace.CurrentCamera.CameraSubject=p.Character.Humanoid
return p.Name
end
end
end

local function unview()
if player.Character and player.Character:FindFirstChild("Humanoid") then
workspace.CurrentCamera.CameraSubject=player.Character.Humanoid
end
end

local function startSpin()
if spinning then return end

local char=player.Character  
if not char or not char:FindFirstChild("HumanoidRootPart") then return end  

spinning=true  

local hrp=char.HumanoidRootPart  

if hrp:FindFirstChild("SpinVelocity") then  
    hrp.SpinVelocity:Destroy()  
end  

spinGyro=Instance.new("BodyAngularVelocity",hrp)  
spinGyro.Name="SpinVelocity"  
spinGyro.AngularVelocity=Vector3.new(0,math.rad(spinSpeed)*60,0)  
spinGyro.MaxTorque=Vector3.new(0,math.huge,0)  
spinGyro.P=1e6

end

local function stopSpin()
if not spinning then return end

spinning=false  

if spinGyro then  
    spinGyro:Destroy()  
    spinGyro=nil  
end

end

local function updateSpinSpeed()
if spinning and spinGyro then
spinGyro.AngularVelocity=Vector3.new(0,math.rad(spinSpeed)*60,0)
end
end

-- ==============================================
--  NOCLIP
-- ==============================================
local noclipEnabled = false
local noclipConn = nil
local noclipOriginal = {}

local function enableNoclip()
if noclipConn then noclipConn:Disconnect(); noclipConn = nil end
noclipEnabled = true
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

-- ==============================================
--  ANTISIT
-- ==============================================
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
local char = player.Character
local hum = char and char:FindFirstChildOfClass("Humanoid")
if hum then
if state then
antisitApply(hum)
else
hum:SetStateEnabled(Enum.HumanoidStateType.Seated, true)
end
end
if state and not antisitCharConn then
antisitCharConn = player.CharacterAdded:Connect(function(c)
local h = c:WaitForChild("Humanoid", 10)
if h and antisitEnabled then antisitApply(h) end
end)
elseif not state and antisitCharConn then
antisitCharConn:Disconnect()
antisitCharConn = nil
end
end

-- ==============================================
--  INFJUMP / FOV / GRAVITY / FULLBRIGHT / ANTIAFK
-- ==============================================
local infjumpConn = nil
local function setInfjump(state)
if state then
if infjumpConn then return end
infjumpConn = UserInputService.JumpRequest:Connect(function()
local char = player.Character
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
if fbConn then fbConn:Disconnect(); fbConn = nil end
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
afkConn = player.Idled:Connect(function()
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

-- ==============================================
--  REJOIN / RESET
-- ==============================================
local function rejoin()
TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, player)
end

local function resetChar()
local char = player.Character
local hum = char and char:FindFirstChildOfClass("Humanoid")
if hum then
pcall(function() hum:ChangeState(Enum.HumanoidStateType.Dead) end)
end
end

-- ==============================================
--  FREECAM
-- ==============================================
local fc = nil

local function freecamOff()
if not fc then return end
local f = fc
fc = nil
if f.renderConn then f.renderConn:Disconnect() end
if f.inputConn then f.inputConn:Disconnect() end
local cam = workspace.CurrentCamera
local char = player.Character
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
local char = player.Character
local hrp = char and char:FindFirstChild("HumanoidRootPart")
local hum = char and char:FindFirstChildOfClass("Humanoid")
if not cam or not hrp or not hum then
notify("FREECAM: personagem nao encontrado")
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
    local c = player.Character  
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

-- ==============================================
--  RESPAWN (persist e noclip)
-- ==============================================
track(player.CharacterAdded:Connect(function(char)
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

-- ==============================================
--  PAINEL DE COMANDOS
-- ==============================================
local function showCommandsPanel()
if screenGui:FindFirstChild("CommandsPanel") then
screenGui.CommandsPanel:Destroy()
return
end

local panel=Instance.new("Frame",screenGui)  
panel.Name="CommandsPanel"  
panel.Size=UDim2.new(0,365,0,530)  
panel.Position=UDim2.new(0.5,-182,0.5,-265)  
panel.BackgroundColor3=Color3.fromRGB(10,10,10)  
panel.BorderSizePixel=0  
panel.ZIndex=150  

Instance.new("UICorner",panel).CornerRadius=UDim.new(0,12)  

local ps=Instance.new("UIStroke",panel)  
ps.Color=Color3.fromRGB(255,255,255)  
ps.Thickness=2  
ps.Transparency=0.5  

local header=Instance.new("Frame",panel)  
header.Size=UDim2.new(1,0,0,42)  
header.BackgroundColor3=Color3.fromRGB(18,18,18)  
header.BorderSizePixel=0  
header.ZIndex=151  

Instance.new("UICorner",header).CornerRadius=UDim.new(0,12)  

local titleLbl=Instance.new("TextLabel",header)  
titleLbl.Size=UDim2.new(0.8,0,1,0)  
titleLbl.Position=UDim2.new(0.04,0,0,0)  
titleLbl.BackgroundTransparency=1  
titleLbl.Text="[ COMANDOS ]"  
titleLbl.TextColor3=Color3.fromRGB(255,255,255)  
titleLbl.Font=Enum.Font.GothamBold  
titleLbl.TextSize=15  
titleLbl.TextXAlignment=Enum.TextXAlignment.Left  
titleLbl.ZIndex=152  

local closeBtn=Instance.new("TextButton",header)  
closeBtn.Size=UDim2.new(0,28,0,28)  
closeBtn.Position=UDim2.new(1,-34,0.5,-14)  
closeBtn.BackgroundColor3=Color3.fromRGB(40,15,15)  
closeBtn.Text="X"  
closeBtn.TextColor3=Color3.fromRGB(255,80,80)  
closeBtn.Font=Enum.Font.GothamBold  
closeBtn.TextSize=14  
closeBtn.BorderSizePixel=0  
closeBtn.ZIndex=152  

Instance.new("UICorner",closeBtn).CornerRadius=UDim.new(0,6)  

closeBtn.MouseButton1Click:Connect(function()  
    panel:Destroy()  
end)  

local scroll=Instance.new("ScrollingFrame",panel)  
scroll.Size=UDim2.new(1,-16,1,-54)  
scroll.Position=UDim2.new(0,8,0,50)  
scroll.BackgroundTransparency=1  
scroll.BorderSizePixel=0  
scroll.ScrollBarThickness=5  
scroll.ZIndex=151  
scroll.CanvasSize=UDim2.new(0,0,0,0)  

local cmds={  
    {cmd=";fly [vel]",       desc="Ativa o fly / ajusta a velocidade"},  
    {cmd=";unfly",           desc="Desativa o fly"},  
    {cmd=";speed [n]",       desc="Muda a velocidade de caminhar"},  
    {cmd=";jp [n]",          desc="Muda a altura do pulo"},  
    {cmd=";persist / ;unpersist", desc="Mantem speed e pulo ao respawnar"},  
    {cmd=";noclip / ;clip",  desc="Atravessar paredes"},  
    {cmd=";antisit / ;normalsit", desc="Impede sentar / volta ao normal"},  
    {cmd=";infjump / ;uninfjump", desc="Pulo infinito"},  
    {cmd=";fov [n]",         desc="Campo de visao (sem numero = reseta)"},  
    {cmd=";gravity [n]",     desc="Gravidade (sem numero = reseta)"},  
    {cmd=";fullbright / ;unfullbright", desc="Tira a escuridao do mapa"},  
    {cmd=";antiafk / ;unantiafk", desc="Evita desconexao por ficar parado"},  
    {cmd=";freecam [vel] / ;unfreecam", desc="Camera livre (WASD+QE ou analogico)"},  
    {cmd=";rejoin",          desc="Reentra neste servidor"},  
    {cmd=";reset",           desc="Reseta seu personagem"},  
    {cmd=";to [player]",     desc="Teleporta para um player"},  
    {cmd=";tptool",          desc="Ativa a ferramenta de TP por clique"},  
    {cmd=";view [player]",   desc="Ver a camera de um player"},  
    {cmd=";unview",          desc="Resetar a camera"},  
    {cmd=";esp",             desc="ESP: nome + distancia de todos"},  
    {cmd=";sit",             desc="Sentar / Levantar"},  
    {cmd=";spin [vel]",      desc="Giro livre / ajusta a velocidade"},  
    {cmd=";unspin",          desc="Parar de girar"},  
    {cmd=";credits / ;info", desc="Painel de creditos (PT / EN)"},  
    {cmd=";emotes",          desc="Vexro Emotes by Zyrovell/Egee (parceria)"},  
    {cmd=";killgui",         desc="Fecha o hub e desliga tudo"},  
    {cmd=";exit",            desc="Sair do jogo"},  
    {cmd=";cmds / ;help",    desc="Este painel de comandos"},  
}  

local yPos=5  

for _,c in ipairs(cmds) do  
    local frame=Instance.new("Frame",scroll)  
    frame.Size=UDim2.new(0.97,0,0,52)  
    frame.Position=UDim2.new(0.015,0,0,yPos)  
    frame.BackgroundColor3=Color3.fromRGB(20,20,20)  
    frame.BorderSizePixel=0  
    frame.ZIndex=152  

    Instance.new("UICorner",frame).CornerRadius=UDim.new(0,8)  

    local cl=Instance.new("TextLabel",frame)  
    cl.Size=UDim2.new(1,-10,0,22)  
    cl.Position=UDim2.new(0,8,0,5)  
    cl.BackgroundTransparency=1  
    cl.Text=c.cmd  
    cl.TextColor3=Color3.fromRGB(255,215,50)  
    cl.Font=Enum.Font.GothamBold  
    cl.TextSize=13  
    cl.TextXAlignment=Enum.TextXAlignment.Left  
    cl.ZIndex=153  

    local dl=Instance.new("TextLabel",frame)  
    dl.Size=UDim2.new(1,-10,0,18)  
    dl.Position=UDim2.new(0,8,0,28)  
    dl.BackgroundTransparency=1  
    dl.Text=c.desc  
    dl.TextColor3=Color3.fromRGB(165,165,165)  
    dl.Font=Enum.Font.Gotham  
    dl.TextSize=12  
    dl.TextXAlignment=Enum.TextXAlignment.Left  
    dl.ZIndex=153  

    yPos=yPos+57  
end  

scroll.CanvasSize=UDim2.new(0,0,0,yPos+10)  

local dragging,dragStart,startPos  

header.InputBegan:Connect(function(i)  
    if i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch then  
        dragging=true  
        dragStart=i.Position  
        startPos=panel.Position  
    end  
end)  

header.InputChanged:Connect(function(i)  
    if dragging and (i.UserInputType==Enum.UserInputType.MouseMovement or i.UserInputType==Enum.UserInputType.Touch) then  
        local d=i.Position-dragStart  

        panel.Position=UDim2.new(  
            startPos.X.Scale,  
            startPos.X.Offset+d.X,  
            startPos.Y.Scale,  
            startPos.Y.Offset+d.Y  
        )  
    end  
end)  

header.InputEnded:Connect(function(i)  
    if i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch then  
        dragging=false  
    end  
end)

end

-- ==============================================
--  KILLGUI
-- ==============================================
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
    local t = player.Backpack:FindFirstChild("TP Tool")  
    if t then t:Destroy() end  
    local c = player.Character and player.Character:FindFirstChild("TP Tool")  
    if c then c:Destroy() end  
end)  

persistEnabled = false  

for _, c in ipairs(conns) do  
    pcall(function() c:Disconnect() end)  
end  
table.clear(conns)  

pcall(function() screenGui:Destroy() end)

end

-- ==============================================
--  SISTEMA DE COMANDOS
-- ==============================================
local prefix = ";"

track(player.Chatted:Connect(function(msg)
if killed then return end
if msg:sub(1,1)~=prefix then return end

local args={}  

for w in msg:sub(2):gmatch("%S+") do  
    table.insert(args,w)  
end  

if not args[1] then return end  

local cmd=args[1]:lower()  

if cmd=="fly" then  
    local s=tonumber(args[2])  

    if s then  
        flySpeed=s  
    end  

    if flying then  
        notify("FLY  vel: "..flySpeed)  
    else  
        startFlying()  
        notify("FLY ON  vel: "..flySpeed)  
    end  

elseif cmd=="unfly" then  
    stopFlying()  
    notify("FLY OFF")  

elseif cmd=="speed" or cmd=="ws" then  
    local s=tonumber(args[2])  

    if s and player.Character and player.Character:FindFirstChild("Humanoid") then  
        player.Character.Humanoid.WalkSpeed=s  
        savedSpeed=s  
        notify("SPEED  "..s)  
    end  

elseif cmd=="jp" or cmd=="jumppower" then  
    local j=tonumber(args[2])  

    if j and player.Character and player.Character:FindFirstChild("Humanoid") then  
        player.Character.Humanoid.JumpPower=j  
        savedJump=j  
        notify("JUMP  "..j)  
    end  

elseif cmd=="sit" then  
    if player.Character and player.Character:FindFirstChild("Humanoid") then  
        local hum=player.Character.Humanoid  
        hum.Sit=not hum.Sit  
        notify(hum.Sit and "SENTOU" or "LEVANTOU")  
    end  

elseif cmd=="spin" then  
    local s=tonumber(args[2])  

    if s then  
        spinSpeed=s  
        updateSpinSpeed()  
    end  

    if not spinning then  
        startSpin()  
        notify("SPIN ON  vel: "..spinSpeed)  
    else  
        notify("SPIN  vel: "..spinSpeed)  
    end  

elseif cmd=="unspin" then  
    stopSpin()  
    notify("SPIN OFF")  

elseif cmd=="to" then  
    if args[2] then  
        local n=tpTo(args[2])  
        notify(n and ("TP -> "..n) or "TP: nao encontrado")  
    end  

elseif cmd=="tptool" then  
    tpTool()  
    notify("TP Tool ativada")  

elseif cmd=="view" then  
    if args[2] then  
        local n=view(args[2])  
        notify(n and ("VIEW -> "..n) or "VIEW: nao encontrado")  
    end  

elseif cmd=="unview" then  
    unview()  
    notify("UNVIEW")  

elseif cmd=="esp" then  
    if espEnabled then  
        disableESP()  
        notify("ESP OFF")  
    else  
        enableESP()  
        notify("ESP ON  nome + distancia")  
    end  

elseif cmd=="persist" then  
    persistEnabled=true  
    notify("PERSIST ON  speed e pulo mantidos")  

elseif cmd=="unpersist" then  
    persistEnabled=false  
    notify("PERSIST OFF")  

elseif cmd=="noclip" then  
    enableNoclip()  
    notify("NOCLIP ON")  

elseif cmd=="clip" or cmd=="unnoclip" then  
    disableNoclip()  
    notify("NOCLIP OFF")  

elseif cmd=="antisit" then  
    setAntisit(true)  
    notify("ANTISIT ON")  

elseif cmd=="normalsit" then  
    setAntisit(false)  
    notify("ANTISIT OFF")  

elseif cmd=="infjump" then  
    setInfjump(true)  
    notify("INFJUMP ON")  

elseif cmd=="uninfjump" then  
    setInfjump(false)  
    notify("INFJUMP OFF")  

elseif cmd=="fov" then  
    local n=tonumber(args[2])  

    if n then  
        n=math.clamp(n,1,120)  
        setFov(n)  
        notify("FOV  "..n)  
    else  
        resetFov()  
        notify("FOV resetado")  
    end  

elseif cmd=="gravity" then  
    local n=tonumber(args[2])  

    if n then  
        setGravity(math.max(n,0))  
        notify("GRAVITY  "..n)  
    else  
        resetGravity()  
        notify("GRAVITY resetada")  
    end  

elseif cmd=="ungravity" then  
    resetGravity()  
    notify("GRAVITY resetada")  

elseif cmd=="fullbright" then  
    fullbrightOn()  
    notify("FULLBRIGHT ON")  

elseif cmd=="unfullbright" then  
    fullbrightOff()  
    notify("FULLBRIGHT OFF")  

elseif cmd=="antiafk" then  
    setAntiAfk(true)  
    notify("ANTIAFK ON")  

elseif cmd=="unantiafk" then  
    setAntiAfk(false)  
    notify("ANTIAFK OFF")  

elseif cmd=="freecam" then  
    if freecamOn(tonumber(args[2])) then  
        notify("FREECAM ON  WASD+QE ou analogico")  
    end  

elseif cmd=="unfreecam" then  
    freecamOff()  
    notify("FREECAM OFF")  

elseif cmd=="rejoin" or cmd=="rj" then  
    notify("REJOIN: reconectando...")  
    rejoin()  

elseif cmd=="reset" or cmd=="re" then  
    resetChar()  

elseif cmd=="credits" or cmd=="info" then  
    showCreditsPanel()  

elseif cmd=="emotes" then
    notify("Carregando Vexro Emotes...")
    task.spawn(function()
        local ok, err = pcall(function()
            loadstring(game:HttpGet("https://vexroscripts.com.tr/vexroemotes.luau"))()
        end)
        if ok then
            notify("Vexro Emotes carregado!")
        else
            notify("Erro ao carregar emotes")
            warn("[ITZNPC Hub] Emotes error:", err)
        end
    end)

elseif cmd=="exit" then  
    player:Kick("Saindo via ;exit")  

elseif cmd=="killgui" then  
    killGui()  

elseif cmd=="cmds" or cmd=="help" then  
    showCommandsPanel()  
end

end))

-- START
playIntro()
wait(0.5)
notify("ITZNPC Hub v1.4  |  Update disponivel!")
wait(0.9)
notify("Novo: ;emotes  →  Vexro Emotes (55k+)")
wait(0.9)
notify("Digite ;cmds para ver todos os comandos")
print("[ITZNPC_ofc Hub v1.4] Ativo!")
