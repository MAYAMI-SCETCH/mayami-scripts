
local Players = game:GetService("Players")
local LocalPlayer = Players.LocalPlayer

print("MAYAMI Script Loaded!")

local MainFrame = Instance.new("Frame")
-- =============================================
-- MAYAMI Scripts - c00lgui Reborn Style v2.1
-- =============================================

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local HttpService = game:GetService("HttpService")
local Debris = game:GetService("Debris")
local Lighting = game:GetService("Lighting")
local CoreGui = game:GetService("CoreGui")
local TeleportService = game:GetService("TeleportService")
local VirtualUser = game:GetService("VirtualUser")
local LocalPlayer = Players.LocalPlayer

-- =============================================
-- СОСТОЯНИЕ
-- =============================================

local states = {
    fly = false, flyConn = nil, flyGyro = nil, flyVel = nil, flySpeed = 50,
    noclip = false, noclipConn = nil,
    teleport = false, teleportConn = nil,
    esp = false, espGui = nil, espData = {}, espLoop = nil, espAddedConn = nil, espRemovedConn = nil,
    blackbox = false, bbConn = nil,
    speed = false, speedMult = 3, savedSpeed = 16,
    invis = false, invisData = {},
    noclipWalk = false,
    xray = false,
    antiAFK = false, afkConn = nil,
    zoom = false,
    infJump = false, infJumpConn = nil,
    tpPlayer = false, tpConn = nil,
    autoClick = false, autoClickConn = nil, autoClickSpeed = 10,
    stalk = false, stalkTarget = nil, stalkConn = nil,
    trail = false, trailObj = nil, trailAttachment0 = nil, trailAttachment1 = nil, trailColor = Color3.fromRGB(255, 0, 0),
    aimbot = false, aimbotConn = nil, aimbotSmoothness = 0.15, aimbotTarget = nil, aimbotFOV = 500,
    emotes = false, emotesGui = nil, currentEmote = nil, emoteTrack = nil,
    spinbot = false, spinbotConn = nil,
    thirdperson = false,
    autoaim = false, autoaimConn = nil, autoaimDelay = 0.3, lastAutoaimShot = 0,
    speedSliderOpen = false, speedSliderGui = nil, currentSpeed = 50,
    jumpSliderOpen = false, jumpSliderGui = nil, currentJump = 50,
    nameChange = false, nameTag = nil,
    chatspam = false, chatspamConn = nil, spamMessage = "MAYAMI Scripts OP!",
    spectate = false, spectateConn = nil, spectateTarget = nil, spectateGui = nil,
    antikick = false, antikickConn = nil,
    fireeffect = false, fireParticle = nil,
    flyspeedslider = false, flyspeedsliderGui = nil,
    freecam = false, freecamConn = nil, freecamSpeed = 50, freecamMouseConn = nil,
    fovchanger = false, fovchangerGui = nil,
    timechanger = false, timechangerGui = nil,
    chatspy = false, chatspyGui = nil, chatspyConn = nil,
    nightvision = false, nightvisionObj = nil,
}

local currentPage = 1
local totalPages = 4
local effectGui = nil
local effectActive = false
local effectParticles = {}
local sunPart = nil
local isMinimized = false
local colorPickerGui = nil
local nameChangeGui = nil
local chatspamGui = nil
local flyspeedGui = nil
local fovGui = nil
local timeGui = nil

-- =============================================
-- КАМЕРА (Third Person + Aimbot)
-- =============================================

local thirdPersonDist = 12
local thirdPersonOffset = Vector3.new(0, 2, 0)
local thirdPersonConn = nil
local thirdPersonCharAddedConn = nil
local aimbotTargetPosition = nil

local function makeCharacterVisible(char)
    if not char then return end
    local fpAccessory = char:FindFirstChild("FirstPersonAccessory")
    if fpAccessory then fpAccessory:Destroy() end
    for _, part in ipairs(char:GetDescendants()) do
        if part:IsA("BasePart") then part.LocalTransparencyModifier = 0 end
    end
    for _, acc in ipairs(char:GetChildren()) do
        if acc:IsA("Accessory") then
            local handle = acc:FindFirstChild("Handle")
            if handle then handle.LocalTransparencyModifier = 0 end
        end
    end
end

local function enableThirdPerson()
    local char = LocalPlayer.Character
    if not char then return end
    local hum = char:FindFirstChildOfClass("Humanoid")
    if not hum then return end
    makeCharacterVisible(char)
    thirdPersonCharAddedConn = LocalPlayer.CharacterAdded:Connect(function(newChar)
        newChar:WaitForChild("Humanoid")
        task.wait(0.5)
        makeCharacterVisible(newChar)
    end)
    workspace.CurrentCamera.CameraType = Enum.CameraType.Custom
    workspace.CurrentCamera.CameraSubject = hum
    thirdPersonConn = RunService.RenderStepped:Connect(function()
        local cam = workspace.CurrentCamera
        local char2 = LocalPlayer.Character
        if not char2 then return end
        local hum2 = char2:FindFirstChildOfClass("Humanoid")
        local root2 = char2:FindFirstChild("HumanoidRootPart")
        if not hum2 or not root2 then return end
        if cam.CameraType ~= Enum.CameraType.Custom then cam.CameraType = Enum.CameraType.Custom end
        if cam.CameraSubject ~= hum2 then cam.CameraSubject = hum2 end
        makeCharacterVisible(char2)
        local headPos = root2.Position + thirdPersonOffset
        local camDir = cam.CFrame.LookVector
        local newCamPos = headPos - camDir * thirdPersonDist
        local lookAt = aimbotTargetPosition or headPos
        cam.CFrame = CFrame.new(newCamPos, lookAt)
    end)
end

local function disableThirdPerson()
    if thirdPersonConn then thirdPersonConn:Disconnect(); thirdPersonConn = nil end
    if thirdPersonCharAddedConn then thirdPersonCharAddedConn:Disconnect(); thirdPersonCharAddedConn = nil end
    local cam = workspace.CurrentCamera
    cam.CameraType = Enum.CameraType.Custom
    cam.CameraSubject = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
    local char = LocalPlayer.Character
    if char then
        for _, part in ipairs(char:GetDescendants()) do
            if part:IsA("BasePart") then part.LocalTransparencyModifier = 1 end
        end
    end
end

local function findClosestToCenter()
    local cam = workspace.CurrentCamera
    if not cam then return nil end
    local mousePos = UserInputService:GetMouseLocation()
    local center = Vector2.new(mousePos.X, mousePos.Y)
    local closest, closestDist = nil, states.aimbotFOV
    for _, player in ipairs(Players:GetPlayers()) do
        if player ~= LocalPlayer then
            local char = player.Character
            if char then
                local head = char:FindFirstChild("Head")
                local hum = char:FindFirstChildOfClass("Humanoid")
                if head and hum and hum.Health > 0 then
                    local screenPos, onScreen = cam:WorldToScreenPoint(head.Position)
                    if onScreen and screenPos.Z > 0 then
                        local dist = (center - Vector2.new(screenPos.X, screenPos.Y)).Magnitude
                        if dist < closestDist then closest = head; closestDist = dist end
                    end
                end
            end
        end
    end
    return closest
end

local function startAimbot()
    states.aimbotConn = RunService.RenderStepped:Connect(function()
        if not states.aimbot then aimbotTargetPosition = nil; return end
        local target = findClosestToCenter()
        if target then
            states.aimbotTarget = target
            aimbotTargetPosition = target.Position
            if not states.thirdperson then
                local cam = workspace.CurrentCamera
                if cam then
                    local camPos = cam.CFrame.Position
                    local targetCFrame = CFrame.new(camPos, target.Position)
                    cam.CFrame = cam.CFrame:Lerp(targetCFrame, states.aimbotSmoothness)
                end
            end
        else
            states.aimbotTarget = nil
            aimbotTargetPosition = nil
        end
    end)
end

local function stopAimbot()
    if states.aimbotConn then states.aimbotConn:Disconnect(); states.aimbotConn = nil end
    states.aimbotTarget = nil
    aimbotTargetPosition = nil
end

-- =============================================
-- AUTOAIM
-- =============================================

local function startAutoaim()
    states.autoaimConn = RunService.Heartbeat:Connect(function()
        if not states.autoaim then return end
        local now = tick()
        if now - states.lastAutoaimShot < states.autoaimDelay then return end
        local target = findClosestToCenter()
        if target then
            local char = LocalPlayer.Character
            if not char then return end
            local root = char:FindFirstChild("HumanoidRootPart")
            if not root then return end
            local rayParams = RaycastParams.new()
            rayParams.FilterType = Enum.RaycastFilterType.Exclude
            rayParams.FilterDescendantsInstances = {char}
            local direction = (target.Position - root.Position).Unit * 500
            local rayResult = workspace:Raycast(root.Position, direction, rayParams)
            local canShoot = false
            if rayResult and rayResult.Instance then
                local hitChar = rayResult.Instance:FindFirstAncestorOfClass("Model")
                if hitChar and hitChar == target.Parent then canShoot = true end
            elseif not rayResult then
                canShoot = true
            end
            if canShoot then
                states.lastAutoaimShot = now
                pcall(function()
                    VirtualUser:ClickButton1(Vector2.new(UserInputService:GetMouseLocation().X, UserInputService:GetMouseLocation().Y))
                end)
            end
        end
    end)
end

local function stopAutoaim()
    if states.autoaimConn then states.autoaimConn:Disconnect(); states.autoaimConn = nil end
end

-- =============================================
-- FRECAM С ПРАВОЙ КНОПКОЙ МЫШИ
-- =============================================

local function startFreecam()
    local char = LocalPlayer.Character
    if not char then return end
    local root = char:FindFirstChild("HumanoidRootPart")
    if not root then return end
    
    local cam = workspace.CurrentCamera
    cam.CameraType = Enum.CameraType.Scriptable
    cam.CFrame = root.CFrame + Vector3.new(0, 5, 10)
    
    local yaw = 0
    local pitch = 0
    
    local _, y, _ = cam.CFrame:ToEulerAnglesYXZ()
    yaw = y
    pitch = 0
    
    local isRightMouseDown = false
    local lastMousePos = Vector2.new(0, 0)
    local mouseSensitivity = 0.003
    
    states.freecamConn = RunService.RenderStepped:Connect(function(dt)
        if not states.freecam then return end
        
        local moveDir = Vector3.zero
        if UserInputService:IsKeyDown(Enum.KeyCode.W) then moveDir += cam.CFrame.LookVector end
        if UserInputService:IsKeyDown(Enum.KeyCode.S) then moveDir -= cam.CFrame.LookVector end
        if UserInputService:IsKeyDown(Enum.KeyCode.A) then moveDir -= cam.CFrame.RightVector end
        if UserInputService:IsKeyDown(Enum.KeyCode.D) then moveDir += cam.CFrame.RightVector end
        if UserInputService:IsKeyDown(Enum.KeyCode.Space) then moveDir += Vector3.yAxis end
        if UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) then moveDir -= Vector3.yAxis end
        
        if moveDir.Magnitude > 0 then
            moveDir = moveDir.Unit * states.freecamSpeed * dt
            cam.CFrame = cam.CFrame + moveDir
        end
        
        if isRightMouseDown then
            local currentMousePos = UserInputService:GetMouseLocation()
            local delta = currentMousePos - lastMousePos
            
            yaw = yaw - delta.X * mouseSensitivity
            pitch = math.clamp(pitch - delta.Y * mouseSensitivity, -math.pi/2 + 0.01, math.pi/2 - 0.01)
            
            local rotation = CFrame.Angles(pitch, yaw, 0)
            cam.CFrame = CFrame.new(cam.CFrame.Position) * rotation
            
            lastMousePos = currentMousePos
        end
    end)
    
    states.freecamMouseConn = UserInputService.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton2 then
            isRightMouseDown = true
            lastMousePos = UserInputService:GetMouseLocation()
        end
    end)
    
    UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton2 then
            isRightMouseDown = false
        end
    end)
end

local function stopFreecam()
    if states.freecamConn then
        states.freecamConn:Disconnect()
        states.freecamConn = nil
    end
    if states.freecamMouseConn then
        states.freecamMouseConn:Disconnect()
        states.freecamMouseConn = nil
    end
    local cam = workspace.CurrentCamera
    cam.CameraType = Enum.CameraType.Custom
    local char = LocalPlayer.Character
    if char then
        local hum = char:FindFirstChildOfClass("Humanoid")
        if hum then cam.CameraSubject = hum end
    end
end

-- =============================================
-- НОВЫЕ ФУНКЦИИ
-- =============================================

