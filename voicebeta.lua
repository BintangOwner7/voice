--[[
    BintangVoice
    AntiVC + Speed + Fly + Noclip + Spinner + Spectate + TP + ESP
    Player list menu (klik nama langsung)
]]

local Players           = game:GetService("Players")
local RunService        = game:GetService("RunService")
local UserInputService  = game:GetService("UserInputService")
local TweenService      = game:GetService("TweenService")
local VoiceChatService  = game:GetService("VoiceChatService")
local VoiceChatInternal = game:GetService("VoiceChatInternal")
local CoreGui           = game:GetService("CoreGui")

local LocalPlayer = Players.LocalPlayer
local Camera      = workspace.CurrentCamera

-- ===================== SETTINGS =====================
local Settings = {
    SpeedEnabled   = false,
    SpeedValue     = 50,
    FlyEnabled     = false,
    FlySpeed       = 80,
    NoclipEnabled  = false,
    SpinnerEnabled = false,
    SpinnerSpeed   = 25,          -- semakin tinggi semakin kenceng muter
    ESPEnabled     = true,
    Spectating     = false,
    SpectateTarget = nil,
    AntiVC         = true,
    MenuOpen       = true,
}

-- ===================== ANTI VC =====================
local lastRejoin = 0
local isRejoining = false

local function safe(fn)
    local ok, res = pcall(fn)
    return ok, res
end

local function forceUnmute()
    local device = LocalPlayer:FindFirstChild("AudioDeviceInput")
    if device then device.Muted = false end
    safe(function()
        if VoiceChatInternal.IsPublishPaused and VoiceChatInternal:IsPublishPaused() then
            if VoiceChatInternal.publishPause then
                VoiceChatInternal:publishPause(false)
            end
        end
    end)
end

local function tryJoinVoice()
    if isRejoining or tick() - lastRejoin < 1.5 then return end
    isRejoining = true
    lastRejoin = tick()

    -- beberapa cara rejoin yang sering masih jalan
    safe(function()
        VoiceChatService:JoinByGroupIdToken(VoiceChatService.VoiceChatApiVersion or 2, true)
    end)
    task.wait(0.15)
    safe(function()
        VoiceChatService:JoinByGroupIdToken(2, true)
    end)
    task.wait(0.15)
    safe(function()
        -- cara alternatif
        if VoiceChatInternal and VoiceChatInternal.joinByGroupIdToken then
            VoiceChatInternal:joinByGroupIdToken(2, true)
        end
    end)
    task.wait(0.15)
    safe(function()
        -- coba enable voice lagi
        if VoiceChatService.EnableDefaultVoice ~= nil then
            VoiceChatService.EnableDefaultVoice = true
        end
    end)

    task.wait(0.4)
    forceUnmute()

    -- pastiin device unmute
    local device = LocalPlayer:FindFirstChild("AudioDeviceInput")
    if device then
        device.Muted = false
    end

    isRejoining = false
end

local function isRestricted()
    local ok, paused = safe(function() return VoiceChatInternal:IsPublishPaused() end)
    if ok and paused then return true end
    local device = LocalPlayer:FindFirstChild("AudioDeviceInput")
    if device and device.Muted then return true end
    return false
end

task.spawn(function()
    while true do
        task.wait(1)
        if Settings.AntiVC then
            forceUnmute()
            if isRestricted() then tryJoinVoice() end
        end
    end
end)

-- ===================== SPEED =====================
local function applySpeed()
    local char = LocalPlayer.Character
    if not char then return end
    local hum = char:FindFirstChildOfClass("Humanoid")
    if hum then
        hum.WalkSpeed = Settings.SpeedEnabled and Settings.SpeedValue or 16
    end
end

RunService.Heartbeat:Connect(function()
    if Settings.SpeedEnabled then applySpeed() end
end)

-- ===================== FLY =====================
-- ===================== FLY (fixed) =====================
local keys = {W=false,A=false,S=false,D=false,Space=false,LeftShift=false}
local flyConn = nil

