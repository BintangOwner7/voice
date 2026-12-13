--[[
    Custom Anti VC + Utility
    Force Unmute | Auto Rejoin | Speed | Fly | Spectate | TP | ESP
]]

local Players           = game:GetService("Players")
local RunService        = game:GetService("RunService")
local UserInputService  = game:GetService("UserInputService")
local TweenService      = game:GetService("TweenService")
local VoiceChatService  = game:GetService("VoiceChatService")
local VoiceChatInternal = game:GetService("VoiceChatInternal")
local CoreGui           = game:GetService("CoreGui")
local StarterGui        = game:GetService("StarterGui")

local LocalPlayer = Players.LocalPlayer
local Camera      = workspace.CurrentCamera
local Mouse       = LocalPlayer:GetMouse()

-- ===================== SETTINGS =====================
local Settings = {
    SpeedEnabled   = false,
    SpeedValue     = 50,          -- bisa diubah
    FlyEnabled     = false,
    FlySpeed       = 80,
    ESPEnabled     = true,
    Spectating     = false,
    SpectateTarget = nil,
    AntiVC         = true,
}

-- ===================== ANTI VC (AGRESIF) =====================
local lastRejoin = 0
local isRejoining = false

local function safe(fn)
    local ok, res = pcall(fn)
    return ok, res
end

local function forceUnmute()
    local device = LocalPlayer:FindFirstChild("AudioDeviceInput")
    if device then
        device.Muted = false
    end
    safe(function()
        if VoiceChatInternal.IsPublishPaused and VoiceChatInternal:IsPublishPaused() then
            if VoiceChatInternal.publishPause then
                VoiceChatInternal:publishPause(false)
            end
        end
    end)
end

local function tryJoinVoice()
    if isRejoining or tick() - lastRejoin < 2 then return end
    isRejoining = true
    lastRejoin = tick()
    safe(function()
        VoiceChatService:JoinByGroupIdToken(VoiceChatService.VoiceChatApiVersion or 2, true)
    end)
    task.wait(0.6)
    forceUnmute()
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
            if isRestricted() then
                tryJoinVoice()
            end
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
    if Settings.SpeedEnabled then
        applySpeed()
    end
end)

-- ===================== FLY =====================
local flyBV, flyBG
local keys = {W=false, A=false, S=false, D=false, Space=false, LeftShift=false}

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

local function startFly()
    local char = LocalPlayer.Character
    if not char then return end
    local hrp = char:FindFirstChild("HumanoidRootPart")
    if not hrp then return end

    flyBV = Instance.new("BodyVelocity")
    flyBV.MaxForce = Vector3.new(9e9, 9e9, 9e9)
    flyBV.Velocity = Vector3.zero
    flyBV.Parent = hrp

    flyBG = Instance.new("BodyGyro")
    flyBG.MaxTorque = Vector3.new(9e9, 9e9, 9e9)
    flyBG.P = 9e4
    flyBG.Parent = hrp
end

local function stopFly()
    if flyBV then flyBV:Destroy() flyBV = nil end
    if flyBG then flyBG:Destroy() flyBG = nil end
end

RunService.RenderStepped:Connect(function()
    if not Settings.FlyEnabled then
        if flyBV then stopFly() end
        return
    end

    local char = LocalPlayer.Character
    if not char then return end
    local hrp = char:FindFirstChild("HumanoidRootPart")
    local hum = char:FindFirstChildOfClass("Humanoid")
    if not hrp or not hum then return end

    if not flyBV then startFly() end

    local camCF = Camera.CFrame
    local dir = Vector3.zero

    if keys.W then dir = dir + camCF.LookVector end
    if keys.S then dir = dir - camCF.LookVector end
    if keys.A then dir = dir - camCF.RightVector end
    if keys.D then dir = dir + camCF.RightVector end
    if keys.Space then dir = dir + Vector3.new(0, 1, 0) end
    if keys.LeftShift then dir = dir - Vector3.new(0, 1, 0) end

    if dir.Magnitude > 0 then
        dir = dir.Unit * Settings.FlySpeed
    end

    flyBV.Velocity = dir
    flyBG.CFrame = camCF
    hum.PlatformStand = true
end)

-- ===================== SPECTATE =====================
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

-- ===================== TELEPORT =====================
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

-- ===================== ESP (Highlight + Name) =====================
local ESPFolder = Instance.new("Folder")
ESPFolder.Name = "CustomESP"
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

    -- Highlight
    local highlight = Instance.new("Highlight")
    highlight.Name = player.Name
    highlight.Adornee = char
    highlight.FillColor = Color3.fromRGB(0, 200, 255)
    highlight.OutlineColor = Color3.fromRGB(255, 255, 255)
    highlight.FillTransparency = 0.6
    highlight.OutlineTransparency = 0
    highlight.Parent = ESPFolder

    -- Name billboard
    local billboard = Instance.new("BillboardGui")
    billboard.Name = player.Name .. "_Name"
    billboard.Adornee = hrp
    billboard.Size = UDim2.new(0, 120, 0, 30)
    billboard.StudsOffset = Vector3.new(0, 3, 0)
    billboard.AlwaysOnTop = true
    billboard.Parent = ESPFolder

    local text = Instance.new("TextLabel")
    text.Size = UDim2.new(1, 0, 1, 0)
    text.BackgroundTransparency = 1
    text.Text = player.DisplayName .. " (@" .. player.Name .. ")"
    text.TextColor3 = Color3.fromRGB(255, 255, 255)
    text.TextStrokeTransparency = 0.3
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
        task.wait(0.5)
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
        if Settings.ESPEnabled then
            refreshESP()
        else
            clearESP()
        end
    end