-- Chat Spy (чтение чата других)
local function startChatSpy()
    states.chatspyGui = Instance.new("ScreenGui")
    states.chatspyGui.Name = "MAYAMI_ChatSpy"
    states.chatspyGui.ResetOnSpawn = false
    states.chatspyGui.IgnoreGuiInset = true
    states.chatspyGui.DisplayOrder = 1500
    states.chatspyGui.Parent = CoreGui
    
    local frame = Instance.new("Frame")
    frame.Size = UDim2.new(0, 300, 0, 200)
    frame.Position = UDim2.new(0, 10, 1, -210)
    frame.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
    frame.BackgroundTransparency = 0.3
    frame.BorderSizePixel = 1
    frame.BorderColor3 = Color3.fromRGB(255, 0, 0)
    frame.Parent = states.chatspyGui
    
    local title = Instance.new("TextLabel")
    title.Size = UDim2.new(1, 0, 0, 20)
    title.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
    title.Text = "Chat Spy"
    title.TextColor3 = Color3.fromRGB(255, 255, 255)
    title.TextSize = 12
    title.Font = Enum.Font.Code
    title.Parent = frame
    
    local scroll = Instance.new("ScrollingFrame")
    scroll.Size = UDim2.new(1, -10, 1, -30)
    scroll.Position = UDim2.new(0, 5, 0, 25)
    scroll.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
    scroll.BackgroundTransparency = 0.5
    scroll.BorderSizePixel = 0
    scroll.ScrollBarThickness = 3
    scroll.CanvasSize = UDim2.new(0, 0, 0, 0)
    scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
    scroll.Parent = frame
    
    local layout = Instance.new("UIListLayout")
    layout.Padding = UDim.new(0, 2)
    layout.Parent = scroll
    
    states.chatspyConn = game:GetService("ReplicatedStorage").DefaultChatSystemChatEvents.OnMessageDoneFiltering.OnClientEvent:Connect(function(messageData)
        if messageData.SpeakerUserId ~= LocalPlayer.UserId then
            local label = Instance.new("TextLabel")
            label.Size = UDim2.new(1, 0, 0, 20)
            label.BackgroundTransparency = 1
            label.Text = messageData.FromSpeaker .. ": " .. messageData.Message
            label.TextColor3 = Color3.fromRGB(255, 255, 100)
            label.TextSize = 11
            label.Font = Enum.Font.Code
            label.TextXAlignment = Enum.TextXAlignment.Left
            label.Parent = scroll
        end
    end)
end

local function stopChatSpy()
    if states.chatspyConn then states.chatspyConn:Disconnect(); states.chatspyConn = nil end
    if states.chatspyGui then states.chatspyGui:Destroy(); states.chatspyGui = nil end
end

-- Night Vision
local function startNightVision()
    states.nightvisionObj = Instance.new("ColorCorrectionEffect")
    states.nightvisionObj.Brightness = 0.3
    states.nightvisionObj.Contrast = 0.3
    states.nightvisionObj.Saturation = -0.3
    states.nightvisionObj.TintColor = Color3.fromRGB(150, 255, 150)
    states.nightvisionObj.Parent = Lighting
end

local function stopNightVision()
    if states.nightvisionObj then
        states.nightvisionObj:Destroy()
        states.nightvisionObj = nil
    end
end

-- =============================================
-- SPECTATE (ИСПРАВЛЕНО)
-- =============================================

local function stopSpectate()
    states.spectate = false
    states.spectateTarget = nil
    if states.spectateConn then
        states.spectateConn:Disconnect()
        states.spectateConn = nil
    end
    local char = LocalPlayer.Character
    if char then
        local hum = char:FindFirstChildOfClass("Humanoid")
        if hum then
            workspace.CurrentCamera.CameraSubject = hum
            workspace.CurrentCamera.CameraType = Enum.CameraType.Custom
        end
    end
end

local function startSpectate(targetPlayer)
    stopSpectate()
    states.spectate = true
    states.spectateTarget = targetPlayer
    
    states.spectateConn = RunService.RenderStepped:Connect(function()
        if not states.spectate or not states.spectateTarget then return end
        local targetChar = states.spectateTarget.Character
        if not targetChar then return end
        local targetRoot = targetChar:FindFirstChild("HumanoidRootPart")
        local targetHum = targetChar:FindFirstChildOfClass("Humanoid")
        if targetRoot and targetHum then
            workspace.CurrentCamera.CameraSubject = targetHum
            workspace.CurrentCamera.CameraType = Enum.CameraType.Follow
        end
    end)
end

local function openSpectateList()
    if spectateGui then spectateGui:Destroy() end
    
    spectateGui = Instance.new("ScreenGui")
    spectateGui.Name = "MAYAMI_Spectate"
    spectateGui.ResetOnSpawn = false
    spectateGui.IgnoreGuiInset = true
    spectateGui.DisplayOrder = 2000
    spectateGui.Parent = CoreGui
    
    local listFrame = Instance.new("Frame")
    listFrame.Size = UDim2.new(0, 250, 0, 330)
    listFrame.Position = UDim2.new(0.5, -125, 0.5, -165)
    listFrame.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
    listFrame.BorderSizePixel = 2
    listFrame.BorderColor3 = Color3.fromRGB(255, 0, 0)
    listFrame.Active = true
    listFrame.Draggable = true
    listFrame.Parent = spectateGui
    
    local listTitle = Instance.new("TextLabel")
    listTitle.Size = UDim2.new(1, -30, 0, 30)
    listTitle.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
    listTitle.Text = "Spectate Player"
    listTitle.TextColor3 = Color3.fromRGB(255, 255, 255)
    listTitle.TextSize = 14
    listTitle.Font = Enum.Font.Code
    listTitle.BorderSizePixel = 2
    listTitle.BorderColor3 = Color3.fromRGB(255, 0, 0)
    listTitle.Parent = listFrame
    
    local closeBtn = Instance.new("TextButton")
    closeBtn.Size = UDim2.new(0, 30, 0, 30)
    closeBtn.Position = UDim2.new(1, -30, 0, 0)
    closeBtn.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
    closeBtn.Text = "X"
    closeBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
    closeBtn.TextSize = 14
    closeBtn.Font = Enum.Font.Code
    closeBtn.BorderSizePixel = 2
    closeBtn.BorderColor3 = Color3.fromRGB(255, 0, 0)
    closeBtn.Parent = listFrame
    closeBtn.MouseButton1Click:Connect(function()
        stopSpectate()
        if spectateGui then spectateGui:Destroy() end
        spectateGui = nil
    end)
    
    local stopBtn = Instance.new("TextButton")
    stopBtn.Size = UDim2.new(1, -10, 0, 30)
    stopBtn.Position = UDim2.new(0, 5, 0, 35)
    stopBtn.BackgroundColor3 = Color3.fromRGB(150, 0, 0)
    stopBtn.Text = "STOP SPECTATING"
    stopBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
    stopBtn.TextSize = 12
    stopBtn.Font = Enum.Font.Code
    stopBtn.BorderSizePixel = 2
    stopBtn.BorderColor3 = Color3.fromRGB(255, 0, 0)
    stopBtn.Parent = listFrame
    stopBtn.MouseButton1Click:Connect(function()
        stopSpectate()
    end)
    
    local listScroll = Instance.new("ScrollingFrame")
    listScroll.Size = UDim2.new(1, -10, 1, -75)
    listScroll.Position = UDim2.new(0, 5, 0, 70)
    listScroll.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
    listScroll.BorderSizePixel = 2
    listScroll.BorderColor3 = Color3.fromRGB(255, 0, 0)
    listScroll.ScrollBarThickness = 4
    listScroll.Parent = listFrame
    
    local listLayout = Instance.new("UIListLayout")
    listLayout.Padding = UDim.new(0, 3)
    listLayout.Parent = listScroll
    
    for _, player in ipairs(Players:GetPlayers()) do
        if player ~= LocalPlayer then
            local isSpectating = states.spectateTarget == player
            local pBtn = Instance.new("TextButton")
            pBtn.Size = UDim2.new(1, -10, 0, 30)
            pBtn.BackgroundColor3 = isSpectating and Color3.fromRGB(80, 0, 0) or Color3.fromRGB(0, 0, 0)
            pBtn.Text = player.Name .. (isSpectating and " [WATCHING]" or "")
            pBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
            pBtn.TextSize = 11
            pBtn.Font = Enum.Font.Code
            pBtn.BorderSizePixel = 2
            pBtn.BorderColor3 = Color3.fromRGB(255, 0, 0)
            pBtn.Parent = listScroll
            
            pBtn.MouseButton1Click:Connect(function()
                if isSpectating then
                    stopSpectate()
                else
                    startSpectate(player)
                end
                openSpectateList()
            end)
        end
    end
    listScroll.CanvasSize = UDim2.new(0, 0, 0, listLayout.AbsoluteContentSize.Y + 10)
end

-- =============================================
-- ОСТАЛЬНЫЕ ФУНКЦИИ
-- =============================================

local function openChatSpamWindow()
    if chatspamGui then chatspamGui:Destroy() end
    
    chatspamGui = Instance.new("ScreenGui")
    chatspamGui.Name = "MAYAMI_ChatSpam"
    chatspamGui.ResetOnSpawn = false
    chatspamGui.IgnoreGuiInset = true
    chatspamGui.DisplayOrder = 2000
    chatspamGui.Parent = CoreGui
    
    local frame = Instance.new("Frame")
    frame.Size = UDim2.new(0, 300, 0, 120)
    frame.Position = UDim2.new(0.5, -150, 0.5, -60)
    frame.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
    frame.BorderSizePixel = 2
    frame.BorderColor3 = Color3.fromRGB(255, 0, 0)
    frame.Active = true
    frame.Draggable = true
    frame.Parent = chatspamGui
    
    local title = Instance.new("TextLabel")
    title.Size = UDim2.new(1, -30, 0, 30)
    title.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
    title.Text = "Chat Spammer"
    title.TextColor3 = Color3.fromRGB(255, 255, 255)
    title.TextSize = 14
    title.Font = Enum.Font.Code
    title.BorderSizePixel = 2
    title.BorderColor3 = Color3.fromRGB(255, 0, 0)
    title.Parent = frame
    
    local closeBtn = Instance.new("TextButton")
    closeBtn.Size = UDim2.new(0, 30, 0, 30)
    closeBtn.Position = UDim2.new(1, -30, 0, 0)
    closeBtn.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
    closeBtn.Text = "X"
    closeBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
    closeBtn.TextSize = 14
    closeBtn.Font = Enum.Font.Code
    closeBtn.BorderSizePixel = 2
    closeBtn.BorderColor3 = Color3.fromRGB(255, 0, 0)
    closeBtn.Parent = frame
    closeBtn.MouseButton1Click:Connect(function()
        if chatspamGui then chatspamGui:Destroy() end
        chatspamGui = nil
    end)
    
    local textBox = Instance.new("TextBox")
    textBox.Size = UDim2.new(1, -20, 0, 35)
    textBox.Position = UDim2.new(0, 10, 0, 40)
    textBox.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
    textBox.Text = states.spamMessage
    textBox.PlaceholderText = "Enter message..."
    textBox.PlaceholderColor3 = Color3.fromRGB(150, 150, 150)
    textBox.TextColor3 = Color3.fromRGB(255, 255, 255)
    textBox.TextSize = 14
    textBox.Font = Enum.Font.Code
    textBox.BorderSizePixel = 2
    textBox.BorderColor3 = Color3.fromRGB(255, 0, 0)
    textBox.ClearTextOnFocus = false
    textBox.Parent = frame
    
    local startBtn = Instance.new("TextButton")
    startBtn.Size = UDim2.new(0.5, -5, 0, 30)
    startBtn.Position = UDim2.new(0, 10, 0, 82)
    startBtn.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
    startBtn.Text = "Start"
    startBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
    startBtn.TextSize = 13
    startBtn.Font = Enum.Font.Code
    startBtn.BorderSizePixel = 2
    startBtn.BorderColor3 = Color3.fromRGB(255, 0, 0)
    startBtn.Parent = frame
    
    local stopBtn = Instance.new("TextButton")
    stopBtn.Size = UDim2.new(0.5, -5, 0, 30)
    stopBtn.Position = UDim2.new(0.5, 0, 0, 82)
    stopBtn.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
    stopBtn.Text = "Stop"
    stopBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
    stopBtn.TextSize = 13
    stopBtn.Font = Enum.Font.Code
    stopBtn.BorderSizePixel = 2
    stopBtn.BorderColor3 = Color3.fromRGB(255, 0, 0)
    stopBtn.Parent = frame
    
    startBtn.MouseButton1Click:Connect(function()
        states.spamMessage = textBox.Text
        states.chatspam = true
        states.chatspamConn = task.spawn(function()
            while states.chatspam do
                task.wait(0.5)
                pcall(function()
                    game:GetService("ReplicatedStorage").DefaultChatSystemChatEvents.SayMessageRequest:FireServer(states.spamMessage, "All")
                end)
            end
        end)
    end)
    
    stopBtn.MouseButton1Click:Connect(function()
        states.chatspam = false
        if states.chatspamConn then task.cancel(states.chatspamConn); states.chatspamConn = nil end
    end)
end

local function startFireEffect()
    local char = LocalPlayer.Character
    if not char then return end
    local root = char:FindFirstChild("HumanoidRootPart")
    if not root then return end
    
    states.fireParticle = Instance.new("ParticleEmitter")
    states.fireParticle.Texture = "rbxassetid://241876428"
    states.fireParticle.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 100, 0)),
        ColorSequenceKeypoint.new(0.5, Color3.fromRGB(255, 50, 0)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 0, 0))
    })
    states.fireParticle.Size = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 1),
        NumberSequenceKeypoint.new(1, 3)
    })
    states.fireParticle.Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 0),
        NumberSequenceKeypoint.new(1, 1)
    })
    states.fireParticle.Lifetime = NumberRange.new(0.5, 1)
    states.fireParticle.Rate = 100
    states.fireParticle.Speed = NumberRange.new(2, 5)
    states.fireParticle.SpreadAngle = Vector2.new(180, 180)
    states.fireParticle.Parent = root