UserInputService.InputBegan:Connect(function(input, gpe)
    if gpe then return end
    if input.KeyCode == Enum.KeyCode.W then keys.W = true end
    if input.KeyCode == Enum.KeyCode.A then keys.A = true end
    if input.KeyCode == Enum.KeyCode.S then keys.S = true end
    if input.KeyCode == Enum.KeyCode.D then keys.D = true end
    if input.KeyCode == Enum.KeyCode.Space then keys.Space = true end
    if input.KeyCode == Enum.KeyCode.LeftShift then keys.LeftShift = true end
end)

UserInputService.InputEnded:Connect(function(input)
    if input.KeyCode == Enum.KeyCode.W then keys.W = false end
    if input.KeyCode == Enum.KeyCode.A then keys.A = false end
    if input.KeyCode == Enum.KeyCode.S then keys.S = false end
    if input.KeyCode == Enum.KeyCode.D then keys.D = false end
    if input.KeyCode == Enum.KeyCode.Space then keys.Space = false end
    if input.KeyCode == Enum.KeyCode.LeftShift then keys.LeftShift = false end
end)

local function stopFly()
    if flyConn then
        flyConn:Disconnect()
        flyConn = nil
    end
    local char = LocalPlayer.Character
    if char then
        local hum = char:FindFirstChildOfClass("Humanoid")
        if hum then
            hum.PlatformStand = false
            hum:ChangeState(Enum.HumanoidStateType.GettingUp)
        end
        local hrp = char:FindFirstChild("HumanoidRootPart")
        if hrp then
            for _, v in ipairs(hrp:GetChildren()) do
                if v:IsA("BodyVelocity") or v:IsA("BodyGyro") or v:IsA("LinearVelocity") or v:IsA("AlignOrientation") then
                    v:Destroy()
                end
            end
        end
    end
end

local function startFly()
    stopFly()
    local char = LocalPlayer.Character
    if not char then return end
    local hrp = char:FindFirstChild("HumanoidRootPart")
    local hum = char:FindFirstChildOfClass("Humanoid")
    if not hrp or not hum then return end

    hum.PlatformStand = true
    hum:ChangeState(Enum.HumanoidStateType.Physics)

    local bv = Instance.new("BodyVelocity")
    bv.Name = "BintangFlyBV"
    bv.MaxForce = Vector3.new(math.huge, math.huge, math.huge)
    bv.P = 1e5
    bv.Velocity = Vector3.zero
    bv.Parent = hrp

    local bg = Instance.new("BodyGyro")
    bg.Name = "BintangFlyBG"
    bg.MaxTorque = Vector3.new(math.huge, math.huge, math.huge)
    bg.P = 1e5
    bg.D = 500
    bg.CFrame = hrp.CFrame
    bg.Parent = hrp

    flyConn = RunService.RenderStepped:Connect(function()
        if not Settings.FlyEnabled then
            stopFly()
            return
        end
        if not char or not char.Parent or not hrp or not hrp.Parent then
            stopFly()
            return
        end

        local camCF = Camera.CFrame
        local move = Vector3.zero
        if keys.W then move = move + camCF.LookVector end
        if keys.S then move = move - camCF.LookVector end
        if keys.A then move = move - camCF.RightVector end
        if keys.D then move = move + camCF.RightVector end
        if keys.Space then move = move + Vector3.new(0, 1, 0) end
        if keys.LeftShift then move = move + Vector3.new(0, -1, 0) end

        if move.Magnitude > 0 then
            move = move.Unit * Settings.FlySpeed
        end

        bv.Velocity = move
        bg.CFrame = CFrame.new(hrp.Position, hrp.Position + camCF.LookVector)
        hum.PlatformStand = true
    end)
end

-- ===================== NOCLIP =====================
RunService.Stepped:Connect(function()
    if not Settings.NoclipEnabled then return end
    local char = LocalPlayer.Character
    if not char then return end
    for _, part in ipairs(char:GetDescendants()) do
        if part:IsA("BasePart") then
            part.CanCollide = false
        end
    end
end)

-- ===================== SPINNER (RUSUH) =====================
RunService.RenderStepped:Connect(function()
    if not Settings.SpinnerEnabled then return end
    local char = LocalPlayer.Character
    if not char then return end
    local hrp = char:FindFirstChild("HumanoidRootPart")
    if not hrp then return end
    -- muter kenceng di sumbu Y (vertical spin)
    hrp.CFrame = hrp.CFrame * CFrame.Angles(0, math.rad(Settings.SpinnerSpeed), 0)
end)