end)

-- ===================== GUI =====================
local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "UtilityGUI"
ScreenGui.ResetOnSpawn = false
ScreenGui.Parent = CoreGui

local Main = Instance.new("Frame")
Main.Size = UDim2.new(0, 260, 0, 420)
Main.Position = UDim2.new(0, 20, 0.5, -210)
Main.BackgroundColor3 = Color3.fromRGB(20, 20, 25)
Main.BorderSizePixel = 0
Main.Parent = ScreenGui

local UICorner = Instance.new("UICorner")
UICorner.CornerRadius = UDim.new(0, 8)
UICorner.Parent = Main

local Title = Instance.new("TextLabel")
Title.Size = UDim2.new(1, 0, 0, 30)
Title.BackgroundTransparency = 1
Title.Text = "Utility + AntiVC"
Title.TextColor3 = Color3.fromRGB(0, 200, 255)
Title.Font = Enum.Font.GothamBold
Title.TextSize = 16
Title.Parent = Main

local function makeButton(text, y, callback)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(1, -20, 0, 28)
    btn.Position = UDim2.new(0, 10, 0, y)
    btn.BackgroundColor3 = Color3.fromRGB(35, 35, 45)
    btn.Text = text
    btn.TextColor3 = Color3.fromRGB(220, 220, 220)
    btn.Font = Enum.Font.Gotham
    btn.TextSize = 13
    btn.Parent = Main
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, 6)
    c.Parent = btn
    btn.MouseButton1Click:Connect(callback)
    return btn
end

local function makeBox(placeholder, y, callback)
    local box = Instance.new("TextBox")
    box.Size = UDim2.new(1, -20, 0, 26)
    box.Position = UDim2.new(0, 10, 0, y)
    box.BackgroundColor3 = Color3.fromRGB(30, 30, 40)
    box.PlaceholderText = placeholder
    box.Text = ""
    box.TextColor3 = Color3.fromRGB(255, 255, 255)
    box.Font = Enum.Font.Gotham
    box.TextSize = 13
    box.Parent = Main
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, 6)
    c.Parent = box
    box.FocusLost:Connect(function(enter)
        if enter then callback(box.Text) end
    end)
    return box
end

-- Buttons
local speedBtn = makeButton("Speed: OFF", 40, function()
    Settings.SpeedEnabled = not Settings.SpeedEnabled
    speedBtn.Text = "Speed: " .. (Settings.SpeedEnabled and "ON" or "OFF")
    applySpeed()
end)

local speedBox = makeBox("Speed value (default 50)", 72, function(val)
    local n = tonumber(val)
    if n and n > 0 then
        Settings.SpeedValue = n
        if Settings.SpeedEnabled then applySpeed() end
    end
end)

local flyBtn = makeButton("Fly: OFF", 110, function()
    Settings.FlyEnabled = not Settings.FlyEnabled
    flyBtn.Text = "Fly: " .. (Settings.FlyEnabled and "ON" or "OFF")
    if not Settings.FlyEnabled then
        stopFly()
        local hum = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
        if hum then hum.PlatformStand = false end
    end
end)

local flyBox = makeBox("Fly speed (default 80)", 142, function(val)
    local n = tonumber(val)
    if n and n > 0 then Settings.FlySpeed = n end
end)

local espBtn = makeButton("ESP: ON", 180, function()
    Settings.ESPEnabled = not Settings.ESPEnabled
    espBtn.Text = "ESP: " .. (Settings.ESPEnabled and "ON" or "OFF")
    if Settings.ESPEnabled then refreshESP() else clearESP() end
end)

local antiBtn = makeButton("AntiVC: ON", 218, function()
    Settings.AntiVC = not Settings.AntiVC
    antiBtn.Text = "AntiVC: " .. (Settings.AntiVC and "ON" or "OFF")
end)

local tpBox = makeBox("Teleport ke (username)", 256, function(name)
    local target = Players:FindFirstChild(name)
    if target then
        teleportTo(target)
    else
        -- coba partial match
        for _, plr in ipairs(Players:GetPlayers()) do
            if plr.Name:lower():find(name:lower()) or plr.DisplayName:lower():find(name:lower()) then
                teleportTo(plr)
                break
            end
        end
    end
end)

local specBox = makeBox("Spectate (username)", 292, function(name)
    local target = Players:FindFirstChild(name)
    if not target then
        for _, plr in ipairs(Players:GetPlayers()) do
            if plr.Name:lower():find(name:lower()) or plr.DisplayName:lower():find(name:lower()) then
                target = plr
                break
            end
        end
    end
    if target then
        startSpectate(target)
    end
end)

makeButton("Stop Spectate", 328, function()
    stopSpectate()
end)

makeButton("Force Unmute + Rejoin VC", 364, function()
    forceUnmute()
    tryJoinVoice()
end)

-- Drag GUI
local dragging, dragStart, startPos
Main.InputBegan:Connect(function(input)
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

-- Init
task.wait(1)
forceUnmute()
tryJoinVoice()
refreshESP()
print("[Utility] loaded")