end

local function stopFireEffect()
    if states.fireParticle then
        states.fireParticle:Destroy()
        states.fireParticle = nil
    end
end

local function startAntiKick()
    states.antikickConn = LocalPlayer.OnTeleport:Connect(function()
        task.wait(0.1)
    end)
end

local function stopAntiKick()
    if states.antikickConn then states.antikickConn:Disconnect(); states.antikickConn = nil end
end

local function openFlySpeedSlider()
    if flyspeedGui then flyspeedGui:Destroy() end
    
    flyspeedGui = Instance.new("ScreenGui")
    flyspeedGui.Name = "MAYAMI_FlySpeed"
    flyspeedGui.ResetOnSpawn = false
    flyspeedGui.IgnoreGuiInset = true
    flyspeedGui.DisplayOrder = 2000
    flyspeedGui.Parent = CoreGui
    
    local frame = Instance.new("Frame")
    frame.Size = UDim2.new(0, 320, 0, 150)
    frame.Position = UDim2.new(0.5, -160, 0.5, -75)
    frame.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
    frame.BorderSizePixel = 2
    frame.BorderColor3 = Color3.fromRGB(255, 0, 0)
    frame.Active = true
    frame.Draggable = true
    frame.Parent = flyspeedGui
    
    local title = Instance.new("TextLabel")
    title.Size = UDim2.new(1, -30, 0, 30)
    title.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
    title.Text = "Fly Speed Slider"
    title.TextColor3 = Color3.fromRGB(255, 255, 255)
    title.TextSize = 14
    title.Font = Enum.Font.Code
    title.BorderSizePixel = 2
    title.BorderColor3 = Color3.fromRGB(255, 0, 0)
    title.Parent = frame
    
    local closeBtn = Instance.new("TextButton")
    closeBtn.Size = UDim2.new(0, 30, 0, 30)
    closeBtn.Position = UDim2.new(1, -30, 0, 0)
    closeBtn.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
    closeBtn.Text = "X"
    closeBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
    closeBtn.TextSize = 14
    closeBtn.Font = Enum.Font.Code
    closeBtn.BorderSizePixel = 2
    closeBtn.BorderColor3 = Color3.fromRGB(255, 0, 0)
    closeBtn.Parent = frame
    closeBtn.MouseButton1Click:Connect(function()
        if flyspeedGui then flyspeedGui:Destroy() end
        flyspeedGui = nil
    end)
    
    local valueLabel = Instance.new("TextLabel")
    valueLabel.Size = UDim2.new(1, -20, 0, 30)
    valueLabel.Position = UDim2.new(0, 10, 0, 40)
    valueLabel.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
    valueLabel.Text = "Speed: " .. states.flySpeed
    valueLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
    valueLabel.TextSize = 14
    valueLabel.Font = Enum.Font.Code
    valueLabel.BorderSizePixel = 2
    valueLabel.BorderColor3 = Color3.fromRGB(255, 0, 0)
    valueLabel.Parent = frame
    
    local track = Instance.new("Frame")
    track.Size = UDim2.new(1, -40, 0, 12)
    track.Position = UDim2.new(0, 20, 0, 85)
    track.BackgroundColor3 = Color3.fromRGB(30, 0, 0)
    track.BorderSizePixel = 1
    track.BorderColor3 = Color3.fromRGB(255, 0, 0)
    track.Parent = frame
    
    local initialRel = (states.flySpeed - 10) / (200 - 10)
    local fill = Instance.new("Frame")
    fill.Size = UDim2.new(initialRel, 0, 1, 0)
    fill.BackgroundColor3 = Color3.fromRGB(200, 0, 0)
    fill.BorderSizePixel = 0
    fill.Parent = track
    
    local knob = Instance.new("Frame")
    knob.Size = UDim2.new(0, 18, 0, 18)
    knob.Position = UDim2.new(initialRel, -9, 0.5, -9)
    knob.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    knob.BorderSizePixel = 1
    knob.BorderColor3 = Color3.fromRGB(255, 0, 0)
    knob.Parent = track
    
    local isDragging = false
    
    local function updateSlider(mouseX)
        local trackAbsPos = track.AbsolutePosition.X
        local trackAbsSize = track.AbsoluteSize.X
        local relative = math.clamp((mouseX - trackAbsPos) / trackAbsSize, 0, 1)
        local speed = math.floor(10 + (200 - 10) * relative)
        
        fill.Size = UDim2.new(relative, 0, 1, 0)
        knob.Position = UDim2.new(relative, -9, 0.5, -9)
        valueLabel.Text = "Speed: " .. speed
        
        states.flySpeed = speed
    end
    
    knob.InputBegan:Connect(function(input) if input.UserInputType == Enum.UserInputType.MouseButton1 then isDragging = true end end)
    track.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 then isDragging = true; updateSlider(input.Position.X) end
    end)
    UserInputService.InputEnded:Connect(function(input) if input.UserInputType == Enum.UserInputType.MouseButton1 then isDragging = false end end)
    UserInputService.InputChanged:Connect(function(input)
        if isDragging and input.UserInputType == Enum.UserInputType.MouseMovement then updateSlider(input.Position.X) end
    end)
end

local function removeNameTag()
    if states.nameTag then
        states.nameTag:Destroy()
        states.nameTag = nil
    end
end

local function createNameTag(text)
    removeNameTag()
    local char = LocalPlayer.Character
    if not char then return end
    local head = char:FindFirstChild("Head")
    if not head then return end
    
    local billboard = Instance.new("BillboardGui")
    billboard.Name = "MAYAMI_NameTag"
    billboard.Size = UDim2.new(0, 200, 0, 40)
    billboard.StudsOffset = Vector3.new(0, 3, 0)
    billboard.AlwaysOnTop = true
    billboard.MaxDistance = 100
    billboard.Parent = head
    
    local textLabel = Instance.new("TextLabel")
    textLabel.Size = UDim2.new(1, 0, 1, 0)
    textLabel.BackgroundTransparency = 1
    textLabel.Text = text
    textLabel.TextColor3 = Color3.fromRGB(255, 0, 0)
    textLabel.TextSize = 20
    textLabel.Font = Enum.Font.Code
    textLabel.TextStrokeTransparency = 0.3
    textLabel.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
    textLabel.Parent = billboard
    
    states.nameTag = billboard
end

local function openNameChangeWindow()
    if nameChangeGui then nameChangeGui:Destroy() end
    
    nameChangeGui = Instance.new("ScreenGui")
    nameChangeGui.Name = "MAYAMI_NameChange"
    nameChangeGui.ResetOnSpawn = false
    nameChangeGui.IgnoreGuiInset = true
    nameChangeGui.DisplayOrder = 2000
    nameChangeGui.Parent = CoreGui
    
    local frame = Instance.new("Frame")
    frame.Size = UDim2.new(0, 300, 0, 120)
    frame.Position = UDim2.new(0.5, -150, 0.5, -60)
    frame.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
    frame.BorderSizePixel = 2
    frame.BorderColor3 = Color3.fromRGB(255, 0, 0)
    frame.Active = true
    frame.Draggable = true
    frame.Parent = nameChangeGui
    
    local title = Instance.new("TextLabel")
    title.Size = UDim2.new(1, -30, 0, 30)
    title.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
    title.Text = "Change Name Tag"
    title.TextColor3 = Color3.fromRGB(255, 255, 255)
    title.TextSize = 14
    title.Font = Enum.Font.Code
    title.BorderSizePixel = 2
    title.BorderColor3 = Color3.fromRGB(255, 0, 0)
    title.Parent = frame
    
    local closeBtn = Instance.new("TextButton")
    closeBtn.Size = UDim2.new(0, 30, 0, 30)
    closeBtn.Position = UDim2.new(1, -30, 0, 0)
    closeBtn.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
    closeBtn.Text = "X"
    closeBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
    closeBtn.TextSize = 14
    closeBtn.Font = Enum.Font.Code
    closeBtn.BorderSizePixel = 2
    closeBtn.BorderColor3 = Color3.fromRGB(255, 0, 0)
    closeBtn.Parent = frame
    closeBtn.MouseButton1Click:Connect(function()
        if nameChangeGui then nameChangeGui:Destroy() end
        nameChangeGui = nil
    end)
    
    local textBox = Instance.new("TextBox")
    textBox.Size = UDim2.new(1, -20, 0, 35)
    textBox.Position = UDim2.new(0, 10, 0, 40)
    textBox.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
    textBox.Text = ""
    textBox.PlaceholderText = "Enter name..."
    textBox.PlaceholderColor3 = Color3.fromRGB(150, 150, 150)
    textBox.TextColor3 = Color3.fromRGB(255, 255, 255)
    textBox.TextSize = 14
    textBox.Font = Enum.Font.Code
    textBox.BorderSizePixel = 2
    textBox.BorderColor3 = Color3.fromRGB(255, 0, 0)
    textBox.ClearTextOnFocus = false
    textBox.Parent = frame
    
    local applyBtn = Instance.new("TextButton")
    applyBtn.Size = UDim2.new(0.5, -5, 0, 30)
    applyBtn.Position = UDim2.new(0, 10, 0, 82)
    applyBtn.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
    applyBtn.Text = "Apply"
    applyBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
    applyBtn.TextSize = 13
    applyBtn.Font = Enum.Font.Code
    applyBtn.BorderSizePixel = 2
    applyBtn.BorderColor3 = Color3.fromRGB(255, 0, 0)
    applyBtn.Parent = frame
    
    local cancelBtn = Instance.new("TextButton")
    cancelBtn.Size = UDim2.new(0.5, -5, 0, 30)
    cancelBtn.Position = UDim2.new(0.5, 0, 0, 82)
    cancelBtn.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
    cancelBtn.Text = "Cancel"
    cancelBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
    cancelBtn.TextSize = 13
    cancelBtn.Font = Enum.Font.Code
    cancelBtn.BorderSizePixel = 2
    cancelBtn.BorderColor3 = Color3.fromRGB(255, 0, 0)
    cancelBtn.Parent = frame
    
    local function applyName()
        local text = textBox.Text:sub(1, 30)
        if text ~= "" then
            createNameTag(text)
            if nameChangeGui then nameChangeGui:Destroy() end
            nameChangeGui = nil
        end
    end
    
    applyBtn.MouseButton1Click:Connect(applyName)
    cancelBtn.MouseButton1Click:Connect(function()
        if nameChangeGui then nameChangeGui:Destroy() end
        nameChangeGui = nil
    end)
    
    textBox.FocusLost:Connect(function(enterPressed)
        if enterPressed then applyName() end
    end)
    
    task.wait(0.1)
    textBox:CaptureFocus()
end