-- ===================== SPECTATE & TP =====================
local function startSpectate(target)
    if not target or not target.Character then return end
    Settings.Spectating = true
    Settings.SpectateTarget = target
    Camera.CameraSubject = target.Character:FindFirstChildOfClass("Humanoid") or target.Character
end

local function stopSpectate()
    Settings.Spectating = false
    Settings.SpectateTarget = nil
    if LocalPlayer.Character then
        Camera.CameraSubject = LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
    end
end

local function teleportTo(player)
    if not player or not player.Character then return end
    local targetHRP = player.Character:FindFirstChild("HumanoidRootPart")
    local myChar = LocalPlayer.Character
    if not targetHRP or not myChar then return end
    local myHRP = myChar:FindFirstChild("HumanoidRootPart")
    if myHRP then
        myHRP.CFrame = targetHRP.CFrame * CFrame.new(0, 0, 3)
    end
end

-- ===================== ESP =====================
local ESPFolder = Instance.new("Folder")
ESPFolder.Name = "BintangESP"
ESPFolder.Parent = CoreGui

local function clearESP()
    ESPFolder:ClearAllChildren()
end

local function createESP(player)
    if player == LocalPlayer then return end
    if not player.Character then return end
    local char = player.Character
    local hrp = char:FindFirstChild("HumanoidRootPart")
    if not hrp then return end

    local highlight = Instance.new("Highlight")
    highlight.Name = player.Name
    highlight.Adornee = char
    highlight.FillColor = Color3.fromRGB(0, 170, 255)
    highlight.OutlineColor = Color3.fromRGB(100, 220, 255)
    highlight.FillTransparency = 0.55
    highlight.OutlineTransparency = 0
    highlight.Parent = ESPFolder

    local billboard = Instance.new("BillboardGui")
    billboard.Name = player.Name .. "_Name"
    billboard.Adornee = hrp
    billboard.Size = UDim2.new(0, 130, 0, 28)
    billboard.StudsOffset = Vector3.new(0, 3.2, 0)
    billboard.AlwaysOnTop = true
    billboard.Parent = ESPFolder

    local text = Instance.new("TextLabel")
    text.Size = UDim2.new(1, 0, 1, 0)
    text.BackgroundTransparency = 1
    text.Text = player.DisplayName
    text.TextColor3 = Color3.fromRGB(180, 230, 255)
    text.TextStrokeTransparency = 0.4
    text.TextScaled = true
    text.Font = Enum.Font.GothamBold
    text.Parent = billboard
end

local function refreshESP()
    clearESP()
    if not Settings.ESPEnabled then return end
    for _, plr in ipairs(Players:GetPlayers()) do
        createESP(plr)
    end
end

Players.PlayerAdded:Connect(function(plr)
    plr.CharacterAdded:Connect(function()
        task.wait(0.4)
        if Settings.ESPEnabled then createESP(plr) end
    end)
end)

Players.PlayerRemoving:Connect(function(plr)
    local h = ESPFolder:FindFirstChild(plr.Name)
    if h then h:Destroy() end
    local n = ESPFolder:FindFirstChild(plr.Name .. "_Name")
    if n then n:Destroy() end
end)

task.spawn(function()
    while true do
        task.wait(2)
        if Settings.ESPEnabled then refreshESP() else clearESP() end
    end
end)

-- ===================== UI =====================
local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "BintangVoice"
ScreenGui.ResetOnSpawn = false
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
ScreenGui.Parent = CoreGui

-- ===================== ICON (Logo / Fallback BV) =====================
-- Isi LOGO_ASSET_ID kalau udah upload logo ke Roblox.
-- Kosongin / biarin "0" → otomatis tampil teks "BV"
local LOGO_ASSET_ID = "0"

local Icon = Instance.new("ImageButton")
Icon.Name = "MinimizeIcon"
Icon.Size = UDim2.new(0, 36, 0, 36)
Icon.Position = UDim2.new(0, 16, 0.5, -18)
Icon.BackgroundColor3 = Color3.fromRGB(0, 120, 220)
Icon.Image = ""
Icon.ScaleType = Enum.ScaleType.Fit
Icon.Visible = false
Icon.Parent = ScreenGui