local function createSliderWindow(title, minVal, maxVal, defaultVal, sliderType)
    if sliderType == "speed" and states.speedSliderGui then
        states.speedSliderGui:Destroy()
        states.speedSliderGui = nil
        states.speedSliderOpen = false
        return
    end
    if sliderType == "jump" and states.jumpSliderGui then
        states.jumpSliderGui:Destroy()
        states.jumpSliderGui = nil
        states.jumpSliderOpen = false
        return
    end
    
    local sliderGui = Instance.new("ScreenGui")
    sliderGui.Name = "MAYAMI_" .. title:gsub(" ", "")
    sliderGui.ResetOnSpawn = false
    sliderGui.IgnoreGuiInset = true
    sliderGui.DisplayOrder = 2000
    sliderGui.Parent = CoreGui
    
    if sliderType == "speed" then states.speedSliderGui = sliderGui; states.speedSliderOpen = true
    else states.jumpSliderGui = sliderGui; states.jumpSliderOpen = true end
    
    local sliderFrame = Instance.new("Frame")
    sliderFrame.Size = UDim2.new(0, 320, 0, 150)
    sliderFrame.Position = UDim2.new(0.5, -160, 0.5, -75)
    sliderFrame.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
    sliderFrame.BorderSizePixel = 2
    sliderFrame.BorderColor3 = Color3.fromRGB(255, 0, 0)
    sliderFrame.Active = true
    sliderFrame.Draggable = true
    sliderFrame.Parent = sliderGui
    
    local sliderTitle = Instance.new("TextLabel")
    sliderTitle.Size = UDim2.new(1, -30, 0, 30)
    sliderTitle.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
    sliderTitle.Text = title
    sliderTitle.TextColor3 = Color3.fromRGB(255, 255, 255)
    sliderTitle.TextSize = 14
    sliderTitle.Font = Enum.Font.Code
    sliderTitle.BorderSizePixel = 2
    sliderTitle.BorderColor3 = Color3.fromRGB(255, 0, 0)
    sliderTitle.Parent = sliderFrame
    
    local closeBtn = Instance.new("TextButton")
    closeBtn.Size = UDim2.new(0, 30, 0, 30)
    closeBtn.Position = UDim2.new(1, -30, 0, 0)
    closeBtn.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
    closeBtn.Text = "X"
    closeBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
    closeBtn.TextSize = 14
    closeBtn.Font = Enum.Font.Code
    closeBtn.BorderSizePixel = 2
    closeBtn.BorderColor3 = Color3.fromRGB(255, 0, 0)
    closeBtn.Parent = sliderFrame
    
    local valueLabel = Instance.new("TextLabel")
    valueLabel.Size = UDim2.new(1, -20, 0, 30)
    valueLabel.Position = UDim2.new(0, 10, 0, 40)
    valueLabel.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
    valueLabel.Text = "Value: " .. defaultVal
    valueLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
    valueLabel.TextSize = 14
    valueLabel.Font = Enum.Font.Code
    valueLabel.BorderSizePixel = 2
    valueLabel.BorderColor3 = Color3.fromRGB(255, 0, 0)
    valueLabel.Parent = sliderFrame
    
    local track = Instance.new("Frame")
    track.Size = UDim2.new(1, -40, 0, 12)
    track.Position = UDim2.new(0, 20, 0, 85)
    track.BackgroundColor3 = Color3.fromRGB(30, 0, 0)
    track.BorderSizePixel = 1
    track.BorderColor3 = Color3.fromRGB(255, 0, 0)
    track.Parent = sliderFrame
    
    local initialRel = (defaultVal - minVal) / (maxVal - minVal)
    local fill = Instance.new("Frame")
    fill.Size = UDim2.new(initialRel, 0, 1, 0)
    fill.BackgroundColor3 = Color3.fromRGB(200, 0, 0)
    fill.BorderSizePixel = 0
    fill.Parent = track
    
    local knob = Instance.new("Frame")
    knob.Size = UDim2.new(0, 18, 0, 18)
    knob.Position = UDim2.new(initialRel, -9, 0.5, -9)
    knob.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    knob.BorderSizePixel = 1
    knob.BorderColor3 = Color3.fromRGB(255, 0, 0)
    knob.Parent = track
    
    local isDragging = false
    
    local function updateSlider(mouseX)
        local trackAbsPos = track.AbsolutePosition.X
        local trackAbsSize = track.AbsoluteSize.X
        local relative = math.clamp((mouseX - trackAbsPos) / trackAbsSize, 0, 1)
        local value = math.floor(minVal + (maxVal - minVal) * relative)
        fill.Size = UDim2.new(relative, 0, 1, 0)
        knob.Position = UDim2.new(relative, -9, 0.5, -9)
        valueLabel.Text = "Value: " .. value
        if sliderType == "speed" then
            states.currentSpeed = value
            local char = LocalPlayer.Character
            if char then local hum = char:FindFirstChildOfClass("Humanoid"); if hum then hum.WalkSpeed = value end end
        else
            states.currentJump = value
            local char = LocalPlayer.Character
            if char then local hum = char:FindFirstChildOfClass("Humanoid"); if hum then hum.JumpPower = value end end
        end
    end
    
    knob.InputBegan:Connect(function(input) if input.UserInputType == Enum.UserInputType.MouseButton1 then isDragging = true end end)
    track.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 then isDragging = true; updateSlider(input.Position.X) end
    end)
    UserInputService.InputEnded:Connect(function(input) if input.UserInputType == Enum.UserInputType.MouseButton1 then isDragging = false end end)
    UserInputService.InputChanged:Connect(function(input)
        if isDragging and input.UserInputType == Enum.UserInputType.MouseMovement then updateSlider(input.Position.X) end
    end)
    closeBtn.MouseButton1Click:Connect(function()
        sliderGui:Destroy()
        if sliderType == "speed" then states.speedSliderGui = nil; states.speedSliderOpen = false
        else states.jumpSliderGui = nil; states.jumpSliderOpen = false end
    end)
end

local function openFOVChanger()
    if fovGui then fovGui:Destroy() end
    
    fovGui = Instance.new("ScreenGui")
    fovGui.Name = "MAYAMI_FOV"
    fovGui.ResetOnSpawn = false
    fovGui.IgnoreGuiInset = true
    fovGui.DisplayOrder = 2000
    fovGui.Parent = CoreGui
    
    local frame = Instance.new("Frame")
    frame.Size = UDim2.new(0, 320, 0, 150)
    frame.Position = UDim2.new(0.5, -160, 0.5, -75)
    frame.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
    frame.BorderSizePixel = 2
    frame.BorderColor3 = Color3.fromRGB(255, 0, 0)
    frame.Active = true
    frame.Draggable = true
    frame.Parent = fovGui
    
    local title = Instance.new("TextLabel")
    title.Size = UDim2.new(1, -30, 0, 30)
    title.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
    title.Text = "FOV Changer"
    title.TextColor3 = Color3.fromRGB(255, 255, 255)
    title.TextSize = 14
    title.Font = Enum.Font.Code
    title.BorderSizePixel = 2
    title.BorderColor3 = Color3.fromRGB(255, 0, 0)
    title.Parent = frame
    
    local closeBtn = Instance.new("TextButton")
    closeBtn.Size = UDim2.new(0, 30, 0, 30)
    closeBtn.Position = UDim2.new(1, -30, 0, 0)
    closeBtn.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
    closeBtn.Text = "X"
    closeBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
    closeBtn.TextSize = 14
    closeBtn.Font = Enum.Font.Code
    closeBtn.BorderSizePixel = 2
    closeBtn.BorderColor3 = Color3.fromRGB(255, 0, 0)
    closeBtn.Parent = frame
    closeBtn.MouseButton1Click:Connect(function()
        if fovGui then fovGui:Destroy() end
        fovGui = nil
    end)
    
    local valueLabel = Instance.new("TextLabel")
    valueLabel.Size = UDim2.new(1, -20, 0, 30)
    valueLabel.Position = UDim2.new(0, 10, 0, 40)
    valueLabel.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
    valueLabel.Text = "FOV: " .. workspace.CurrentCamera.FieldOfView
    valueLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
    valueLabel.TextSize = 14
    valueLabel.Font = Enum.Font.Code
    valueLabel.BorderSizePixel = 2
    valueLabel.BorderColor3 = Color3.fromRGB(255, 0, 0)
    valueLabel.Parent = frame
    
    local track = Instance.new("Frame")
    track.Size = UDim2.new(1, -40, 0, 12)
    track.Position = UDim2.new(0, 20, 0, 85)
    track.BackgroundColor3 = Color3.fromRGB(30, 0, 0)
    track.BorderSizePixel = 1
    track.BorderColor3 = Color3.fromRGB(255, 0, 0)
    track.Parent = frame
    
    local initialRel = (workspace.CurrentCamera.FieldOfView - 10) / (120 - 10)
    local fill = Instance.new("Frame")
    fill.Size = UDim2.new(initialRel, 0, 1, 0)
    fill.BackgroundColor3 = Color3.fromRGB(200, 0, 0)
    fill.BorderSizePixel = 0
    fill.Parent = track
    
    local knob = Instance.new("Frame")
    knob.Size = UDim2.new(0, 18, 0, 18)
    knob.Position = UDim2.new(initialRel, -9, 0.5, -9)
    knob.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    knob.BorderSizePixel = 1
    knob.BorderColor3 = Color3.fromRGB(255, 0, 0)
    knob.Parent = track
    
    local isDragging = false
    
    local function updateSlider(mouseX)
        local trackAbsPos = track.AbsolutePosition.X
        local trackAbsSize = track.AbsoluteSize.X
        local relative = math.clamp((mouseX - trackAbsPos) / trackAbsSize, 0, 1)
        local fov = math.floor(10 + (120 - 10) * relative)
        
        fill.Size = UDim2.new(relative, 0, 1, 0)
        knob.Position = UDim2.new(relative, -9, 0.5, -9)
        valueLabel.Text = "FOV: " .. fov
        
        workspace.CurrentCamera.FieldOfView = fov
    end
    
    knob.InputBegan:Connect(function(input) if input.UserInputType == Enum.UserInputType.MouseButton1 then isDragging = true end end)
    track.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 then isDragging = true; updateSlider(input.Position.X) end
    end)
    UserInputService.InputEnded:Connect(function(input) if input.UserInputType == Enum.UserInputType.MouseButton1 then isDragging = false end end)
    UserInputService.InputChanged:Connect(function(input)
        if isDragging and input.UserInputType == Enum.UserInputType.MouseMovement then updateSlider(input.Position.X) end
    end)
end

local function openTimeChanger()
    if timeGui then timeGui:Destroy() end
    
    timeGui = Instance.new("ScreenGui")
    timeGui.Name = "MAYAMI_Time"
    timeGui.ResetOnSpawn = false
    timeGui.IgnoreGuiInset = true
    timeGui.DisplayOrder = 2000
    timeGui.Parent = CoreGui
    
    local frame = Instance.new("Frame")
    frame.Size = UDim2.new(0, 320, 0, 150)
    frame.Position = UDim2.new(0.5, -160, 0.5, -75)
    frame.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
    frame.BorderSizePixel = 2
    frame.BorderColor3 = Color3.fromRGB(255, 0, 0)
    frame.Active = true
    frame.Draggable = true
    frame.Parent = timeGui
    
    local title = Instance.new("TextLabel")
    title.Size = UDim2.new(1, -30, 0, 30)
    title.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
    title.Text = "Time Changer"
    title.TextColor3 = Color3.fromRGB(255, 255, 255)
    title.TextSize = 14
    title.Font = Enum.Font.Code
    title.BorderSizePixel = 2
    title.BorderColor3 = Color3.fromRGB(255, 0, 0)
    title.Parent = frame
    
    local closeBtn = Instance.new("TextButton")
    closeBtn.Size = UDim2.new(0, 30, 0, 30)
    closeBtn.Position = UDim2.new(1, -30, 0, 0)
    closeBtn.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
    closeBtn.Text = "X"
    closeBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
    closeBtn.TextSize = 14
    closeBtn.Font = Enum.Font.Code
    closeBtn.BorderSizePixel = 2
    closeBtn.BorderColor3 = Color3.fromRGB(255, 0, 0)
    closeBtn.Parent = frame
    closeBtn.MouseButton1Click:Connect(function()
        if timeGui then timeGui:Destroy() end
        timeGui = nil
    end)
    
    local valueLabel = Instance.new("TextLabel")
    valueLabel.Size = UDim2.new(1, -20, 0, 30)
    valueLabel.Position = UDim2.new(0, 10, 0, 40)
    valueLabel.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
    valueLabel.Text = "Time: " .. string.format("%.1f", Lighting.ClockTime)
    valueLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
    valueLabel.TextSize = 14
    valueLabel.Font = Enum.Font.Code
    valueLabel.BorderSizePixel = 2
    valueLabel.BorderColor3 = Color3.fromRGB(255, 0, 0)
    valueLabel.Parent = frame
    
    local track = Instance.new("Frame")
    track.Size = UDim2.new(1, -40, 0, 12)
    track.Position = UDim2.new(0, 20, 0, 85)
    track.BackgroundColor3 = Color3.fromRGB(30, 0, 0)
    track.BorderSizePixel = 1
    track.BorderColor3 = Color3.fromRGB(255, 0, 0)
    track.Parent = frame
    
    local initialRel = Lighting.ClockTime / 24
    local fill = Instance.new("Frame")
    fill.Size = UDim2.new(initialRel, 0, 1, 0)
    fill.BackgroundColor3 = Color3.fromRGB(200, 0, 0)
    fill.BorderSizePixel = 0
    fill.Parent = track
    
    local knob = Instance.new("Frame")
    knob.Size = UDim2.new(0, 18, 0, 18)
    knob.Position = UDim2.new(initialRel, -9, 0.5, -9)
    knob.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    knob.BorderSizePixel = 1
    knob.BorderColor3 = Color3.fromRGB(255, 0, 0)
    knob.Parent = track
    
    local isDragging = false
    
    local function updateSlider(mouseX)
        local trackAbsPos = track.AbsolutePosition.X
        local trackAbsSize = track.AbsoluteSize.X
        local relative = math.clamp((mouseX - trackAbsPos) / trackAbsSize, 0, 1)
        local time = relative * 24
        
        fill.Size = UDim2.new(relative, 0, 1, 0)
        knob.Position = UDim2.new(relative, -9, 0.5, -9)
        valueLabel.Text = string.format("Time: %.1f", time)
        
        Lighting.ClockTime = time
    end
    
    knob.InputBegan:Connect(function(input) if input.UserInputType == Enum.UserInputType.MouseButton1 then isDragging = true end end)
    track.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 then isDragging = true; updateSlider(input.Position.X) end
    end)
    UserInputService.InputEnded:Connect(function(input) if input.UserInputType == Enum.UserInputType.MouseButton1 then isDragging = false end end)
    UserInputService.InputChanged:Connect(function(input)
        if isDragging and input.UserInputType == Enum.UserInputType.MouseMovement then updateSlider(input.Position.X) end
    end)
end

-- =============================================
-- EMOTES
-- =============================================

local emoteAnimations = {
    {name = "Dance 1", id = "rbxassetid://182435998"},
    {name = "Dance 2", id = "rbxassetid://182491061"},
    {name = "Dance 3", id = "rbxassetid://182435998"},
    {name = "Floss", id = "rbxassetid://2482632472"},
    {name = "Wave", id = "rbxassetid://128777973"},
    {name = "Laugh", id = "rbxassetid://125750702"},
    {name = "Point", id = "rbxassetid://125750778"},
    {name = "Cheer", id = "rbxassetid://125750702"},
}