local IconCorner = Instance.new("UICorner")
IconCorner.CornerRadius = UDim.new(1, 0)
IconCorner.Parent = Icon

local IconStroke = Instance.new("UIStroke")
IconStroke.Color = Color3.fromRGB(80, 200, 255)
IconStroke.Thickness = 2
IconStroke.Parent = Icon

-- Teks fallback "BV" (selalu ada, disembunyiin kalau logo berhasil)
local IconText = Instance.new("TextLabel")
IconText.Name = "BVText"
IconText.Size = UDim2.new(1, 0, 1, 0)
IconText.BackgroundTransparency = 1
IconText.Text = "BV"
IconText.TextColor3 = Color3.fromRGB(255, 255, 255)
IconText.Font = Enum.Font.GothamBold
IconText.TextSize = 14
IconText.Parent = Icon

if LOGO_ASSET_ID ~= "" and LOGO_ASSET_ID ~= "0" then
    Icon.Image = "rbxassetid://" .. LOGO_ASSET_ID
    IconText.Visible = false
else
    Icon.Image = ""
    IconText.Visible = true
end

-- Main Frame (lebih kotak / compact)
local Main = Instance.new("Frame")
Main.Name = "Main"
Main.Size = UDim2.new(0, 260, 0, 510)
Main.Position = UDim2.new(0, 16, 0.5, -255)
Main.BackgroundColor3 = Color3.fromRGB(10, 16, 28)
Main.BorderSizePixel = 0
Main.Parent = ScreenGui

local MainCorner = Instance.new("UICorner")
MainCorner.CornerRadius = UDim.new(0, 10)
MainCorner.Parent = Main

local MainStroke = Instance.new("UIStroke")
MainStroke.Color = Color3.fromRGB(0, 170, 255)
MainStroke.Thickness = 1.5
MainStroke.Transparency = 0.25
MainStroke.Parent = Main

-- Title Bar
local TitleBar = Instance.new("Frame")
TitleBar.Size = UDim2.new(1, 0, 0, 32)
TitleBar.BackgroundColor3 = Color3.fromRGB(0, 95, 190)
TitleBar.BorderSizePixel = 0
TitleBar.Parent = Main

local TitleCorner = Instance.new("UICorner")
TitleCorner.CornerRadius = UDim.new(0, 10)
TitleCorner.Parent = TitleBar

local TitleFix = Instance.new("Frame")
TitleFix.Size = UDim2.new(1, 0, 0, 10)
TitleFix.Position = UDim2.new(0, 0, 1, -10)
TitleFix.BackgroundColor3 = Color3.fromRGB(0, 95, 190)
TitleFix.BorderSizePixel = 0
TitleFix.Parent = TitleBar

local Title = Instance.new("TextLabel")
Title.Size = UDim2.new(1, -36, 1, 0)
Title.Position = UDim2.new(0, 10, 0, 0)
Title.BackgroundTransparency = 1
Title.Text = "BintangVoice"
Title.TextColor3 = Color3.fromRGB(220, 240, 255)
Title.Font = Enum.Font.GothamBold
Title.TextSize = 14
Title.TextXAlignment = Enum.TextXAlignment.Left
Title.Parent = TitleBar

local MinBtn = Instance.new("TextButton")
MinBtn.Size = UDim2.new(0, 24, 0, 24)
MinBtn.Position = UDim2.new(1, -28, 0, 4)
MinBtn.BackgroundColor3 = Color3.fromRGB(0, 65, 150)
MinBtn.Text = "–"
MinBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
MinBtn.Font = Enum.Font.GothamBold
MinBtn.TextSize = 16
MinBtn.Parent = TitleBar

local MinCorner = Instance.new("UICorner")
MinCorner.CornerRadius = UDim.new(0, 5)
MinCorner.Parent = MinBtn