local function stopCurrentEmote()
    if states.emoteTrack then pcall(function() states.emoteTrack:Stop() end); states.emoteTrack = nil end
    states.currentEmote = nil
end

local function playEmote(emoteId)
    stopCurrentEmote()
    local char = LocalPlayer.Character
    if not char then return end
    local hum = char:FindFirstChildOfClass("Humanoid")
    if not hum then return end
    local animator = hum:FindFirstChildOfClass("Animator")
    if not animator then animator = Instance.new("Animator"); animator.Parent = hum end
    local anim = Instance.new("Animation")
    anim.AnimationId = emoteId
    local ok, track = pcall(function() return animator:LoadAnimation(anim) end)
    if ok and track then track.Looped = true; track:Play(); states.emoteTrack = track; states.currentEmote = emoteId end
end

local function openEmotesMenu()
    if states.emotesGui then states.emotesGui:Destroy() end
    states.emotesGui = Instance.new("ScreenGui")
    states.emotesGui.Name = "MAYAMI_Emotes"
    states.emotesGui.ResetOnSpawn = false
    states.emotesGui.IgnoreGuiInset = true
    states.emotesGui.DisplayOrder = 2000
    states.emotesGui.Parent = CoreGui
    
    local emoteFrame = Instance.new("Frame")
    emoteFrame.Size = UDim2.new(0, 300, 0, 350)
    emoteFrame.Position = UDim2.new(0.5, -150, 0.5, -175)
    emoteFrame.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
    emoteFrame.BorderSizePixel = 2
    emoteFrame.BorderColor3 = Color3.fromRGB(255, 0, 0)
    emoteFrame.Active = true
    emoteFrame.Draggable = true
    emoteFrame.Parent = states.emotesGui
    
    local emoteTitle = Instance.new("TextLabel")
    emoteTitle.Size = UDim2.new(1, -30, 0, 30)
    emoteTitle.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
    emoteTitle.Text = "Emotes Menu"
    emoteTitle.TextColor3 = Color3.fromRGB(255, 255, 255)
    emoteTitle.TextSize = 14
    emoteTitle.Font = Enum.Font.Code
    emoteTitle.BorderSizePixel = 2
    emoteTitle.BorderColor3 = Color3.fromRGB(255, 0, 0)
    emoteTitle.Parent = emoteFrame
    
    local closeEmoteBtn = Instance.new("TextButton")
    closeEmoteBtn.Size = UDim2.new(0, 30, 0, 30)
    closeEmoteBtn.Position = UDim2.new(1, -30, 0, 0)
    closeEmoteBtn.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
    closeEmoteBtn.Text = "X"
    closeEmoteBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
    closeEmoteBtn.TextSize = 14
    closeEmoteBtn.Font = Enum.Font.Code
    closeEmoteBtn.BorderSizePixel = 2
    closeEmoteBtn.BorderColor3 = Color3.fromRGB(255, 0, 0)
    closeEmoteBtn.Parent = emoteFrame
    closeEmoteBtn.MouseButton1Click:Connect(function()
        states.emotes = false; stopCurrentEmote()
        if states.emotesGui then states.emotesGui:Destroy() end
        states.emotesGui = nil
    end)
    
    local emoteGrid = Instance.new("Frame")
    emoteGrid.Size = UDim2.new(1, -20, 1, -50)
    emoteGrid.Position = UDim2.new(0, 10, 0, 40)
    emoteGrid.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
    emoteGrid.BorderSizePixel = 2
    emoteGrid.BorderColor3 = Color3.fromRGB(255, 0, 0)
    emoteGrid.Parent = emoteFrame
    
    for i, emote in ipairs(emoteAnimations) do
        local row = math.floor((i - 1) / 2) + 1
        local col = ((i - 1) % 2) + 1
        local emoteBtn = Instance.new("TextButton")
        emoteBtn.Size = UDim2.new(0.5, -5, 0, 35)
        emoteBtn.Position = UDim2.new((col - 1) * 0.5 + 0.01, 0, (row - 1) * 0.25 + 0.02, 0)
        emoteBtn.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
        emoteBtn.Text = emote.name
        emoteBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
        emoteBtn.TextSize = 12
        emoteBtn.Font = Enum.Font.Code
        emoteBtn.BorderSizePixel = 2
        emoteBtn.BorderColor3 = Color3.fromRGB(255, 0, 0)
        emoteBtn.Parent = emoteGrid
        emoteBtn.MouseButton1Click:Connect(function()
            playEmote(emote.id)
            for _, btn in ipairs(emoteGrid:GetChildren()) do if btn:IsA("TextButton") then btn.BackgroundColor3 = Color3.fromRGB(0, 0, 0) end end
            emoteBtn.BackgroundColor3 = Color3.fromRGB(80, 0, 0)
        end)
    end
    
    local stopBtn = Instance.new("TextButton")
    stopBtn.Size = UDim2.new(1, -10, 0, 35)
    stopBtn.Position = UDim2.new(0, 5, 1, -40)
    stopBtn.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
    stopBtn.Text = "STOP EMOTE"
    stopBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
    stopBtn.TextSize = 12
    stopBtn.Font = Enum.Font.Code
    stopBtn.BorderSizePixel = 2
    stopBtn.BorderColor3 = Color3.fromRGB(255, 0, 0)
    stopBtn.Parent = emoteFrame
    stopBtn.MouseButton1Click:Connect(function()
        stopCurrentEmote()
        for _, btn in ipairs(emoteGrid:GetChildren()) do if btn:IsA("TextButton") then btn.BackgroundColor3 = Color3.fromRGB(0, 0, 0) end end
    end)
end

-- =============================================
-- ESP
-- =============================================

local function createESPForPlayer(player)
    if player == LocalPlayer then return end
    if states.espData[player] then return end
    local char = player.Character
    if not char then return end
    local root = char:FindFirstChild("HumanoidRootPart")
    local hum = char:FindFirstChildOfClass("Humanoid")
    if not root or not hum then return end
    
    local highlight = Instance.new("Highlight")
    highlight.Name = "MAYAMI_Highlight"
    highlight.Adornee = char
    highlight.FillColor = Color3.fromRGB(255, 0, 0)
    highlight.FillTransparency = 0.7
    highlight.OutlineColor = Color3.fromRGB(255, 0, 0)
    highlight.OutlineTransparency = 0
    highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
    highlight.Parent = char
    
    local espContainer = Instance.new("BillboardGui")
    espContainer.Name = "MAYAMI_ESP"
    espContainer.Size = UDim2.new(0, 80, 0, 120)
    espContainer.StudsOffset = Vector3.new(0, 3, 0)
    espContainer.AlwaysOnTop = true
    espContainer.MaxDistance = 500
    espContainer.Parent = root
    
    local nameLabel = Instance.new("TextLabel")
    nameLabel.Size = UDim2.new(1, 0, 0, 20)
    nameLabel.BackgroundTransparency = 1
    nameLabel.Text = player.Name
    nameLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
    nameLabel.TextSize = 12
    nameLabel.Font = Enum.Font.Code
    nameLabel.TextStrokeTransparency = 0.3
    nameLabel.Parent = espContainer
    
    local hpBg = Instance.new("Frame")
    hpBg.Size = UDim2.new(1, 0, 0, 5)
    hpBg.Position = UDim2.new(0, 0, 1, -5)
    hpBg.BackgroundColor3 = Color3.fromRGB(50, 0, 0)
    hpBg.BorderSizePixel = 0
    hpBg.Parent = espContainer
    
    local hpFill = Instance.new("Frame")
    hpFill.Size = UDim2.new(hum.Health / hum.MaxHealth, 0, 1, 0)
    hpFill.BackgroundColor3 = Color3.fromRGB(0, 255, 0)
    hpFill.BorderSizePixel = 0
    hpFill.Parent = hpBg
    
    local distLabel = Instance.new("TextLabel")
    distLabel.Size = UDim2.new(1, 0, 0, 15)
    distLabel.Position = UDim2.new(0, 0, 1, 2)
    distLabel.BackgroundTransparency = 1
    distLabel.Text = "0m"
    distLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
    distLabel.TextSize = 10
    distLabel.Font = Enum.Font.Code
    distLabel.Parent = espContainer
    
    states.espData[player] = {container = espContainer, highlight = highlight, hpFill = hpFill, distLabel = distLabel, hum = hum, root = root, char = char}
    
    hum.HealthChanged:Connect(function()
        if states.espData[player] then
            local pct = math.clamp(hum.Health / hum.MaxHealth, 0, 1)
            states.espData[player].hpFill.Size = UDim2.new(pct, 0, 1, 0)
            if pct > 0.5 then states.espData[player].hpFill.BackgroundColor3 = Color3.fromRGB(0, 255, 0)
            elseif pct > 0.25 then states.espData[player].hpFill.BackgroundColor3 = Color3.fromRGB(255, 255, 0)
            else states.espData[player].hpFill.BackgroundColor3 = Color3.fromRGB(255, 0, 0) end
        end
    end)
    
    player.CharacterAdded:Connect(function(newChar)
        if states.esp and states.espData[player] then
            task.wait(1)
            local newRoot = newChar:FindFirstChild("HumanoidRootPart")
            local newHum = newChar:FindFirstChildOfClass("Humanoid")
            if newRoot and newHum then
                if states.espData[player].highlight then states.espData[player].highlight:Destroy() end
                local newHighlight = Instance.new("Highlight")
                newHighlight.Name = "MAYAMI_Highlight"
                newHighlight.Adornee = newChar
                newHighlight.FillColor = Color3.fromRGB(255, 0, 0)
                newHighlight.FillTransparency = 0.7
                newHighlight.OutlineColor = Color3.fromRGB(255, 0, 0)
                newHighlight.OutlineTransparency = 0
                newHighlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
                newHighlight.Parent = newChar
                states.espData[player].container.Parent = newRoot
                states.espData[player].highlight = newHighlight
                states.espData[player].root = newRoot
                states.espData[player].hum = newHum
                states.espData[player].char = newChar
            end
        end
    end)
end

local function removeESPForPlayer(player)
    local data = states.espData[player]
    if data then
        if data.container then data.container:Destroy() end
        if data.highlight then data.highlight:Destroy() end
    end
    states.espData[player] = nil
end

-- =============================================
-- TRAIL
-- =============================================

local function applyTrailColor(color)
    if states.trailObj then
        if color == "rainbow" then
            states.trailObj.Color = ColorSequence.new({
                ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 0, 0)),
                ColorSequenceKeypoint.new(0.2, Color3.fromRGB(255, 255, 0)),
                ColorSequenceKeypoint.new(0.4, Color3.fromRGB(0, 255, 0)),
                ColorSequenceKeypoint.new(0.6, Color3.fromRGB(0, 255, 255)),
                ColorSequenceKeypoint.new(0.8, Color3.fromRGB(0, 0, 255)),
                ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 0, 255)),
            })
        else
            states.trailObj.Color = ColorSequence.new({ColorSequenceKeypoint.new(0, color), ColorSequenceKeypoint.new(1, color)})
        end
    end
end

local function createTrail()
    local char = LocalPlayer.Character
    if not char then return end
    local root = char:FindFirstChild("HumanoidRootPart")
    if not root then return end
    if states.trailObj then states.trailObj:Destroy() end
    if states.trailAttachment0 then states.trailAttachment0:Destroy() end
    if states.trailAttachment1 then states.trailAttachment1:Destroy() end
    states.trailAttachment0 = Instance.new("Attachment")
    states.trailAttachment0.Position = Vector3.new(0, 0, 0)
    states.trailAttachment0.Parent = root
    states.trailAttachment1 = Instance.new("Attachment")
    states.trailAttachment1.Position = Vector3.new(0, -2, 0)
    states.trailAttachment1.Parent = root
    states.trailObj = Instance.new("Trail")
    states.trailObj.Attachment0 = states.trailAttachment0
    states.trailObj.Attachment1 = states.trailAttachment1
    states.trailObj.Lifetime = 0.5
    states.trailObj.MinLength = 0.1
    states.trailObj.MaxLength = 5
    states.trailObj.WidthScale = NumberSequence.new({NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0)})
    states.trailObj.Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1)})
    states.trailObj.Parent = root
    applyTrailColor(states.trailColor)
end

local function removeTrail()
    if states.trailObj then states.trailObj:Destroy() end
    if states.trailAttachment0 then states.trailAttachment0:Destroy() end
    if states.trailAttachment1 then states.trailAttachment1:Destroy() end
    states.trailObj, states.trailAttachment0, states.trailAttachment1 = nil, nil, nil
end

-- =============================================
-- COLOR PICKER
-- =============================================

local function closeColorPicker()
    if colorPickerGui then colorPickerGui:Destroy(); colorPickerGui = nil end
end

local function createColorPicker()
    closeColorPicker()
    colorPickerGui = Instance.new("ScreenGui")
    colorPickerGui.Name = "MAYAMI_ColorPicker"
    colorPickerGui.ResetOnSpawn = false
    colorPickerGui.IgnoreGuiInset = true
    colorPickerGui.DisplayOrder = 2000
    colorPickerGui.Parent = CoreGui
    
    local pickerFrame = Instance.new("Frame")
    pickerFrame.Size = UDim2.new(0, 280, 0, 220)
    pickerFrame.Position = UDim2.new(0.5, -140, 0.5, -110)
    pickerFrame.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
    pickerFrame.BorderSizePixel = 2
    pickerFrame.BorderColor3 = Color3.fromRGB(255, 0, 0)
    pickerFrame.Active = true
    pickerFrame.Draggable = true
    pickerFrame.Parent = colorPickerGui
    
    local pickerTitleBar = Instance.new("Frame")
    pickerTitleBar.Size = UDim2.new(1, 0, 0, 30)
    pickerTitleBar.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
    pickerTitleBar.BorderSizePixel = 0
    pickerTitleBar.Active = true
    pickerTitleBar.Draggable = true
    pickerTitleBar.Parent = pickerFrame
    
    local pickerTitle = Instance.new("TextLabel")
    pickerTitle.Size = UDim2.new(1, -30, 1, 0)
    pickerTitle.BackgroundTransparency = 1
    pickerTitle.Text = "Choose Trail Color"
    pickerTitle.TextColor3 = Color3.fromRGB(255, 255, 255)
    pickerTitle.TextSize = 14
    pickerTitle.Font = Enum.Font.Code
    pickerTitle.Parent = pickerTitleBar
    
    local closePickerBtn = Instance.new("TextButton")
    closePickerBtn.Size = UDim2.new(0, 30, 1, 0)
    closePickerBtn.Position = UDim2.new(1, -30, 0, 0)
    closePickerBtn.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
    closePickerBtn.Text = "X"
    closePickerBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
    closePickerBtn.TextSize = 14
    closePickerBtn.Font = Enum.Font.Code
    closePickerBtn.BorderSizePixel = 2
    closePickerBtn.BorderColor3 = Color3.fromRGB(255, 0, 0)
    closePickerBtn.Parent = pickerTitleBar
    closePickerBtn.MouseButton1Click:Connect(function() closeColorPicker() end)
    
    local pickerGrid = Instance.new("Frame")
    pickerGrid.Size = UDim2.new(1, -20, 1, -50)
    pickerGrid.Position = UDim2.new(0, 10, 0, 40)
    pickerGrid.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
    pickerGrid.BorderSizePixel = 2
    pickerGrid.BorderColor3 = Color3.fromRGB(255, 0, 0)
    pickerGrid.Parent = pickerFrame
    
    local colors = {
        Color3.fromRGB(255, 0, 0), Color3.fromRGB(255, 128, 0),
        Color3.fromRGB(255, 255, 0), Color3.fromRGB(0, 255, 0),
        Color3.fromRGB(0, 255, 255), Color3.fromRGB(0, 0, 255),
        Color3.fromRGB(128, 0, 255), Color3.fromRGB(255, 0, 255),
        Color3.fromRGB(255, 255, 255), Color3.fromRGB(0, 0, 0),
    }
    
    local rainbowBtn = Instance.new("TextButton")
    rainbowBtn.Size = UDim2.new(0.5, -5, 0, 35)
    rainbowBtn.Position = UDim2.new(0, 5, 0, 5)
    rainbowBtn.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
    rainbowBtn.Text = "RAINBOW"
    rainbowBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
    rainbowBtn.TextSize = 12
    rainbowBtn.Font = Enum.Font.Code
    rainbowBtn.BorderSizePixel = 2
    rainbowBtn.BorderColor3 = Color3.fromRGB(255, 0, 0)
    rainbowBtn.Parent = pickerGrid
    
    local rainbowGrad = Instance.new("UIGradient")
    rainbowGrad.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 0, 0)),
        ColorSequenceKeypoint.new(0.2, Color3.fromRGB(255, 255, 0)),
        ColorSequenceKeypoint.new(0.4, Color3.fromRGB(0, 255, 0)),
        ColorSequenceKeypoint.new(0.6, Color3.fromRGB(0, 255, 255)),
        ColorSequenceKeypoint.new(0.8, Color3.fromRGB(0, 0, 255)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 0, 255)),
    })
    rainbowGrad.Rotation = 90
    rainbowGrad.Parent = rainbowBtn
    rainbowBtn.MouseButton1Click:Connect(function()
        states.trailColor = "rainbow"; applyTrailColor("rainbow"); task.delay(0.05, closeColorPicker)
    end)
    
    for i, color in ipairs(colors) do
        local row = math.floor((i - 1) / 2) + 2
        local col = ((i - 1) % 2) + 1
        local colorBtn = Instance.new("TextButton")
        colorBtn.Size = UDim2.new(0.5, -5, 0, 35)
        colorBtn.Position = UDim2.new((col - 1) * 0.5 + 0.01, 0, (row - 2) * 0.2 + 0.05, 0)
        colorBtn.BackgroundColor3 = color
        colorBtn.Text = ""
        colorBtn.BorderSizePixel = 2
        colorBtn.BorderColor3 = Color3.fromRGB(255, 0, 0)
        colorBtn.Parent = pickerGrid
        colorBtn.MouseButton1Click:Connect(function()
            states.trailColor = color; applyTrailColor(color); task.delay(0.05, closeColorPicker)
        end)
    end
end

-- =============================================
-- GUI
-- =============================================

local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "MAYAMI_c00l_" .. HttpService:GenerateGUID(false)
ScreenGui.ResetOnSpawn = false
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

local ok = pcall(function() ScreenGui.Parent = CoreGui end)
if not ok then ScreenGui.Parent = LocalPlayer:WaitForChild("PlayerGui") end

local MainFrame = Instance.new("Frame")
MainFrame.Size = UDim2.new(0, 380, 0, 480)
MainFrame.Position = UDim2.new(0.5, -190, 0.5, -240)
MainFrame.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
MainFrame.BorderSizePixel = 2
MainFrame.BorderColor3 = Color3.fromRGB(255, 0, 0)
MainFrame.Active = true
MainFrame.Draggable = true
MainFrame.Parent = ScreenGui

local TitleLabel = Instance.new("TextLabel")
TitleLabel.Size = UDim2.new(1, 0, 0, 30)
TitleLabel.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
TitleLabel.BorderSizePixel = 0
TitleLabel.Text = "MAYAMI Scripts Reborn by v3rx"
TitleLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
TitleLabel.TextSize = 14
TitleLabel.Font = Enum.Font.Code
TitleLabel.Parent = MainFrame

local PrevBtn = Instance.new("TextButton")
PrevBtn.Size = UDim2.new(0.5, -2, 0, 35)
PrevBtn.Position = UDim2.new(0, 1, 0, 32)
PrevBtn.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
PrevBtn.Text = "<"
PrevBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
PrevBtn.TextSize = 20
PrevBtn.Font = Enum.Font.Code
PrevBtn.BorderSizePixel = 2
PrevBtn.BorderColor3 = Color3.fromRGB(255, 0, 0)
PrevBtn.Parent = MainFrame

local NextBtn = Instance.new("TextButton")
NextBtn.Size = UDim2.new(0.5, -2, 0, 35)
NextBtn.Position = UDim2.new(0.5, 1, 0, 32)
NextBtn.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
NextBtn.Text = ">"
NextBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
NextBtn.TextSize = 20
NextBtn.Font = Enum.Font.Code
NextBtn.BorderSizePixel = 2
NextBtn.BorderColor3 = Color3.fromRGB(255, 0, 0)
NextBtn.Parent = MainFrame

local Col1Title = Instance.new("TextLabel")
Col1Title.Size = UDim2.new(0.5, -2, 0, 25)
Col1Title.Position = UDim2.new(0, 1, 0, 70)
Col1Title.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
Col1Title.Text = "Combat Scripts"
Col1Title.TextColor3 = Color3.fromRGB(255, 255, 255)
Col1Title.TextSize = 12
Col1Title.Font = Enum.Font.Code
Col1Title.BorderSizePixel = 2
Col1Title.BorderColor3 = Color3.fromRGB(255, 0, 0)
Col1Title.Parent = MainFrame

local Col2Title = Instance.new("TextLabel")
Col2Title.Size = UDim2.new(0.5, -2, 0, 25)
Col2Title.Position = UDim2.new(0.5, 1, 0, 70)
Col2Title.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
Col2Title.Text = "Visual Scripts"
Col2Title.TextColor3 = Color3.fromRGB(255, 255, 255)
Col2Title.TextSize = 12
Col2Title.Font = Enum.Font.Code
Col2Title.BorderSizePixel = 2
Col2Title.BorderColor3 = Color3.fromRGB(255, 0, 0)
Col2Title.Parent = MainFrame

local GridContainer = Instance.new("Frame")
GridContainer.Size = UDim2.new(1, -4, 0, 330)
GridContainer.Position = UDim2.new(0, 2, 0, 97)
GridContainer.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
GridContainer.BorderSizePixel = 0
GridContainer.ClipsDescendants = true
GridContainer.Parent = MainFrame

local pages = {}
for i = 1, 4 do
    local page = Instance.new("Frame")
    page.Size = UDim2.new(1, 0, 1, 0)
    page.Position = UDim2.new((i - 1) * 1, 0, 0, 0)
    page.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
    page.BorderSizePixel = 0
    page.Parent = GridContainer
    pages[i] = page
end

local CloseBtn = Instance.new("TextButton")
CloseBtn.Size = UDim2.new(1, -4, 0, 30)
CloseBtn.Position = UDim2.new(0, 2, 1, -32)
CloseBtn.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
CloseBtn.Text = "Close"
CloseBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
CloseBtn.TextSize = 14
CloseBtn.Font = Enum.Font.Code
CloseBtn.BorderSizePixel = 2
CloseBtn.BorderColor3 = Color3.fromRGB(255, 0, 0)
CloseBtn.Parent = MainFrame

-- =============================================
-- ФУНКЦИЯ СОЗДАНИЯ КНОПКИ
-- =============================================

local function createGridButton(parent, name, row, col, stateKey, callback)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(0.5, -3, 0, 30)
    btn.Position = UDim2.new((col - 1) * 0.5 + 0.005, 0, (row - 1) * 0.166 + 0.01, 0)
    btn.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
    btn.Text = name
    btn.TextColor3 = Color3.fromRGB(255, 255, 255)
    btn.TextSize = 11
    btn.Font = Enum.Font.Code
    btn.BorderSizePixel = 2
    btn.BorderColor3 = Color3.fromRGB(255, 0, 0)
    btn.Parent = parent
    
    btn.MouseButton1Click:Connect(function()
        states[stateKey] = not states[stateKey]
        if states[stateKey] then
            btn.BackgroundColor3 = Color3.fromRGB(80, 0, 0)
            if callback then callback(true) end
        else
            btn.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
            if callback then callback(false) end
        end
    end)
    
    return btn
end

-- =============================================
-- СТРАНИЦА 1: COMBAT
-- =============================================

createGridButton(pages[1], "Fly", 1, 1, "fly", function(enabled)
    if enabled then
        local char = LocalPlayer.Character
        if not char then return end
        local root = char:FindFirstChild("HumanoidRootPart")
        local hum = char:FindFirstChildOfClass("Humanoid")
        if not root or not hum then return end
        hum.PlatformStand = true
        states.flyGyro = Instance.new("BodyGyro")
        states.flyGyro.P = 9e4
        states.flyGyro.MaxTorque = Vector3.new(9e9, 9e9, 9e9)
        states.flyGyro.CFrame = root.CFrame
        states.flyGyro.Parent = root
        states.flyVel = Instance.new("BodyVelocity")
        states.flyVel.Velocity = Vector3.zero
        states.flyVel.MaxForce = Vector3.new(9e9, 9e9, 9e9)
        states.flyVel.Parent = root
        states.flyConn = RunService.RenderStepped:Connect(function()
            if not states.flyVel or not states.flyGyro then return end
            local cam = workspace.CurrentCamera
            if not cam then return end
            local dir = Vector3.zero
            if UserInputService:IsKeyDown(Enum.KeyCode.W) then dir += cam.CFrame.LookVector end
            if UserInputService:IsKeyDown(Enum.KeyCode.S) then dir -= cam.CFrame.LookVector end
            if UserInputService:IsKeyDown(Enum.KeyCode.A) then dir -= cam.CFrame.RightVector end
            if UserInputService:IsKeyDown(Enum.KeyCode.D) then dir += cam.CFrame.RightVector end
            if UserInputService:IsKeyDown(Enum.KeyCode.Space) then dir += Vector3.yAxis end
            if UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) then dir -= Vector3.yAxis end
            if dir.Magnitude > 0 then dir = dir.Unit * states.flySpeed end
            states.flyVel.Velocity = dir
            states.flyGyro.CFrame = cam.CFrame
        end)
    else
        if states.flyConn then states.flyConn:Disconnect() end
        if states.flyGyro then states.flyGyro:Destroy() end
        if states.flyVel then states.flyVel:Destroy() end
        states.flyConn, states.flyGyro, states.flyVel = nil, nil, nil
        local hum = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
        if hum then hum.PlatformStand = false end
    end
end)