-- ===================== NOTIFY =====================
local function notify(msg, isOn)
    local note = Instance.new("Frame")
    note.Size = UDim2.new(0, 200, 0, 36)
    note.Position = UDim2.new(0.5, -100, 0, -50)
    note.BackgroundColor3 = isOn and Color3.fromRGB(0, 140, 255) or Color3.fromRGB(40, 50, 70)
    note.BorderSizePixel = 0
    note.Parent = ScreenGui
    local nc = Instance.new("UICorner")
    nc.CornerRadius = UDim.new(0, 8)
    nc.Parent = note
    local ns = Instance.new("UIStroke")
    ns.Color = isOn and Color3.fromRGB(100, 210, 255) or Color3.fromRGB(80, 100, 130)
    ns.Thickness = 1.5
    ns.Parent = note
    local nt = Instance.new("TextLabel")
    nt.Size = UDim2.new(1, 0, 1, 0)
    nt.BackgroundTransparency = 1
    nt.Text = msg
    nt.TextColor3 = Color3.fromRGB(255, 255, 255)
    nt.Font = Enum.Font.GothamBold
    nt.TextSize = 13
    nt.Parent = note
    -- animasi masuk
    note:TweenPosition(UDim2.new(0.5, -100, 0, 20), Enum.EasingDirection.Out, Enum.EasingStyle.Quad, 0.25, true)
    task.delay(1.6, function()
        note:TweenPosition(UDim2.new(0.5, -100, 0, -50), Enum.EasingDirection.In, Enum.EasingStyle.Quad, 0.25, true, function()
            note:Destroy()
        end)
    end)
end

-- Helper premium toggle
local function makeToggle(text, y, default, callback)
    local frame = Instance.new("Frame")
    frame.Size = UDim2.new(1, -20, 0, 28)
    frame.Position = UDim2.new(0, 10, 0, y)
    frame.BackgroundColor3 = Color3.fromRGB(18, 26, 42)
    frame.BorderSizePixel = 0
    frame.Parent = Main

    local fc = Instance.new("UICorner")
    fc.CornerRadius = UDim.new(0, 7)
    fc.Parent = frame

    local fs = Instance.new("UIStroke")
    fs.Color = default and Color3.fromRGB(0, 170, 255) or Color3.fromRGB(40, 55, 80)
    fs.Thickness = 1
    fs.Transparency = 0.3
    fs.Parent = frame

    local label = Instance.new("TextLabel")
    label.Size = UDim2.new(1, -55, 1, 0)
    label.Position = UDim2.new(0, 10, 0, 0)
    label.BackgroundTransparency = 1
    label.Text = text
    label.TextColor3 = Color3.fromRGB(210, 230, 255)
    label.Font = Enum.Font.GothamMedium
    label.TextSize = 12
    label.TextXAlignment = Enum.TextXAlignment.Left
    label.Parent = frame

    -- switch background
    local switchBg = Instance.new("Frame")
    switchBg.Size = UDim2.new(0, 40, 0, 18)
    switchBg.Position = UDim2.new(1, -48, 0.5, -9)
    switchBg.BackgroundColor3 = default and Color3.fromRGB(0, 150, 255) or Color3.fromRGB(50, 60, 80)
    switchBg.BorderSizePixel = 0
    switchBg.Parent = frame
    local sbc = Instance.new("UICorner")
    sbc.CornerRadius = UDim.new(1, 0)
    sbc.Parent = switchBg

    -- switch knob
    local knob = Instance.new("Frame")
    knob.Size = UDim2.new(0, 14, 0, 14)
    knob.Position = default and UDim2.new(1, -16, 0.5, -7) or UDim2.new(0, 2, 0.5, -7)
    knob.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    knob.BorderSizePixel = 0
    knob.Parent = switchBg
    local kc = Instance.new("UICorner")
    kc.CornerRadius = UDim.new(1, 0)
    kc.Parent = knob

    local state = default
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(1, 0, 1, 0)
    btn.BackgroundTransparency = 1
    btn.Text = ""
    btn.Parent = frame

    btn.MouseButton1Click:Connect(function()
        state = not state
        switchBg.BackgroundColor3 = state and Color3.fromRGB(0, 150, 255) or Color3.fromRGB(50, 60, 80)
        fs.Color = state and Color3.fromRGB(0, 170, 255) or Color3.fromRGB(40, 55, 80)
        knob:TweenPosition(
            state and UDim2.new(1, -16, 0.5, -7) or UDim2.new(0, 2, 0.5, -7),
            Enum.EasingDirection.Out,
            Enum.EasingStyle.Quad,
            0.15,
            true
        )
        notify(text .. (state and " aktif" or " off"), state)
        callback(state)
    end)

    return frame