createGridButton(pages[1], "Noclip", 1, 2, "noclip", function(enabled)
    if enabled then
        states.noclipConn = RunService.Stepped:Connect(function()
            if LocalPlayer.Character then
                for _, part in ipairs(LocalPlayer.Character:GetDescendants()) do
                    if part:IsA("BasePart") then part.CanCollide = false end
                end
            end
        end)
    else
        if states.noclipConn then states.noclipConn:Disconnect() end
        states.noclipConn = nil
        local char = LocalPlayer.Character
        if char then
            for _, part in ipairs(char:GetDescendants()) do
                if part:IsA("BasePart") then part.CanCollide = true end
            end
        end
    end
end)

createGridButton(pages[1], "Teleport", 2, 1, "teleport", function(enabled)
    if enabled then
        states.teleportConn = UserInputService.InputBegan:Connect(function(input, gp)
            if gp then return end
            if input.UserInputType == Enum.UserInputType.MouseButton1 then
                local char = LocalPlayer.Character
                if not char then return end
                local hrp = char:FindFirstChild("HumanoidRootPart")
                if not hrp then return end
                local mouse = LocalPlayer:GetMouse()
                if mouse.Target then hrp.CFrame = CFrame.new(mouse.Hit.Position + Vector3.new(0, 3, 0)) end
            end
        end)
    else
        if states.teleportConn then states.teleportConn:Disconnect() end
        states.teleportConn = nil
    end
end)

createGridButton(pages[1], "ESP", 2, 2, "esp", function(enabled)
    if enabled then
        states.espGui = Instance.new("ScreenGui")
        states.espGui.Name = "MAYAMI_ESP_GUI"
        states.espGui.ResetOnSpawn = false
        states.espGui.IgnoreGuiInset = true
        states.espGui.DisplayOrder = 999
        states.espGui.Parent = CoreGui
        for _, player in ipairs(Players:GetPlayers()) do createESPForPlayer(player) end
        states.espAddedConn = Players.PlayerAdded:Connect(function(player)
            if states.esp then player.CharacterAdded:Connect(function() task.wait(1); createESPForPlayer(player) end) end
        end)
        states.espRemovedConn = Players.PlayerRemoving:Connect(removeESPForPlayer)
        states.espLoop = RunService.Heartbeat:Connect(function()
            local myRoot = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
            if not myRoot then return end
            for player, data in pairs(states.espData) do
                if data.root and data.root.Parent then
                    data.distLabel.Text = math.floor((myRoot.Position - data.root.Position).Magnitude) .. "m"
                else data.container.Enabled = false end
            end
        end)
    else
        if states.espLoop then states.espLoop:Disconnect() end
        if states.espAddedConn then states.espAddedConn:Disconnect() end
        if states.espRemovedConn then states.espRemovedConn:Disconnect() end
        if states.espGui then states.espGui:Destroy() end
        for player, data in pairs(states.espData) do
            if data.container then data.container:Destroy() end
            if data.highlight then data.highlight:Destroy() end
        end
        states.espLoop, states.espGui, states.espAddedConn, states.espRemovedConn = nil, nil, nil, nil
        states.espData = {}
    end
end)

createGridButton(pages[1], "Aimbot", 3, 1, "aimbot", function(enabled)
    if enabled then startAimbot() else stopAimbot() end
end)

createGridButton(pages[1], "Autoaim", 3, 2, "autoaim", function(enabled)
    if enabled then startAutoaim() else stopAutoaim() end
end)

createGridButton(pages[1], "Speed x3", 4, 1, "speed", function(enabled)
    if enabled then
        local char = LocalPlayer.Character
        if not char then return end
        local hum = char:FindFirstChildOfClass("Humanoid")
        if not hum then return end
        states.savedSpeed = hum.WalkSpeed
        hum.WalkSpeed = states.savedSpeed * states.speedMult
    else
        local char = LocalPlayer.Character
        if char then local hum = char:FindFirstChildOfClass("Humanoid"); if hum then hum.WalkSpeed = states.savedSpeed end end
    end
end)

createGridButton(pages[1], "Blackbox", 4, 2, "blackbox", function(enabled)
    if enabled then
        states.bbConn = RunService.Heartbeat:Connect(function()
            local char = LocalPlayer.Character
            if not char then return end
            local root = char:FindFirstChild("HumanoidRootPart")
            local hum = char:FindFirstChildOfClass("Humanoid")
            if not root or not hum or hum.Health <= 0 then return end
            if hum.FloorMaterial == Enum.Material.Air then
                local platform = Instance.new("Part")
                platform.Size = Vector3.new(6, 0.5, 6)
                platform.Position = root.Position + Vector3.new(0, -3, 0)
                platform.Anchored = true
                platform.CanCollide = true
                platform.Transparency = 0.5
                platform.Material = Enum.Material.SmoothPlastic
                platform.Color = Color3.fromRGB(255, 255, 255)
                platform.Parent = workspace
                Debris:AddItem(platform, 3)
            end
        end)
    else
        if states.bbConn then states.bbConn:Disconnect() end
        states.bbConn = nil
    end
end)

createGridButton(pages[1], "Invisible", 5, 1, "invis", function(enabled)
    if enabled then
        local char = LocalPlayer.Character
        if not char then return end
        for _, part in ipairs(char:GetDescendants()) do
            if part:IsA("BasePart") then
                states.invisData[part] = part.Transparency
                part.Transparency = 1
            end
        end
    else
        for part, transp in pairs(states.invisData) do
            if part and part.Parent then part.Transparency = transp end
        end
        states.invisData = {}
    end
end)

createGridButton(pages[1], "Third Person", 5, 2, "thirdperson", function(enabled)
    if enabled then enableThirdPerson() else disableThirdPerson() end
end)

-- =============================================
-- СТРАНИЦА 2: VISUALS
-- =============================================

local function clearEffects()
    effectActive = false
    if effectGui then effectGui:Destroy() end
    effectGui = nil
    effectParticles = {}
    if sunPart and sunPart.Parent then sunPart:Destroy() end
    sunPart = nil
    for _, cc in ipairs(Lighting:GetChildren()) do
        if cc:IsA("ColorCorrectionEffect") or cc:IsA("Atmosphere") then cc:Destroy() end
    end
    Lighting.Brightness = 2
    Lighting.ClockTime = 14
end

local function createEffectGui()
    if effectGui then effectGui:Destroy() end
    effectGui = Instance.new("ScreenGui")
    effectGui.Name = "MayamiEffects"
    effectGui.ResetOnSpawn = false
    effectGui.IgnoreGuiInset = true
    effectGui.DisplayOrder = 1000
    effectGui.Parent = CoreGui
end

createGridButton(pages[2], "Sunset", 1, 1, "sunset", function(enabled)
    if enabled then
        clearEffects()
        Lighting.ClockTime = 17.5; Lighting.Brightness = 1.2
        local cc = Instance.new("ColorCorrectionEffect")
        cc.TintColor = Color3.fromRGB(255, 160, 100); cc.Saturation = 0.4
        cc.Parent = Lighting
        local cam = workspace.CurrentCamera
        local sunPos = cam.CFrame.Position + cam.CFrame.LookVector * 500 + Vector3.new(0, 50, 0)
        sunPart = Instance.new("Part")
        sunPart.Shape = Enum.PartType.Ball
        sunPart.Size = Vector3.new(80, 80, 80)
        sunPart.Position = sunPos
        sunPart.Anchored = true
        sunPart.CanCollide = false
        sunPart.Material = Enum.Material.Neon
        sunPart.Color = Color3.fromRGB(255, 220, 150)
        sunPart.Parent = workspace
    else clearEffects() end
end)

createGridButton(pages[2], "Night", 1, 2, "night", function(enabled)
    if enabled then
        clearEffects()
        Lighting.ClockTime = 0; Lighting.Brightness = 0.5
        local cc = Instance.new("ColorCorrectionEffect")
        cc.TintColor = Color3.fromRGB(100, 120, 180)
        cc.Parent = Lighting
    else clearEffects() end
end)

createGridButton(pages[2], "Day", 2, 1, "day", function(enabled)
    if enabled then clearEffects(); Lighting.ClockTime = 14; Lighting.Brightness = 2
    else clearEffects() end
end)

createGridButton(pages[2], "Snow", 2, 2, "snow", function(enabled)
    if enabled then
        clearEffects(); createEffectGui(); effectActive = true
        for i = 1, 100 do
            local p = Instance.new("Frame")
            p.Size = UDim2.new(0, math.random(3, 6), 0, math.random(3, 6))
            p.Position = UDim2.new(math.random() * 1.1 - 0.05, 0, math.random(), 0)
            p.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
            p.BorderSizePixel = 0
            p.Parent = effectGui
            table.insert(effectParticles, {obj = p, x = p.Position.X.Scale, y = p.Position.Y.Scale, speed = math.random(5, 15) / 1000, wobbleSpeed = math.random(1, 3)})
        end
        RunService.Heartbeat:Connect(function()
            if not effectActive or not states.snow then return end
            for _, p in ipairs(effectParticles) do
                if p.obj and p.obj.Parent then
                    p.y = p.y + p.speed
                    local wobble = math.sin(tick() * p.wobbleSpeed) * 0.005
                    if p.y > 1.05 then p.y = -0.05; p.x = math.random() * 1.1 - 0.05 else p.x = p.x + wobble end
                    p.obj.Position = UDim2.new(p.x, 0, p.y, 0)
                end
            end
        end)
    else clearEffects() end
end)

createGridButton(pages[2], "Sakura Leaves", 3, 1, "leaves", function(enabled)
    if enabled then
        clearEffects(); createEffectGui(); effectActive = true
        for i = 1, 60 do
            local p = Instance.new("Frame")
            p.Size = UDim2.new(0, math.random(10, 18), 0, math.random(6, 10))
            p.Position = UDim2.new(math.random() * 1.1 - 0.05, 0, math.random(), 0)
            p.BackgroundColor3 = Color3.fromRGB(255, 183, 197)
            p.BorderSizePixel = 0
            p.Parent = effectGui
            table.insert(effectParticles, {obj = p, x = p.Position.X.Scale, y = p.Position.Y.Scale, speed = math.random(5, 15) / 1000, swaySpeed = math.random(5, 15) / 10, rot = math.random(0, 360), rotSpeed = math.random(-2, 2)})
        end
        RunService.Heartbeat:Connect(function()
            if not effectActive or not states.leaves then return end
            for _, p in ipairs(effectParticles) do
                if p.obj and p.obj.Parent then
                    p.y = p.y + p.speed
                    local sway = math.sin(tick() * p.swaySpeed) * 0.008
                    p.rot = p.rot + p.rotSpeed
                    if p.y > 1.05 then p.y = -0.05; p.x = math.random() * 1.1 - 0.05; p.rot = math.random(0, 360) else p.x = p.x + sway end
                    p.obj.Position = UDim2.new(p.x, 0, p.y, 0)
                    p.obj.Rotation = p.rot
                end
            end
        end)
    else clearEffects() end
end)

createGridButton(pages[2], "Rain", 3, 2, "rain", function(enabled)
    if enabled then
        clearEffects(); createEffectGui(); effectActive = true
        for i = 1, 150 do
            local p = Instance.new("Frame")
            p.Size = UDim2.new(0, 2, 0, math.random(15, 25))
            p.Position = UDim2.new(math.random() * 1.1 - 0.05, 0, math.random(), 0)
            p.BackgroundColor3 = Color3.fromRGB(180, 200, 255)
            p.BackgroundTransparency = 0.4
            p.BorderSizePixel = 0
            p.Parent = effectGui
            table.insert(effectParticles, {obj = p, x = p.Position.X.Scale, y = p.Position.Y.Scale, speed = math.random(3, 5) / 100, wind = math.random(-1, 1) / 1000})
        end
        RunService.Heartbeat:Connect(function()
            if not effectActive or not states.rain then return end
            for _, p in ipairs(effectParticles) do
                if p.obj and p.obj.Parent then
                    p.y = p.y + p.speed; p.x = p.x + p.wind
                    if p.y > 1.05 then p.y = -0.05; p.x = math.random() * 1.1 - 0.05 end
                    p.obj.Position = UDim2.new(p.x, 0, p.y, 0)
                end
            end
        end)
    else clearEffects() end
end)

createGridButton(pages[2], "Fog", 4, 1, "fog", function(enabled)
    if enabled then
        clearEffects()
        local atmo = Instance.new("Atmosphere")
        atmo.Density = 0.5; atmo.Color = Color3.fromRGB(200, 200, 220)
        atmo.Parent = Lighting; Lighting.FogEnd = 100
    else clearEffects() end
end)

createGridButton(pages[2], "Trail Effect", 4, 2, "trail", function(enabled)
    if enabled then createTrail(); createColorPicker() else removeTrail(); closeColorPicker() end
end)

createGridButton(pages[2], "Fire Effect", 5, 1, "fireeffect", function(enabled)
    if enabled then startFireEffect() else stopFireEffect() end
end)

createGridButton(pages[2], "Night Vision", 5, 2, "nightvision", function(enabled)
    if enabled then startNightVision() else stopNightVision() end
end)

createGridButton(pages[2], "Camera Zoom", 6, 1, "zoom", function(enabled)
    if enabled then workspace.CurrentCamera.FieldOfView = 90 else workspace.CurrentCamera.FieldOfView = 70 end
end)

createGridButton(pages[2], "Fly Speed", 6, 2, "flyspeedslider", function()
    openFlySpeedSlider()
end)

-- =============================================
-- СТРАНИЦА 3: MISC
-- =============================================

createGridButton(pages[3], "Noclip Walk", 1, 1, "noclipWalk", function(enabled)
    if enabled then
        local char = LocalPlayer.Character
        if not char then return end
        for _, part in ipairs(char:GetDescendants()) do if part:IsA("BasePart") then part.CanCollide = false end end
    else
        local char = LocalPlayer.Character
        if char then for _, part in ipairs(char:GetDescendants()) do if part:IsA("BasePart") then part.CanCollide = true end end end
    end
end)

createGridButton(pages[3], "X-Ray Vision", 1, 2, "xray", function(enabled)
    if enabled then
        for _, v in ipairs(workspace:GetDescendants()) do if v:IsA("BasePart") and v.Transparency < 1 then v.Transparency = 0.5 end end
    else
        for _, v in ipairs(workspace:GetDescendants()) do if v:IsA("BasePart") and v.Transparency == 0.5 then v.Transparency = 0 end end
    end
end)

createGridButton(pages[3], "Anti AFK", 2, 1, "antiAFK", function(enabled)
    if enabled then
        states.afkConn = LocalPlayer.Idled:Connect(function() VirtualUser:CaptureController(); VirtualUser:ClickButton2(Vector2.new()) end)
    else if states.afkConn then states.afkConn:Disconnect() end; states.afkConn = nil end
end)

createGridButton(pages[3], "Infinite Jump", 2, 2, "infJump", function(enabled)
    if enabled then
        states.infJumpConn = UserInputService.JumpRequest:Connect(function()
            local char = LocalPlayer.Character
            if char then local hum = char:FindFirstChildOfClass("Humanoid"); if hum then hum:ChangeState(Enum.HumanoidStateType.Jumping) end end
        end)
    else if states.infJumpConn then states.infJumpConn:Disconnect() end; states.infJumpConn = nil end
end)

createGridButton(pages[3], "TP to Player (T)", 3, 1, "tpPlayer", function(enabled)
    if enabled then
        states.tpConn = UserInputService.InputBegan:Connect(function(input, gp)
            if gp then return end
            if input.KeyCode == Enum.KeyCode.T then
                local myRoot = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
                if not myRoot then return end
                local closest, closestDist = nil, math.huge
                for _, player in ipairs(Players:GetPlayers()) do
                    if player ~= LocalPlayer then
                        local char = player.Character
                        local root = char and char:FindFirstChild("HumanoidRootPart")
                        if root then
                            local dist = (myRoot.Position - root.Position).Magnitude
                            if dist < closestDist then closest = root; closestDist = dist end
                        end
                    end
                end
                if closest then myRoot.CFrame = closest.CFrame + Vector3.new(0, 3, 0) end
            end
        end)
    else if states.tpConn then states.tpConn:Disconnect() end; states.tpConn = nil end
end)

createGridButton(pages[3], "Speed Slider", 3, 2, "speedSliderOpen", function()
    createSliderWindow("Speed Slider (16-200)", 16, 200, states.currentSpeed, "speed")
end)

createGridButton(pages[3], "Jump Slider", 4, 1, "jumpSliderOpen", function()
    createSliderWindow("Jump Slider (50-300)", 50, 300, states.currentJump, "jump")
end)

createGridButton(pages[3], "Chat Spammer", 4, 2, "chatspam", function()
    openChatSpamWindow()
end)

createGridButton(pages[3], "TP to Random", 5, 1, "tptorandom", function()
    local players = Players:GetPlayers()
    local otherPlayers = {}
    for _, player in ipairs(players) do
        if player ~= LocalPlayer then table.insert(otherPlayers, player) end
    end
    if #otherPlayers > 0 then
        local randomPlayer = otherPlayers[math.random(1, #otherPlayers)]
        local targetChar = randomPlayer.Character
        local targetRoot = targetChar and targetChar:FindFirstChild("HumanoidRootPart")
        local myRoot = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
        if targetRoot and myRoot then
            myRoot.CFrame = targetRoot.CFrame + Vector3.new(0, 3, 0)
        end
    end
end)

createGridButton(pages[3], "Freecam", 5, 2, "freecam", function(enabled)
    if enabled then startFreecam() else stopFreecam() end
end)

createGridButton(pages[3], "FOV Changer", 6, 1, "fovchanger", function()
    openFOVChanger()
end)

createGridButton(pages[3], "Time Changer", 6, 2, "timechanger", function()
    openTimeChanger()
end)

-- =============================================
-- СТРАНИЦА 4: ADVANCED
-- =============================================

createGridButton(pages[4], "Auto Clicker", 1, 1, "autoClick", function(enabled)
    if enabled then
        states.autoClickConn = task.spawn(function()
            while states.autoClick do task.wait(1 / states.autoClickSpeed); VirtualUser:ClickButton1(Vector2.new()) end
        end)
    else if states.autoClickConn then task.cancel(states.autoClickConn) end; states.autoClickConn = nil end
end)

createGridButton(pages[4], "Stalk Player", 1, 2, "stalk", function(enabled)
    if enabled then
        states.stalkConn = RunService.Heartbeat:Connect(function()
            if not states.stalkTarget then
                local myRoot = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
                if not myRoot then return end
                local closest, closestDist = nil, math.huge
                for _, player in ipairs(Players:GetPlayers()) do
                    if player ~= LocalPlayer then
                        local char = player.Character
                        local root = char and char:FindFirstChild("HumanoidRootPart")
                        if root then
                            local dist = (myRoot.Position - root.Position).Magnitude
                            if dist < closestDist then closest = player; closestDist = dist end
                        end
                    end
                end
                states.stalkTarget = closest
            end
            if states.stalkTarget then
                local targetChar = states.stalkTarget.Character
                local targetRoot = targetChar and targetChar:FindFirstChild("HumanoidRootPart")
                local myRoot = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
                if targetRoot and myRoot then myRoot.CFrame = targetRoot.CFrame + Vector3.new(0, 3, 0) end
            end
        end)
    else if states.stalkConn then states.stalkConn:Disconnect() end; states.stalkConn = nil; states.stalkTarget = nil end
end)

createGridButton(pages[4], "Emotes", 2, 1, "emotes", function()
    openEmotesMenu()
end)

createGridButton(pages[4], "Server Hop", 2, 2, "serverHop", function()
    task.spawn(function()
        local placeId = game.PlaceId
        local servers = {}
        pcall(function()
            local cursor = ""
            repeat
                local response = HttpService:JSONDecode(HttpService:GetAsync("https://games.roblox.com/v1/games/" .. placeId .. "/servers/Public?sortOrder=Asc&limit=100&cursor=" .. cursor))
                for _, server in ipairs(response.data) do if server.playing < server.maxPlayers then table.insert(servers, server.id) end end
                cursor = response.nextPageCursor or ""
            until cursor == ""
        end)
        if #servers > 0 then local target = servers[math.random(1, #servers)]; TeleportService:TeleportToPlaceInstance(placeId, target, LocalPlayer) end
    end)
end)

createGridButton(pages[4], "Rejoin Server", 3, 1, "rejoin", function()
    TeleportService:Teleport(game.PlaceId, LocalPlayer)
end)

createGridButton(pages[4], "Spectate Player", 3, 2, "spectate", function()
    openSpectateList()
end)

createGridButton(pages[4], "Spinbot", 4, 1, "spinbot", function(enabled)
    if enabled then
        states.spinbotConn = RunService.RenderStepped:Connect(function()
            if not states.spinbot then return end
            local char = LocalPlayer.Character
            if not char then return end
            local root = char:FindFirstChild("HumanoidRootPart")
            if root then root.CFrame = root.CFrame * CFrame.Angles(0, math.rad(15), 0) end
        end)
    else if states.spinbotConn then states.spinbotConn:Disconnect() end; states.spinbotConn = nil end
end)

createGridButton(pages[4], "Name Change", 4, 2, "nameChange", function()
    openNameChangeWindow()
end)

createGridButton(pages[4], "Third Person", 5, 1, "thirdperson2", function(enabled)
    if enabled then enableThirdPerson() else disableThirdPerson() end
end)

createGridButton(pages[4], "Chat Spy", 5, 2, "chatspy", function(enabled)
    if enabled then startChatSpy() else stopChatSpy() end
end)

-- =============================================
-- НАВИГАЦИЯ
-- =============================================

local pageNames = {"Combat Scripts", "Visual Scripts", "Misc Scripts", "Advanced Scripts"}

local function updatePage()
    for i, page in ipairs(pages) do
        TweenService:Create(page, TweenInfo.new(0.3, Enum.EasingStyle.Quad), {Position = UDim2.new((i - currentPage) * 1, 0, 0, 0)}):Play()
    end
    Col1Title.Text = pageNames[currentPage]
    Col2Title.Text = "Page " .. currentPage .. "/4"
end

PrevBtn.MouseButton1Click:Connect(function() if currentPage > 1 then currentPage = currentPage - 1; updatePage() end end)
NextBtn.MouseButton1Click:Connect(function() if currentPage < totalPages then currentPage = currentPage + 1; updatePage() end end)

-- =============================================
-- СВОРАЧИВАНИЕ НА ALT
-- =============================================

local FULL_HEIGHT = 480
local MIN_HEIGHT = 32

local function ToggleMinimize()
    isMinimized = not isMinimized
    if isMinimized then
        GridContainer.Visible = false; PrevBtn.Visible = false; NextBtn.Visible = false
        Col1Title.Visible = false; Col2Title.Visible = false; CloseBtn.Visible = false
        TweenService:Create(MainFrame, TweenInfo.new(0.3, Enum.EasingStyle.Quad), {Size = UDim2.new(0, 380, 0, MIN_HEIGHT)}):Play()
        TitleLabel.Text = "MAYAMI Scripts (min)"
    else
        GridContainer.Visible = true; PrevBtn.Visible = true; NextBtn.Visible = true
        Col1Title.Visible = true; Col2Title.Visible = true; CloseBtn.Visible = true
        TweenService:Create(MainFrame, TweenInfo.new(0.3, Enum.EasingStyle.Quad), {Size = UDim2.new(0, 380, 0, FULL_HEIGHT)}):Play()
        TitleLabel.Text = "MAYAMI Scripts Reborn by v3rx"
    end
end

UserInputService.InputBegan:Connect(function(input)
    if input.KeyCode == Enum.KeyCode.LeftAlt or input.KeyCode == Enum.KeyCode.RightAlt then
        ToggleMinimize()
    end
end)

-- =============================================
-- ЗАКРЫТИЕ
-- =============================================

local function closeAll()
    if states.flyConn then states.flyConn:Disconnect() end
    if states.noclipConn then states.noclipConn:Disconnect() end
    if states.teleportConn then states.teleportConn:Disconnect() end
    if states.espLoop then states.espLoop:Disconnect() end
    if states.espAddedConn then states.espAddedConn:Disconnect() end
    if states.espRemovedConn then states.espRemovedConn:Disconnect() end
    if states.bbConn then states.bbConn:Disconnect() end
    if states.afkConn then states.afkConn:Disconnect() end
    if states.infJumpConn then states.infJumpConn:Disconnect() end
    if states.tpConn then states.tpConn:Disconnect() end
    if states.autoClickConn then task.cancel(states.autoClickConn) end
    if states.stalkConn then states.stalkConn:Disconnect() end
    if states.spinbotConn then states.spinbotConn:Disconnect() end
    if states.chatspamConn then task.cancel(states.chatspamConn) end
    if states.antikickConn then states.antikickConn:Disconnect() end
    if states.freecamConn then states.freecamConn:Disconnect() end
    if states.freecamMouseConn then states.freecamMouseConn:Disconnect() end
    if states.chatspyConn then states.chatspyConn:Disconnect() end
    stopAimbot()
    stopAutoaim()
    disableThirdPerson()
    stopSpectate()
    stopCurrentEmote()
    removeNameTag()
    removeTrail()
    stopFireEffect()
    stopChatSpy()
    stopNightVision()
    closeColorPicker()
    clearEffects()
    if states.emotesGui then states.emotesGui:Destroy() end
    if states.speedSliderGui then states.speedSliderGui:Destroy() end
    if states.jumpSliderGui then states.jumpSliderGui:Destroy() end
    if nameChangeGui then nameChangeGui:Destroy() end
    if spectateGui then spectateGui:Destroy() end
    if chatspamGui then chatspamGui:Destroy() end
    if flyspeedGui then flyspeedGui:Destroy() end
    if fovGui then fovGui:Destroy() end
    if timeGui then timeGui:Destroy() end
    for player, data in pairs(states.espData) do
        if data.container then data.container:Destroy() end
        if data.highlight then data.highlight:Destroy() end
    end
    ScreenGui:Destroy()
end

CloseBtn.MouseButton1Click:Connect(closeAll)

-- Анимация появления
MainFrame.Size = UDim2.new(0, 0, 0, 0)
MainFrame.Position = UDim2.new(0.5, 0, 0.5, 0)
TweenService:Create(MainFrame, TweenInfo.new(0.4, Enum.EasingStyle.Back), {Size = UDim2.new(0, 380, 0, FULL_HEIGHT), Position = UDim2.new(0.5, -190, 0.5, -240)}):Play()

print("[MAYAMI] c00lgui Reborn Style v2.1 Loa