end

local function makeBox(placeholder, y, callback)
    local box = Instance.new("TextBox")
    box.Size = UDim2.new(1, -20, 0, 24)
    box.Position = UDim2.new(0, 10, 0, y)
    box.BackgroundColor3 = Color3.fromRGB(16, 24, 42)
    box.PlaceholderText = placeholder
    box.PlaceholderColor3 = Color3.fromRGB(90, 130, 170)
    box.Text = ""
    box.TextColor3 = Color3.fromRGB(200, 230, 255)
    box.Font = Enum.Font.Gotham
    box.TextSize = 12
    box.ClearTextOnFocus = false
    box.Parent = Main
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, 5)
    c.Parent = box
    local s = Instance.new("UIStroke")
    s.Color = Color3.fromRGB(0, 140, 255)
    s.Thickness = 1
    s.Transparency = 0.55
    s.Parent = box
    box.FocusLost:Connect(function(enter)
        if enter then callback(box.Text) end
    end)
    return box
end

local function makeAction(text, y, callback)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(1, -20, 0, 26)
    btn.Position = UDim2.new(0, 10, 0, y)
    btn.BackgroundColor3 = Color3.fromRGB(0, 90, 185)
    btn.Text = text
    btn.TextColor3 = Color3.fromRGB(230, 245, 255)
    btn.Font = Enum.Font.GothamSemibold
    btn.TextSize = 12
    btn.Parent = Main
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, 5)
    c.Parent = btn
    btn.MouseButton1Click:Connect(callback)
    return btn
end

-- Toggles
makeToggle("Speed", 40, false, function(v)
    Settings.SpeedEnabled = v
    applySpeed()
end)

makeBox("Speed value (default 50)", 68, function(val)
    local n = tonumber(val)
    if n and n > 0 then
        Settings.SpeedValue = n
        if Settings.SpeedEnabled then applySpeed() end
    end
end)

makeToggle("Fly", 98, false, function(v)
    Settings.FlyEnabled = v
    if v then
        startFly()
    else
        stopFly()
    end
end)

-- Re-apply fly after respawn
LocalPlayer.CharacterAdded:Connect(function()
    task.wait(0.6)
    if Settings.FlyEnabled then
        startFly()
    end
    if Settings.SpeedEnabled then
        applySpeed()
    end
end)

makeBox("Fly speed (default 80)", 126, function(val)
    local n = tonumber(val)
    if n and n > 0 then Settings.FlySpeed = n end
end)

makeToggle("Noclip", 156, false, function(v)
    Settings.NoclipEnabled = v
end)

makeToggle("Spinner", 186, false, function(v)
    Settings.SpinnerEnabled = v
end)

makeBox("Spinner speed (default 25)", 214, function(val)
    local n = tonumber(val)
    if n and n > 0 then Settings.SpinnerSpeed = n end
end)

makeToggle("ESP", 244, true, function(v)
    Settings.ESPEnabled = v
    if v then refreshESP() else clearESP() end
end)

makeToggle("AntiVC", 274, true, function(v)
    Settings.AntiVC = v
end)

makeAction("Force Unmute + Rejoin", 306, function()
    forceUnmute()
    tryJoinVoice()
    notify("Rejoin Voice...", true)
    task.delay(1.2, function()
        forceUnmute()
        notify("Unmute + Rejoin done", true)
    end)
end)

makeAction("Stop Spectate", 336, function()
    stopSpectate()
end)

-- ===================== PLAYER LIST =====================
local PlayerListLabel = Instance.new("TextLabel")
PlayerListLabel.Size = UDim2.new(1, -20, 0, 20)
PlayerListLabel.Position = UDim2.new(0, 10, 0, 368)
PlayerListLabel.BackgroundTransparency = 1
PlayerListLabel.Text = "Player List  (klik = TP | klik kanan = Spectate)"
PlayerListLabel.TextColor3 = Color3.fromRGB(150, 200, 255)
PlayerListLabel.Font = Enum.Font.Gotham
PlayerListLabel.TextSize = 12
PlayerListLabel.TextXAlignment = Enum.TextXAlignment.Left
PlayerListLabel.Parent = Main

local PlayerScroll = Instance.new("ScrollingFrame")
PlayerScroll.Name = "PlayerList"
PlayerScroll.Size = UDim2.new(1, -20, 0, 120)
PlayerScroll.Position = UDim2.new(0, 10, 0, 390)
PlayerScroll.BackgroundColor3 = Color3.fromRGB(18, 28, 48)
PlayerScroll.BorderSizePixel = 0
PlayerScroll.ScrollBarThickness = 4
PlayerScroll.ScrollBarImageColor3 = Color3.fromRGB(0, 150, 255)
PlayerScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
PlayerScroll.Parent = Main

local ScrollCorner = Instance.new("UICorner")
ScrollCorner.CornerRadius = UDim.new(0, 6)
ScrollCorner.Parent = PlayerScroll

local listLayout = Instance.new("UIListLayout")
listLayout.SortOrder = Enum.SortOrder.Name
listLayout.Padding = UDim.new(0, 3)
listLayout.Parent = PlayerScroll

local function refreshPlayerList()
    for _, child in ipairs(PlayerScroll:GetChildren()) do
        if child:IsA("TextButton") then
            child:Destroy()
        end
    end

    local count = 0
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr == LocalPlayer then continue end
        count = count + 1

        local btn = Instance.new("TextButton")
        btn.Size = UDim2.new(1, -8, 0, 26)
        btn.BackgroundColor3 = Color3.fromRGB(25, 40, 65)
        btn.Text = "  " .. plr.DisplayName .. "  (@" .. plr.Name .. ")"
        btn.TextColor3 = Color3.fromRGB(200, 230, 255)
        btn.Font = Enum.Font.Gotham
        btn.TextSize = 12
        btn.TextXAlignment = Enum.TextXAlignment.Left
        btn.Parent = PlayerScroll

        local c = Instance.new("UICorner")
        c.CornerRadius = UDim.new(0, 4)
        c.Parent = btn

        -- Left click = Teleport
        btn.MouseButton1Click:Connect(function()
            teleportTo(plr)
        end)

        -- Right click = Spectate
        btn.MouseButton2Click:Connect(function()
            startSpectate(plr)
        end)
    end

    PlayerScroll.CanvasSize = UDim2.new(0, 0, 0, count * 29)
end

-- Refresh player list periodically + on join/leave
task.spawn(function()
    while true do
        refreshPlayerList()
        task.wait(3)
    end
end)

Players.PlayerAdded:Connect(function()
    task.wait(0.3)
    refreshPlayerList()
end)

Players.PlayerRemoving:Connect(function()
    task.wait(0.2)
    refreshPlayerList()
end)

-- Minimize / Restore
MinBtn.MouseButton1Click:Connect(function()
    Settings.MenuOpen = false
    Main.Visible = false
    Icon.Visible = true
end)

Icon.MouseButton1Click:Connect(function()
    Settings.MenuOpen = true
    Main.Visible = true
    Icon.Visible = false
end)

-- Drag Main
local dragging, dragStart, startPos
TitleBar.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 then
        dragging = true
        dragStart = input.Position
        startPos = Main.Position
    end
end)
UserInputService.InputChanged:Connect(function(input)
    if dragging and input.UserInputType == Enum.UserInputType.MouseMovement then
        local delta = input.Position - dragStart
        Main.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
    end
end)
UserInputService.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 then
        dragging = false
    end
end)

-- Drag Icon
local iconDragging, iconStart, iconPos
Icon.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 then
        iconDragging = true
        iconStart = input.Position
        iconPos = Icon.Position
    end
end)
UserInputService.InputChanged:Connect(function(input)
    if iconDragging and input.UserInputType == Enum.UserInputType.MouseMovement then
        local delta = input.Position - iconStart
        Icon.Position = UDim2.new(iconPos.X.Scale, iconPos.X.Offset + delta.X, iconPos.Y.Scale, iconPos.Y.Offset + delta.Y)
    end
end)
UserInputService.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 then
        iconDragging = false
    end
end)

-- Init
task.wait(0.8)
forceUnmute()
tryJoinVoice()
refreshESP()
refreshPlayerList()
print("[BintangVoice] loaded")
