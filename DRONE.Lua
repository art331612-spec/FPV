-- [INIT]
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")
local SoundService = game:GetService("SoundService")
local LP = Players.LocalPlayer

-- [STATE]
local State = {
    DroneActive = false,
    DroneExists = false,
    Crashed = false,
    Recovering = false,
    CameraMode = "FPV",
    MenuCollapsed = false,
    FOV = 70,
    MinFOV = 50,
    MaxFOV = 120,
    BaseSpeed = 45,
    MaxSpeed = 95,
    BaseVertSpeed = 25,
    MaxVertSpeed = 55,
    CurrentSpeed = 45,
    CurrentVertSpeed = 25,
    SmoothPitch = 0,
    SmoothRoll = 0,
    SmoothThrottle = 0,
    InputSmoothK = 0.25,
    YawSpeed = 2.2,
    MaxTiltForward = math.rad(45),
    MaxTiltBack    = math.rad(25),
    MaxTiltSide    = math.rad(15),
    SideForwardMix = 0.35,
    CamTiltFactor  = 0.4,
    DroneCF = CFrame.new(),
    DroneYaw = 0,
    DronePitch = 0,
    DroneRoll = 0,
    AngularVel = Vector3.new(0, 0, 0),
    LinearVel = Vector3.new(0, 0, 0),
    StrongHits = 0,
    RecoverFromCF = nil,
    RecoverToCF = nil,
    RecoverT = 0,
    RecoverDur = 1.5,
    CamBobT = 0,
    ShakeT = 0,
    ShakeMag = 0,
    FlyTime = 0,
    PropSpin = 0,
    DroneModel = nil,
    Propellers = {},
    Connections = {},
    HoverConn = nil,

    MotorsCut = false,
    CutThrottleHold = 0,
    CutRestartHold = 0.3,

    TrickActive = false,
    TrickType = nil,
    TrickT = 0,
    TrickDur = 0.85,
    TrickPos = Vector3.new(),
    TrickVel = Vector3.new(),
    TrickLocalAxis = Vector3.new(1, 0, 0),
    TrickFromCF = nil,
    TrickPostSmooth = 0,
    TrickPostFromCF = nil,
    TrickPostToCF = nil,
    TrickPostDur = 0.4,
    TrickPostPos = Vector3.new(),
    TrickPostVel = Vector3.new(),
    TrickPostRecoveringFromCut = false,
}

local isTouch = UserInputService.TouchEnabled

-- [UI]
local gui = Instance.new("ScreenGui")
gui.Name = "DroneUI_" .. tostring(math.random(1e6))
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.IgnoreGuiInset = true
gui.Parent = LP:WaitForChild("PlayerGui")

-- ===== FPV =====
local fpvRoot = Instance.new("Frame")
fpvRoot.Name = "FPVRoot"
fpvRoot.Size = UDim2.new(1, 0, 1, 0)
fpvRoot.BackgroundTransparency = 1
fpvRoot.Visible = false
fpvRoot.ZIndex = 1
fpvRoot.Parent = gui

local cornerColor = Color3.fromRGB(235, 235, 235)

local crossH = Instance.new("Frame")
crossH.AnchorPoint = Vector2.new(0.5, 0.5)
crossH.Position = UDim2.new(0.5, 0, 0.5, 0)
crossH.Size = UDim2.new(0, 10, 0, 1)
crossH.BackgroundColor3 = cornerColor
crossH.BackgroundTransparency = 0.55
crossH.BorderSizePixel = 0
crossH.ZIndex = 2
crossH.Parent = fpvRoot

local crossV = Instance.new("Frame")
crossV.AnchorPoint = Vector2.new(0.5, 0.5)
crossV.Position = UDim2.new(0.5, 0, 0.5, 0)
crossV.Size = UDim2.new(0, 1, 0, 10)
crossV.BackgroundColor3 = cornerColor
crossV.BackgroundTransparency = 0.55
crossV.BorderSizePixel = 0
crossV.ZIndex = 2
crossV.Parent = fpvRoot

local scanContainer = Instance.new("Frame")
scanContainer.Size = UDim2.new(1, 0, 1, 0)
scanContainer.BackgroundTransparency = 1
scanContainer.ZIndex = 2
scanContainer.Parent = fpvRoot

local scanLineCount = 60
local scanLines = {}
for i = 1, scanLineCount do
    local sl = Instance.new("Frame")
    sl.Size = UDim2.new(1, 0, 0, 1)
    sl.Position = UDim2.new(0, 0, (i - 1) / scanLineCount, 0)
    sl.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
    sl.BackgroundTransparency = 0.94
    sl.BorderSizePixel = 0
    sl.ZIndex = 2
    sl.Parent = scanContainer
    scanLines[i] = sl
end

local noiseContainer = Instance.new("Frame")
noiseContainer.Size = UDim2.new(1, 0, 1, 0)
noiseContainer.BackgroundTransparency = 1
noiseContainer.ZIndex = 2
noiseContainer.Parent = fpvRoot

local noiseDots = {}
local noiseCount = 60
for i = 1, noiseCount do
    local dot = Instance.new("Frame")
    dot.Size = UDim2.new(0, 2, 0, 2)
    dot.Position = UDim2.new(math.random(), 0, math.random(), 0)
    dot.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    dot.BackgroundTransparency = 0.85
    dot.BorderSizePixel = 0
    dot.ZIndex = 2
    dot.Parent = noiseContainer
    noiseDots[i] = dot
end

local hitFlash = Instance.new("Frame")
hitFlash.Size = UDim2.new(1, 0, 1, 0)
hitFlash.BackgroundColor3 = Color3.fromRGB(255, 40, 40)
hitFlash.BackgroundTransparency = 1
hitFlash.BorderSizePixel = 0
hitFlash.Visible = false
hitFlash.ZIndex = 4
hitFlash.Parent = gui

-- ===== MAIN PANEL =====
local main = Instance.new("Frame")
main.Size = UDim2.new(0, 300, 0, 176)
main.Position = UDim2.new(0.5, -150, 0, 12)
main.BackgroundColor3 = Color3.fromRGB(22, 22, 28)
main.BorderSizePixel = 0
main.ClipsDescendants = true
main.ZIndex = 10
main.Parent = gui
Instance.new("UICorner", main).CornerRadius = UDim.new(0, 14)

local mainStroke = Instance.new("UIStroke", main)
mainStroke.Color = Color3.fromRGB(90, 90, 120)
mainStroke.Thickness = 1.5
mainStroke.Transparency = 0.15

local mainGrad = Instance.new("UIGradient", main)
mainGrad.Color = ColorSequence.new{
    ColorSequenceKeypoint.new(0, Color3.fromRGB(32, 32, 40)),
    ColorSequenceKeypoint.new(1, Color3.fromRGB(16, 16, 22)),
}
mainGrad.Rotation = 90

local header = Instance.new("Frame")
header.Size = UDim2.new(1, 0, 0, 30)
header.BackgroundTransparency = 1
header.Active = true
header.Parent = main

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -60, 1, 0)
title.Position = UDim2.new(0, 14, 0, 0)
title.BackgroundTransparency = 1
title.Text = "DRONE CONTROL"
title.Font = Enum.Font.GothamBold
title.TextSize = 13
title.TextColor3 = Color3.fromRGB(235, 235, 245)
title.TextXAlignment = Enum.TextXAlignment.Left
title.Parent = header

local collapseBtn = Instance.new("TextButton")
collapseBtn.Size = UDim2.new(0, 22, 0, 22)
collapseBtn.Position = UDim2.new(1, -26, 0.5, -11)
collapseBtn.BackgroundColor3 = Color3.fromRGB(40, 40, 55)
collapseBtn.BorderSizePixel = 0
collapseBtn.Text = "▾"
collapseBtn.Font = Enum.Font.GothamBold
collapseBtn.TextSize = 14
collapseBtn.TextColor3 = Color3.fromRGB(200, 200, 220)
collapseBtn.AutoButtonColor = false
collapseBtn.Parent = header
Instance.new("UICorner", collapseBtn).CornerRadius = UDim.new(1, 0)

local statusDot = Instance.new("Frame")
statusDot.Size = UDim2.new(0, 9, 0, 9)
statusDot.Position = UDim2.new(1, -42, 0.5, -4)
statusDot.BackgroundColor3 = Color3.fromRGB(255, 70, 70)
statusDot.BorderSizePixel = 0
statusDot.Parent = header
Instance.new("UICorner", statusDot).CornerRadius = UDim.new(1, 0)

local spawnBtn = Instance.new("TextButton")
spawnBtn.Size = UDim2.new(1, -20, 0, 40)
spawnBtn.Position = UDim2.new(0, 10, 0, 34)
spawnBtn.BackgroundColor3 = Color3.fromRGB(35, 35, 45)
spawnBtn.BorderSizePixel = 0
spawnBtn.Text = "SPAWN DRONE"
spawnBtn.Font = Enum.Font.GothamBold
spawnBtn.TextSize = 14
spawnBtn.TextColor3 = Color3.fromRGB(235, 235, 245)
spawnBtn.AutoButtonColor = false
spawnBtn.Parent = main
Instance.new("UICorner", spawnBtn).CornerRadius = UDim.new(0, 10)

local spawnStroke = Instance.new("UIStroke", spawnBtn)
spawnStroke.Color = Color3.fromRGB(90, 200, 255)
spawnStroke.Thickness = 1.5
spawnStroke.Transparency = 0.2

local camBtn = Instance.new("TextButton")
camBtn.Size = UDim2.new(0.5, -14, 0, 28)
camBtn.Position = UDim2.new(0, 10, 0, 80)
camBtn.BackgroundColor3 = Color3.fromRGB(30, 30, 40)
camBtn.BorderSizePixel = 0
camBtn.Text = "CAM: FPV"
camBtn.Font = Enum.Font.GothamBold
camBtn.TextSize = 11
camBtn.TextColor3 = Color3.fromRGB(90, 200, 255)
camBtn.AutoButtonColor = false
camBtn.Parent = main
Instance.new("UICorner", camBtn).CornerRadius = UDim.new(0, 8)

local camStroke = Instance.new("UIStroke", camBtn)
camStroke.Color = Color3.fromRGB(90, 200, 255)
camStroke.Thickness = 1
camStroke.Transparency = 0.4

local hitsContainer = Instance.new("Frame")
hitsContainer.Size = UDim2.new(0.5, -14, 0, 28)
hitsContainer.Position = UDim2.new(0.5, 4, 0, 80)
hitsContainer.BackgroundTransparency = 1
hitsContainer.Visible = false
hitsContainer.Parent = main

local hitDots = {}
for i = 1, 3 do
    local dot = Instance.new("Frame")
    dot.Size = UDim2.new(0, 20, 0, 6)
    dot.Position = UDim2.new(0, (i - 1) * 26, 0, 2)
    dot.BackgroundColor3 = Color3.fromRGB(60, 60, 75)
    dot.BorderSizePixel = 0
    dot.Parent = hitsContainer
    Instance.new("UICorner", dot).CornerRadius = UDim.new(1, 0)
    hitDots[i] = dot
end

local speedText = Instance.new("TextLabel")
speedText.Size = UDim2.new(1, 0, 0, 14)
speedText.Position = UDim2.new(1, -150, 0, 2)
speedText.BackgroundTransparency = 1
speedText.Text = "SPEED: 0"
speedText.Font = Enum.Font.GothamBold
speedText.TextSize = 10
speedText.TextColor3 = Color3.fromRGB(90, 200, 255)
speedText.TextXAlignment = Enum.TextXAlignment.Right
speedText.Parent = hitsContainer

local fovLabel = Instance.new("TextLabel")
fovLabel.Size = UDim2.new(1, -20, 0, 14)
fovLabel.Position = UDim2.new(0, 10, 0, 112)
fovLabel.BackgroundTransparency = 1
fovLabel.Text = "FOV: 70"
fovLabel.Font = Enum.Font.GothamBold
fovLabel.TextSize = 11
fovLabel.TextColor3 = Color3.fromRGB(235, 235, 245)
fovLabel.TextXAlignment = Enum.TextXAlignment.Left
fovLabel.Parent = main

local fovSliderBg = Instance.new("Frame")
fovSliderBg.Size = UDim2.new(1, -20, 0, 8)
fovSliderBg.Position = UDim2.new(0, 10, 0, 132)
fovSliderBg.BackgroundColor3 = Color3.fromRGB(40, 40, 55)
fovSliderBg.BorderSizePixel = 0
fovSliderBg.Active = true
fovSliderBg.Parent = main
Instance.new("UICorner", fovSliderBg).CornerRadius = UDim.new(1, 0)

local fovSliderFill = Instance.new("Frame")
fovSliderFill.Size = UDim2.new((State.FOV - State.MinFOV) / (State.MaxFOV - State.MinFOV), 0, 1, 0)
fovSliderFill.BackgroundColor3 = Color3.fromRGB(90, 200, 255)
fovSliderFill.BorderSizePixel = 0
fovSliderFill.Parent = fovSliderBg
Instance.new("UICorner", fovSliderFill).CornerRadius = UDim.new(1, 0)

local fovSliderKnob = Instance.new("Frame")
fovSliderKnob.Size = UDim2.new(0, 16, 0, 16)
fovSliderKnob.AnchorPoint = Vector2.new(0.5, 0.5)
fovSliderKnob.Position = UDim2.new((State.FOV - State.MinFOV) / (State.MaxFOV - State.MinFOV), 0, 0.5, 0)
fovSliderKnob.BackgroundColor3 = Color3.fromRGB(235, 235, 245)
fovSliderKnob.BorderSizePixel = 0
fovSliderKnob.Parent = fovSliderBg
Instance.new("UICorner", fovSliderKnob).CornerRadius = UDim.new(1, 0)

local function setFOVFromAlpha(alpha)
    alpha = math.clamp(alpha, 0, 1)
    State.FOV = math.floor(State.MinFOV + alpha * (State.MaxFOV - State.MinFOV))
    fovSliderFill.Size = UDim2.new(alpha, 0, 1, 0)
    fovSliderKnob.Position = UDim2.new(alpha, 0, 0.5, 0)
    fovLabel.Text = string.format("FOV: %d", State.FOV)
    if State.DroneActive then
        local cam = Workspace.CurrentCamera
        if cam then cam.FieldOfView = State.FOV end
    end
end

fovSliderBg.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
        local function update(pos)
            local abs = fovSliderBg.AbsolutePosition
            local sz = fovSliderBg.AbsoluteSize
            local alpha = (pos.X - abs.X) / sz.X
            setFOVFromAlpha(alpha)
        end
        update(input.Position)
        input.Changed:Connect(function()
            if input.UserInputState == Enum.UserInputState.Change then
                update(input.Position)
            end
        end)
    end
end)

-- ===== КНОПКИ ТРЮКОВ =====
local function createTrickButton(pos, color, text, name, onClick)
    local btn = Instance.new("TextButton")
    btn.Name = name
    btn.Size = UDim2.new(0, 54, 0, 54)
    btn.Position = pos
    btn.BackgroundColor3 = Color3.fromRGB(26, 26, 36)
    btn.BackgroundTransparency = 0.15
    btn.BorderSizePixel = 0
    btn.Text = text
    btn.Font = Enum.Font.GothamBold
    btn.TextSize = 11
    btn.TextColor3 = color
    btn.AutoButtonColor = false
    btn.Active = true
    btn.Visible = false
    btn.ZIndex = 11
    btn.Parent = gui
    Instance.new("UICorner", btn).CornerRadius = UDim.new(1, 0)

    local stroke = Instance.new("UIStroke", btn)
    stroke.Color = color
    stroke.Thickness = 1.5
    stroke.Transparency = 0.35

    btn.MouseButton1Click:Connect(onClick)

    return { btn = btn, stroke = stroke, color = color, originalText = text }
end

local cutBtn = createTrickButton(
    UDim2.new(1, -70, 1, -370),
    Color3.fromRGB(255, 170, 90),
    "CUT",
    "CutBtn",
    function()
        if not State.DroneActive or State.Crashed or State.Recovering or State.TrickActive then return end
        if State.MotorsCut then
            State.MotorsCut = false
            State.CutThrottleHold = 0
            local curYaw = State.DroneYaw
            State.TrickPostSmooth = 0.0001
            State.TrickPostFromCF = State.DroneCF
            State.TrickPostToCF = CFrame.new(State.DroneCF.Position) * CFrame.Angles(0, curYaw, 0)
            State.TrickPostDur = 0.8
            State.TrickPostPos = State.DroneCF.Position
            State.TrickPostVel = Vector3.new(State.LinearVel.X, 0, State.LinearVel.Z)
            State.TrickPostRecoveringFromCut = true
            cutBtn.btn.Text = "CUT"
            cutBtn.stroke.Color = Color3.fromRGB(255, 170, 90)
        else
            State.MotorsCut = true
            State.CutThrottleHold = 0
            cutBtn.btn.Text = "ON"
            cutBtn.stroke.Color = Color3.fromRGB(255, 90, 90)
        end
    end
)

local flipBtn = createTrickButton(
    UDim2.new(1, -70, 1, -310),
    Color3.fromRGB(90, 255, 170),
    "FLIP",
    "FlipBtn",
    function()
        if not State.DroneActive or State.Crashed or State.Recovering or State.TrickActive or State.MotorsCut then return end
        State.TrickActive = true
        State.TrickType = "FLIP"
        State.TrickT = 0
        State.TrickDur = 0.85
        State.TrickPos = State.DroneCF.Position
        State.TrickVel = Vector3.new(State.LinearVel.X, 0, State.LinearVel.Z)
        State.TrickLocalAxis = Vector3.new(-1, 0, 0)
        State.TrickFromCF = State.DroneCF
    end
)

local rollBtn = createTrickButton(
    UDim2.new(1, -70, 1, -250),
    Color3.fromRGB(255, 130, 255),
    "ROLL",
    "RollBtn",
    function()
        if not State.DroneActive or State.Crashed or State.Recovering or State.TrickActive or State.MotorsCut then return end
        State.TrickActive = true
        State.TrickType = "ROLL"
        State.TrickT = 0
        State.TrickDur = 0.85
        State.TrickPos = State.DroneCF.Position
        State.TrickVel = Vector3.new(State.LinearVel.X, 0, State.LinearVel.Z)
        State.TrickLocalAxis = Vector3.new(0, 0, -1)
        State.TrickFromCF = State.DroneCF
    end
)

local function updateHitDots()
    for i = 1, 3 do
        if i <= State.StrongHits then
            hitDots[i].BackgroundColor3 = Color3.fromRGB(255, 90, 90)
        else
            hitDots[i].BackgroundColor3 = Color3.fromRGB(60, 60, 75)
        end
    end
end

local function setCollapsed(collapsed)
    State.MenuCollapsed = collapsed
    local targetH = collapsed and 30 or 176
    collapseBtn.Text = collapsed and "▸" or "▾"
    TweenService:Create(main, TweenInfo.new(0.25, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {
        Size = UDim2.new(0, 300, 0, targetH),
    }):Play()
    spawnBtn.Visible = not collapsed
    camBtn.Visible = not collapsed
    hitsContainer.Visible = (not collapsed) and State.DroneActive
    fovLabel.Visible = not collapsed
    fovSliderBg.Visible = not collapsed
    statusDot.Visible = not collapsed
end

collapseBtn.MouseButton1Click:Connect(function()
    setCollapsed(not State.MenuCollapsed)
end)

local TweenFast = TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

-- [DRAG]
do
    local dragging, dragStart, startPos
    header.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            dragStart = input.Position
            startPos = main.Position
            input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then dragging = false end
            end)
        end
    end)
    UserInputService.InputChanged:Connect(function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            local d = input.Position - dragStart
            main.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
        end
    end)
end

-- [JOYSTICK]
local function createJoystick(anchorPos, size, knobColor, name)
    local bg = Instance.new("Frame")
    bg.Name = name
    bg.Size = UDim2.new(0, size, 0, size)
    bg.Position = anchorPos
    bg.BackgroundColor3 = Color3.fromRGB(26, 26, 34)
    bg.BackgroundTransparency = 0.25
    bg.BorderSizePixel = 0
    bg.Active = true
    bg.Visible = false
    bg.ZIndex = 10
    bg.Parent = gui
    Instance.new("UICorner", bg).CornerRadius = UDim.new(1, 0)

    local ring = Instance.new("UIStroke", bg)
    ring.Color = Color3.fromRGB(110, 110, 140)
    ring.Thickness = 2
    ring.Transparency = 0.3

    local crossH = Instance.new("Frame")
    crossH.Size = UDim2.new(0.7, 0, 0, 2)
    crossH.Position = UDim2.new(0.15, 0, 0.5, -1)
    crossH.BackgroundColor3 = Color3.fromRGB(80, 80, 100)
    crossH.BackgroundTransparency = 0.5
    crossH.BorderSizePixel = 0
    crossH.Parent = bg

    local crossV = Instance.new("Frame")
    crossV.Size = UDim2.new(0, 2, 0.7, 0)
    crossV.Position = UDim2.new(0.5, -1, 0.15, 0)
    crossV.BackgroundColor3 = Color3.fromRGB(80, 80, 100)
    crossV.BackgroundTransparency = 0.5
    crossV.BorderSizePixel = 0
    crossV.Parent = bg

    local knob = Instance.new("Frame")
    knob.Size = UDim2.new(0, size * 0.38, 0, size * 0.38)
    knob.AnchorPoint = Vector2.new(0.5, 0.5)
    knob.Position = UDim2.new(0.5, 0, 0.5, 0)
    knob.BackgroundColor3 = knobColor
    knob.BorderSizePixel = 0
    knob.Parent = bg
    Instance.new("UICorner", knob).CornerRadius = UDim.new(1, 0)

    local knobStroke = Instance.new("UIStroke", knob)
    knobStroke.Color = Color3.fromRGB(255, 255, 255)
    knobStroke.Thickness = 1
    knobStroke.Transparency = 0.6

    local state = { dir = Vector2.new(0, 0), active = false, bg = bg }

    local function handleMove(pos)
        local abs = bg.AbsolutePosition
        local sz = bg.AbsoluteSize
        local center = Vector2.new(abs.X + sz.X/2, abs.Y + sz.Y/2)
        local d = Vector2.new(pos.X, pos.Y) - center
        local maxMag = size * 0.32
        local mag = math.min(d.Magnitude, maxMag)
        if d.Magnitude > 0.01 then
            state.dir = d.Unit * (mag / maxMag)
        else
            state.dir = Vector2.new(0, 0)
        end
        knob.Position = UDim2.new(0.5, state.dir.X * maxMag, 0.5, state.dir.Y * maxMag)
    end

    local function reset()
        state.active = false
        state.dir = Vector2.new(0, 0)
        TweenService:Create(knob, TweenFast, {Position = UDim2.new(0.5, 0, 0.5, 0)}):Play()
        ring.Color = Color3.fromRGB(110, 110, 140)
    end

    bg.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
            state.active = true
            ring.Color = knobColor
            handleMove(input.Position)
            input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.Change then
                    handleMove(input.Position)
                elseif input.UserInputState == Enum.UserInputState.End then
                    reset()
                end
            end)
        end
    end)

    return state
end

local leftJoy = createJoystick(UDim2.new(0, 28, 1, -168), 130, Color3.fromRGB(90, 200, 255), "LeftJoy")
local rightJoy = createJoystick(UDim2.new(1, -158, 1, -168), 130, Color3.fromRGB(255, 140, 90), "RightJoy")

-- [HELPERS]
local function getIgnoreList(char)
    local list = {}
    if char then
        for _, d in ipairs(char:GetDescendants()) do
            table.insert(list, d)
        end
    end
    if State.DroneModel then
        for _, d in ipairs(State.DroneModel:GetDescendants()) do
            table.insert(list, d)
        end
    end
    return list
end

local function getInputs()
    local throttle, yawInput, pitchInput, rollInput = 0, 0, 0, 0
    if isTouch then
        pitchInput = -leftJoy.dir.Y
        rollInput = leftJoy.dir.X
        throttle = -rightJoy.dir.Y
        yawInput = rightJoy.dir.X
    else
        if UserInputService:IsKeyDown(Enum.KeyCode.W) then pitchInput += 1 end
        if UserInputService:IsKeyDown(Enum.KeyCode.S) then pitchInput -= 1 end
        if UserInputService:IsKeyDown(Enum.KeyCode.A) then rollInput -= 1 end
        if UserInputService:IsKeyDown(Enum.KeyCode.D) then rollInput += 1 end
        if UserInputService:IsKeyDown(Enum.KeyCode.Space) then throttle += 1 end
        if UserInputService:IsKeyDown(Enum.KeyCode.LeftShift) then throttle -= 1 end
        if UserInputService:IsKeyDown(Enum.KeyCode.Q) then yawInput -= 1 end
        if UserInputService:IsKeyDown(Enum.KeyCode.E) then yawInput += 1 end
    end
    return throttle, yawInput, pitchInput, rollInput
end

local function playImpactSound(strength)
    pcall(function()
        local snd = Instance.new("Sound")
        snd.SoundId = "rbxassetid://3744369984"
        snd.Volume = math.clamp(strength / 70, 0.3, 1.0)
        snd.PlaybackSpeed = 1.2 + math.random() * 0.4
        snd.Parent = SoundService
        snd:Play()
        task.delay(0.4, function()
            pcall(function() snd:Stop() end)
            snd:Destroy()
        end)
    end)
end

local function triggerHitEffects(strength)
    local mag = math.clamp(strength / 60, 0.3, 1.2)
    State.ShakeMag = mag * 0.6
    State.ShakeT = 0.3

    hitFlash.Visible = true
    hitFlash.BackgroundTransparency = math.clamp(1 - mag * 0.5, 0.4, 0.75)
    TweenService:Create(hitFlash, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
        BackgroundTransparency = 1,
    }):Play()
    task.delay(0.25, function()
        hitFlash.Visible = false
    end)
end

-- ===== МОДЕЛЬ =====
local function buildDroneModel(parentFolder)
    local model = Instance.new("Model")
    model.Name = "LocalDrone_" .. tostring(math.random(1e6))
    model.Parent = parentFolder or Workspace

    local body = Instance.new("Part")
    body.Name = "Body"
    body.Size = Vector3.new(1.6, 0.35, 1.8)
    body.Material = Enum.Material.Metal
    body.Color = Color3.fromRGB(28, 28, 36)
    body.Reflectance = 0.15
    body.TopSurface = Enum.SurfaceType.Smooth
    body.BottomSurface = Enum.SurfaceType.Smooth
    body.CanCollide = false
    body.CanTouch = false
    body.CanQuery = false
    body.Anchored = true
    body.Parent = model

    local topCover = Instance.new("Part")
    topCover.Name = "TopCover"
    topCover.Size = Vector3.new(1.2, 0.2, 1.4)
    topCover.Material = Enum.Material.SmoothPlastic
    topCover.Color = Color3.fromRGB(45, 45, 58)
    topCover.CanCollide = false
    topCover.CanTouch = false
    topCover.CanQuery = false
    topCover.Anchored = true
    topCover.Parent = model

    local camMount = Instance.new("Part")
    camMount.Name = "CamMount"
    camMount.Size = Vector3.new(0.6, 0.4, 0.3)
    camMount.Material = Enum.Material.SmoothPlastic
    camMount.Color = Color3.fromRGB(18, 18, 24)
    camMount.CanCollide = false
    camMount.CanTouch = false
    camMount.CanQuery = false
    camMount.Anchored = true
    camMount.Parent = model

    local lens = Instance.new("Part")
    lens.Name = "Lens"
    lens.Shape = Enum.PartType.Cylinder
    lens.Size = Vector3.new(0.15, 0.4, 0.4)
    lens.Material = Enum.Material.Neon
    lens.Color = Color3.fromRGB(80, 180, 255)
    lens.CanCollide = false
    lens.CanTouch = false
    lens.CanQuery = false
    lens.Anchored = true
    lens.Parent = model

    local armDefs = {
        {name = "ArmFL", offset = Vector3.new(-0.9, 0, -0.9), rot = math.rad(-45)},
        {name = "ArmFR", offset = Vector3.new(0.9, 0, -0.9), rot = math.rad(45)},
        {name = "ArmBL", offset = Vector3.new(-0.9, 0, 0.9), rot = math.rad(45)},
        {name = "ArmBR", offset = Vector3.new(0.9, 0, 0.9), rot = math.rad(-45)},
    }
    for _, def in ipairs(armDefs) do
        local arm = Instance.new("Part")
        arm.Name = def.name
        arm.Size = Vector3.new(1.6, 0.12, 0.18)
        arm.Material = Enum.Material.Metal
        arm.Color = Color3.fromRGB(32, 32, 42)
        arm.Reflectance = 0.1
        arm.CanCollide = false
        arm.CanTouch = false
        arm.CanQuery = false
        arm.Anchored = true
        arm.Parent = model
    end

    local motorDefs = {
        {name = "MotorFL", offset = Vector3.new(-1.7, 0.05, -1.7)},
        {name = "MotorFR", offset = Vector3.new(1.7, 0.05, -1.7)},
        {name = "MotorBL", offset = Vector3.new(-1.7, 0.05, 1.7)},
        {name = "MotorBR", offset = Vector3.new(1.7, 0.05, 1.7)},
    }
    for _, def in ipairs(motorDefs) do
        local motor = Instance.new("Part")
        motor.Name = def.name
        motor.Shape = Enum.PartType.Cylinder
        motor.Size = Vector3.new(0.35, 0.55, 0.55)
        motor.Material = Enum.Material.Metal
        motor.Color = Color3.fromRGB(20, 20, 28)
        motor.CanCollide = false
        motor.CanTouch = false
        motor.CanQuery = false
        motor.Anchored = true
        motor.Parent = model
    end

    local propellers = {}
    local propDefs = {
        {name = "PropFL", offset = Vector3.new(-1.7, 0.32, -1.7), dir = 1},
        {name = "PropFR", offset = Vector3.new(1.7, 0.32, -1.7), dir = -1},
        {name = "PropBL", offset = Vector3.new(-1.7, 0.32, 1.7), dir = 1},
        {name = "PropBR", offset = Vector3.new(1.7, 0.32, 1.7), dir = -1},
    }
    for _, def in ipairs(propDefs) do
        local prop = Instance.new("Part")
        prop.Name = def.name
        prop.Size = Vector3.new(1.6, 0.04, 0.16)
        prop.Material = Enum.Material.SmoothPlastic
        prop.Color = Color3.fromRGB(180, 190, 210)
        prop.Transparency = 0.3
        prop.CanCollide = false
        prop.CanTouch = false
        prop.CanQuery = false
        prop.Anchored = true
        prop.Parent = model
        table.insert(propellers, {part = prop, cfg = def, speed = def.dir})
    end

    local ledDefs = {
        {name = "LED1", offset = Vector3.new(-1.9, 0.1, -1.9), color = Color3.fromRGB(255, 40, 40)},
        {name = "LED2", offset = Vector3.new(1.9, 0.1, -1.9), color = Color3.fromRGB(255, 40, 40)},
        {name = "LED3", offset = Vector3.new(-1.9, 0.1, 1.9), color = Color3.fromRGB(60, 255, 120)},
        {name = "LED4", offset = Vector3.new(1.9, 0.1, 1.9), color = Color3.fromRGB(60, 255, 120)},
    }
    for _, def in ipairs(ledDefs) do
        local led = Instance.new("Part")
        led.Name = def.name
        led.Size = Vector3.new(0.14, 0.08, 0.14)
        led.Material = Enum.Material.Neon
        led.Color = def.color
        led.CanCollide = false
        led.CanTouch = false
        led.CanQuery = false
        led.Anchored = true
        led.Parent = model
    end

    local antennaDefs = {
        {name = "Antenna1", offset = Vector3.new(-0.4, 0.4, 0.8)},
        {name = "Antenna2", offset = Vector3.new(0.4, 0.4, 0.8)},
    }
    for _, def in ipairs(antennaDefs) do
        local ant = Instance.new("Part")
        ant.Name = def.name
        ant.Size = Vector3.new(0.04, 0.6, 0.04)
        ant.Material = Enum.Material.Metal
        ant.Color = Color3.fromRGB(70, 70, 90)
        ant.CanCollide = false
        ant.CanTouch = false
        ant.CanQuery = false
        ant.Anchored = true
        ant.Parent = model
    end

    return model, propellers
end

local function positionDroneModel()
    local model = State.DroneModel
    if not model then return end

    local cf = State.DroneCF

    local body = model:FindFirstChild("Body")
    if body then body.CFrame = cf end

    local topCover = model:FindFirstChild("TopCover")
    if topCover then topCover.CFrame = cf * CFrame.new(0, 0.3, 0) end

    local camMount = model:FindFirstChild("CamMount")
    if camMount then camMount.CFrame = cf * CFrame.new(0, 0, -1.0) end

    local lens = model:FindFirstChild("Lens")
    if lens then lens.CFrame = cf * CFrame.new(0, 0, -1.18) * CFrame.Angles(0, 0, math.rad(90)) end

    local armDefs = {
        {name = "ArmFL", offset = Vector3.new(-0.9, 0, -0.9), rot = math.rad(-45)},
        {name = "ArmFR", offset = Vector3.new(0.9, 0, -0.9), rot = math.rad(45)},
        {name = "ArmBL", offset = Vector3.new(-0.9, 0, 0.9), rot = math.rad(45)},
        {name = "ArmBR", offset = Vector3.new(0.9, 0, 0.9), rot = math.rad(-45)},
    }
    for _, def in ipairs(armDefs) do
        local arm = model:FindFirstChild(def.name)
        if arm then
            arm.CFrame = cf * CFrame.new(def.offset) * CFrame.Angles(0, def.rot, 0)
        end
    end

    local motorDefs = {
        {name = "MotorFL", offset = Vector3.new(-1.7, 0.05, -1.7)},
        {name = "MotorFR", offset = Vector3.new(1.7, 0.05, -1.7)},
        {name = "MotorBL", offset = Vector3.new(-1.7, 0.05, 1.7)},
        {name = "MotorBR", offset = Vector3.new(1.7, 0.05, 1.7)},
    }
    for _, def in ipairs(motorDefs) do
        local motor = model:FindFirstChild(def.name)
        if motor then
            motor.CFrame = cf * CFrame.new(def.offset) * CFrame.Angles(0, 0, math.rad(90))
        end
    end

    for _, p in ipairs(State.Propellers) do
        local spin = State.PropSpin * p.speed
        p.part.CFrame = cf * CFrame.new(p.cfg.offset) * CFrame.Angles(0, spin, 0)
    end

    local ledDefs = {
        {name = "LED1", offset = Vector3.new(-1.9, 0.1, -1.9)},
        {name = "LED2", offset = Vector3.new(1.9, 0.1, -1.9)},
        {name = "LED3", offset = Vector3.new(-1.9, 0.1, 1.9)},
        {name = "LED4", offset = Vector3.new(1.9, 0.1, 1.9)},
    }
    for _, def in ipairs(ledDefs) do
        local led = model:FindFirstChild(def.name)
        if led then led.CFrame = cf * CFrame.new(def.offset) end
    end

    local antDefs = {
        {name = "Antenna1", offset = Vector3.new(-0.4, 0.4, 0.8)},
        {name = "Antenna2", offset = Vector3.new(0.4, 0.4, 0.8)},
    }
    for _, def in ipairs(antDefs) do
        local ant = model:FindFirstChild(def.name)
        if ant then ant.CFrame = cf * CFrame.new(def.offset) end
    end
end

local function setDroneVisibilityForFPV(isFPV)
    local model = State.DroneModel
    if not model then return end

    local hideList = {
        "Body", "TopCover", "CamMount", "Lens",
        "LED1", "LED2", "LED3", "LED4",
        "Antenna1", "Antenna2",
    }
    local armsList = {
        "ArmFL", "ArmFR", "ArmBL", "ArmBR",
        "MotorFL", "MotorFR", "MotorBL", "MotorBR",
    }
    local props = {"PropFL", "PropFR", "PropBL", "PropBR"}

    for _, name in ipairs(hideList) do
        local p = model:FindFirstChild(name)
        if p then p.Transparency = isFPV and 1 or 0 end
    end
    for _, name in ipairs(armsList) do
        local p = model:FindFirstChild(name)
        if p then p.Transparency = isFPV and 0.45 or 0 end
    end
    for _, name in ipairs(props) do
        local p = model:FindFirstChild(name)
        if p then p.Transparency = 0.3 end
    end
end

-- [CRASH]
local function triggerCrash(hitNormal, impactSpeed, moveDir)
    if impactSpeed < 35 then return "bounce" end
    playImpactSound(impactSpeed)
    triggerHitEffects(impactSpeed)

    if impactSpeed > 55 then
        State.StrongHits = State.StrongHits + 1
        updateHitDots()
        if State.StrongHits >= 3 then
            return "destroy"
        end
    end

    State.Crashed = true
    local fwd = moveDir.Magnitude > 0.001 and moveDir.Unit or State.DroneCF.LookVector
    local axis = fwd:Cross(hitNormal)
    if axis.Magnitude < 0.05 then
        axis = State.DroneCF.RightVector + Vector3.new(
            (math.random() - 0.5) * 0.4,
            (math.random() - 0.5) * 0.4,
            (math.random() - 0.5) * 0.4
        )
    end
    axis = axis.Unit
    local spinMag = math.clamp(impactSpeed * 0.22, 4, 13) * (0.85 + math.random() * 0.3)
    State.AngularVel = axis * spinMag
    State.AngularVel += Vector3.new(0, (math.random() - 0.5) * 3, 0)
    State.LinearVel = hitNormal * math.clamp(impactSpeed * 0.15, 4, 12) + Vector3.new(0, 2, 0)
    return "crash"
end

-- ===== MODEL / HOVER =====
local function ensureDroneModel()
    if State.DroneExists and State.DroneModel and State.DroneModel.Parent then
        return
    end
    local model, props = buildDroneModel(Workspace)
    State.DroneModel = model
    State.Propellers = props
    State.DroneExists = true
end

local function destroyDroneModel()
    if State.DroneModel then
        pcall(function() State.DroneModel:Destroy() end)
    end
    State.DroneModel = nil
    State.Propellers = {}
    State.DroneExists = false
end

local function startHoverLoop()
    if State.HoverConn then
        pcall(function() State.HoverConn:Disconnect() end)
        State.HoverConn = nil
    end
    if not State.DroneModel then return end

    State.HoverConn = RunService.RenderStepped:Connect(function(dt)
        if State.DroneActive or not State.DroneModel then return end
        local model = State.DroneModel
        local body = model:FindFirstChild("Body")
        if not body then return end

        local rp = RaycastParams.new()
        rp.FilterDescendantsInstances = {model}
        rp.FilterType = Enum.RaycastFilterType.Exclude
        local ray = Workspace:Raycast(body.Position, Vector3.new(0, -0.4, 0), rp)
        local grounded = ray ~= nil

        if not grounded then
            State.PropSpin = State.PropSpin + 45 * dt
        end
        positionDroneModel()
    end)
end

local function stopHoverLoop()
    if State.HoverConn then
        pcall(function() State.HoverConn:Disconnect() end)
        State.HoverConn = nil
    end
end

-- [DRONE ENGINE]
function startDrone()
    if State.DroneActive then return end

    local char = LP.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    if not hrp then return end
    local cam = Workspace.CurrentCamera
    if not cam then return end

    local existingModel = State.DroneModel
    if State.DroneExists and existingModel and existingModel.Parent then
        local body = existingModel:FindFirstChild("Body")
        if body then
            local pos = body.CFrame.Position
            local _, y0, _ = body.CFrame:ToOrientation()
            State.DroneYaw = y0
            State.DronePitch = 0
            State.DroneRoll = 0
            State.DroneCF = CFrame.new(pos) * CFrame.Angles(0, y0, 0)
            State.AngularVel = Vector3.new(0, 0, 0)
            State.LinearVel = Vector3.new(0, 0, 0)
            State.Crashed = false
            State.Recovering = false
            State.StrongHits = 0
            State.CurrentSpeed = State.BaseSpeed
            State.CurrentVertSpeed = State.BaseVertSpeed
            State.CamBobT = 0
            State.ShakeT = 0
            State.FlyTime = 0
        end
    else
        destroyDroneModel()
        ensureDroneModel()

        local hrpCF = hrp.CFrame
        local startPos = hrpCF.Position + hrpCF.LookVector * 6

        local rayParams = RaycastParams.new()
        rayParams.FilterDescendantsInstances = {char}
        rayParams.FilterType = Enum.RaycastFilterType.Exclude

        local result = Workspace:Raycast(startPos + Vector3.new(0, 10, 0), Vector3.new(0, -60, 0), rayParams)
        if result then
            startPos = Vector3.new(startPos.X, result.Position.Y + 1.5, startPos.Z)
        end

        local lookCF = CFrame.lookAt(startPos, startPos + hrpCF.LookVector * 10)
        local _, y0, _ = lookCF:ToOrientation()
        State.DroneYaw = y0
        State.DronePitch = 0
        State.DroneRoll = 0
        State.DroneCF = CFrame.new(startPos) * CFrame.Angles(0, y0, 0)
        State.AngularVel = Vector3.new(0, 0, 0)
        State.LinearVel = Vector3.new(0, 0, 0)
        State.Crashed = false
        State.Recovering = false
        State.StrongHits = 0
        State.CurrentSpeed = State.BaseSpeed
        State.CurrentVertSpeed = State.BaseVertSpeed
        State.CamBobT = 0
        State.ShakeT = 0
        State.FlyTime = 0
    end

    stopHoverLoop()
    State.DroneActive = true
    State.SmoothPitch = 0
    State.SmoothRoll = 0
    State.SmoothThrottle = 0
    State.MotorsCut = false
    State.CutThrottleHold = 0
    State.TrickActive = false
    State.TrickPostSmooth = 0

    cam.CameraType = Enum.CameraType.Scriptable
    cam.FieldOfView = State.FOV

    spawnBtn.Text = "STOP DRONE"
    spawnStroke.Color = Color3.fromRGB(255, 90, 90)
    statusDot.BackgroundColor3 = Color3.fromRGB(90, 255, 140)
    hitsContainer.Visible = not State.MenuCollapsed
    updateHitDots()
    fpvRoot.Visible = (State.CameraMode == "FPV")
    setDroneVisibilityForFPV(State.CameraMode == "FPV")

    if isTouch then
        leftJoy.bg.Visible = true
        rightJoy.bg.Visible = true
    end

    cutBtn.btn.Visible = true
    cutBtn.btn.Text = "CUT"
    cutBtn.stroke.Color = Color3.fromRGB(255, 170, 90)
    flipBtn.btn.Visible = true
    rollBtn.btn.Visible = true

    positionDroneModel()

    local noiseTimer = 0

    local conn = RunService.RenderStepped:Connect(function(dt)
        if not State.DroneActive then return end
        local currentCam = Workspace.CurrentCamera
        if not currentCam then return end
        dt = math.min(dt, 0.05)

        if currentCam.FieldOfView ~= State.FOV then
            currentCam.FieldOfView = State.FOV
        end

        State.FlyTime = State.FlyTime + dt

        noiseTimer = noiseTimer + dt
        if noiseTimer >= 0.05 then
            noiseTimer = 0
            for i = 1, noiseCount do
                local d = noiseDots[i]
                d.Position = UDim2.new(math.random(), 0, math.random(), 0)
                d.BackgroundTransparency = 0.82 + math.random() * 0.12
                if math.random() < 0.5 then
                    d.Size = UDim2.new(0, 2, 0, 2)
                else
                    d.Size = UDim2.new(0, 3, 0, 1)
                end
            end
        end

        for i, sl in ipairs(scanLines) do
            local y = ((i - 1) / scanLineCount + (State.FlyTime * 0.03)) % 1
            sl.Position = UDim2.new(0, 0, y, 0)
        end

        local cfPos = State.DroneCF.Position
        local rawThrottle, rawYaw, rawPitch, rawRoll = getInputs()

        local sk = math.clamp(State.InputSmoothK * (dt * 60), 0, 1)
        State.SmoothPitch = State.SmoothPitch + (rawPitch - State.SmoothPitch) * sk
        State.SmoothRoll = State.SmoothRoll + (rawRoll - State.SmoothRoll) * sk
        State.SmoothThrottle = State.SmoothThrottle + (rawThrottle - State.SmoothThrottle) * sk

        local throttle = State.SmoothThrottle
        local yawInput = rawYaw
        local pitchInput = State.SmoothPitch
        local rollInput = State.SmoothRoll

        local baseSpin = 25
        local moveMag = Vector2.new(rollInput, pitchInput).Magnitude
        local spinTarget = baseSpin + moveMag * 35 + math.abs(throttle) * 25
        State.PropSpin = State.PropSpin + spinTarget * dt

        -- ===== ТРЮК (FLIP / ROLL) =====
        if State.TrickActive then
            State.TrickT = State.TrickT + dt
            local alpha = math.clamp(State.TrickT / State.TrickDur, 0, 1)

            local movedPos = State.TrickPos + State.TrickVel * dt
            State.TrickPos = movedPos

            local angle = alpha * math.pi * 2
            local localRot = CFrame.fromAxisAngle(State.TrickLocalAxis, angle)
            local finalRot = State.TrickFromCF.Rotation * localRot

            State.DroneCF = CFrame.new(movedPos) * finalRot

            if State.CameraMode == "FPV" then
                currentCam.CFrame = State.DroneCF * CFrame.new(0, 1.5, 0)
            else
                local camOffsetPos = Vector3.new(0, 4, 8)
                local yawOnlyCF = CFrame.new(movedPos) * CFrame.Angles(0, State.DroneYaw, 0)
                local camWorldPos = (yawOnlyCF * CFrame.new(camOffsetPos)).Position
                currentCam.CFrame = CFrame.new(camWorldPos) * CFrame.Angles(0, State.DroneYaw, 0) * CFrame.Angles(math.rad(-22), 0, 0)
            end

            positionDroneModel()

            if alpha >= 1 then
                State.TrickActive = false
                local curYaw = State.DroneYaw
                State.TrickPostSmooth = 0.0001
                State.TrickPostFromCF = State.DroneCF
                State.TrickPostToCF = CFrame.new(State.DroneCF.Position) * CFrame.Angles(0, curYaw, 0)
                State.TrickPostDur = 0.4
                State.TrickPostPos = State.DroneCF.Position
                State.TrickPostVel = State.TrickVel
                State.TrickPostRecoveringFromCut = false
            end
            return
        end

        -- ===== ПЛАВНОЕ ВЫРАВНИВАНИЕ =====
        if State.TrickPostSmooth > 0 then
            State.TrickPostSmooth = State.TrickPostSmooth + dt / State.TrickPostDur
            local alpha = math.clamp(State.TrickPostSmooth, 0, 1)
            local smoothA = TweenService:GetValue(alpha, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)

            local movedPos = State.TrickPostPos + State.TrickPostVel * dt
            State.TrickPostPos = movedPos

            if math.abs(yawInput) > 0.05 and not State.TrickPostRecoveringFromCut then
                State.DroneYaw = State.DroneYaw - yawInput * State.YawSpeed * dt
                State.TrickPostToCF = CFrame.Angles(0, State.DroneYaw, 0)
            end

            local fromRot = State.TrickPostFromCF.Rotation
            local toRot = State.TrickPostToCF.Rotation
            local blendedRot = fromRot:Lerp(toRot, smoothA)

            State.DroneCF = CFrame.new(movedPos) * blendedRot

            if State.CameraMode == "FPV" then
                currentCam.CFrame = State.DroneCF * CFrame.new(0, 1.5, 0)
            else
                local camOffsetPos = Vector3.new(0, 4, 8)
                local yawOnlyCF = CFrame.new(movedPos) * CFrame.Angles(0, State.DroneYaw, 0)
                local camWorldPos = (yawOnlyCF * CFrame.new(camOffsetPos)).Position
                currentCam.CFrame = CFrame.new(camWorldPos) * CFrame.Angles(0, State.DroneYaw, 0) * CFrame.Angles(math.rad(-22), 0, 0)
            end

            positionDroneModel()

            if alpha >= 1 then
                State.TrickPostSmooth = 0
                State.DronePitch = 0
                State.DroneRoll = 0
                State.DroneCF = CFrame.new(State.TrickPostPos) * CFrame.Angles(0, State.DroneYaw, 0)
                State.LinearVel = Vector3.new(State.TrickPostVel.X, 0, State.TrickPostVel.Z)
                State.TrickPostRecoveringFromCut = false
            end
            return
        end

        -- ===== CUT MOTORS =====
        if State.MotorsCut then
            -- Управление ориентацией в локальных осях:
            -- pitch как было (forward → нос вниз), roll ИНВЕРТИРОВАН
            local localPitch = -pitchInput * 2.5 * dt
            local localRoll  = -rollInput * 3.0 * dt  -- ИНВЕРТИРОВАНО
            local localYaw   = -yawInput * 1.5 * dt

            local localRot = CFrame.Angles(localPitch, localYaw, localRoll)
            State.DroneCF = State.DroneCF * localRot

            State.LinearVel = State.LinearVel + Vector3.new(0, -70 * dt, 0)
            State.LinearVel = State.LinearVel * math.max(0, 1 - dt * 0.1)

            local MAX_H = 80
            local MAX_V = 60
            local hv = Vector3.new(State.LinearVel.X, 0, State.LinearVel.Z)
            if hv.Magnitude > MAX_H then
                hv = hv.Unit * MAX_H
            end
            State.LinearVel = Vector3.new(hv.X, math.clamp(State.LinearVel.Y, -MAX_V, MAX_V), hv.Z)

            -- КОЛЛИЗИЯ: один raycast на весь шаг (как в нормальном полёте)
            local rp = RaycastParams.new()
            rp.FilterDescendantsInstances = getIgnoreList(char)
            rp.FilterType = Enum.RaycastFilterType.Exclude

            local totalStep = State.LinearVel * dt
            local newPos = cfPos
            if totalStep.Magnitude > 0.001 then
                local ray = Workspace:Raycast(cfPos, totalStep, rp)
                if ray then
                    local hitDist = (ray.Position - cfPos).Magnitude
                    local allowedDist = math.max(0, hitDist - 1.2)
                    newPos = cfPos + totalStep.Unit * allowedDist
                    local impactSpeed = State.LinearVel.Magnitude
                    if impactSpeed > 45 then
                        playImpactSound(impactSpeed)
                        triggerHitEffects(impactSpeed)
                        State.StrongHits = State.StrongHits + 1
                        updateHitDots()
                        if State.StrongHits >= 3 then
                            State.DroneCF = CFrame.new(newPos) * State.DroneCF.Rotation
                            positionDroneModel()
                            stopDrone(true)
                            return
                        end
                    end
                    State.LinearVel = ray.Normal * impactSpeed * 0.35
                    if ray.Normal.Y > 0.7 then
                        State.LinearVel = State.LinearVel * 0.3
                    end
                else
                    newPos = cfPos + totalStep
                end
            end

            -- Дополнительная проверка: не оказался ли дрон внутри стены
            -- (raycast назад — если стена прямо за спиной, значит пролетели)
            if newPos ~= cfPos then
                local backDir = -totalStep.Unit * 1.5
                local backRay = Workspace:Raycast(newPos, backDir, rp)
                if backRay and backRay.Normal:Dot(totalStep.Unit) < -0.5 then
                    -- Мы пролетели внутрь стены — откатываемся
                    newPos = backRay.Position + backRay.Normal * 1.2
                    State.LinearVel = Vector3.new(0, 0, 0)
                end
            end

            State.DroneCF = CFrame.new(newPos) * State.DroneCF.Rotation

            positionDroneModel()

            if State.CameraMode == "FPV" then
                currentCam.CFrame = State.DroneCF * CFrame.new(0, 1.5, 0)
            else
                local camOffsetPos = Vector3.new(0, 4, 8)
                local yawOnlyCF = CFrame.new(State.DroneCF.Position) * CFrame.Angles(0, State.DroneYaw, 0)
                local camWorldPos = (yawOnlyCF * CFrame.new(camOffsetPos)).Position
                currentCam.CFrame = CFrame.new(camWorldPos) * CFrame.Angles(0, State.DroneYaw, 0) * CFrame.Angles(math.rad(-22), 0, 0)
            end

            if throttle > 0.4 then
                State.CutThrottleHold = State.CutThrottleHold + dt
                if State.CutThrottleHold >= State.CutRestartHold then
                    State.MotorsCut = false
                    State.CutThrottleHold = 0
                    local curYaw = State.DroneYaw
                    State.TrickPostSmooth = 0.0001
                    State.TrickPostFromCF = State.DroneCF
                    State.TrickPostToCF = CFrame.new(State.DroneCF.Position) * CFrame.Angles(0, curYaw, 0)
                    State.TrickPostDur = 0.8
                    State.TrickPostPos = State.DroneCF.Position
                    State.TrickPostVel = Vector3.new(State.LinearVel.X, 0, State.LinearVel.Z)
                    State.TrickPostRecoveringFromCut = true
                    cutBtn.btn.Text = "CUT"
                    cutBtn.stroke.Color = Color3.fromRGB(255, 170, 90)
                end
            else
                State.CutThrottleHold = 0
            end
            return
        end

        -- ===== ПЛАВНОЕ ВОССТАНОВЛЕНИЕ ПОСЛЕ АВАРИИ =====
        if State.Recovering then
            State.RecoverT = math.min(State.RecoverT + dt / State.RecoverDur, 1)
            local alpha = TweenService:GetValue(State.RecoverT, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
            local blended = State.RecoverFromCF:Lerp(State.RecoverToCF, alpha)
            local wobble = math.sin(State.RecoverT * math.pi * 3) * (1 - State.RecoverT) * 0.02
            blended = blended * CFrame.Angles(wobble, 0, wobble * 0.6)

            State.AngularVel = State.AngularVel * (1 - alpha * 0.5)
            State.LinearVel = State.LinearVel * (1 - alpha * 0.5)

            State.DroneCF = blended

            if State.CameraMode == "FPV" then
                currentCam.CFrame = blended * CFrame.new(0, 1.5, 0)
            else
                local camOffsetPos = Vector3.new(0, 4, 8)
                local yawOnlyCF = CFrame.new(blended.Position) * CFrame.Angles(0, State.DroneYaw, 0)
                local camWorldPos = (yawOnlyCF * CFrame.new(camOffsetPos)).Position
                currentCam.CFrame = CFrame.new(camWorldPos) * CFrame.Angles(0, State.DroneYaw, 0) * CFrame.Angles(math.rad(-22), 0, 0)
            end

            positionDroneModel()

            if State.RecoverT >= 1 then
                State.Recovering = false
                State.Crashed = false
                State.AngularVel = Vector3.new(0, 0, 0)
                State.LinearVel = Vector3.new(0, 0, 0)
            end
            return
        end

        -- ===== АВАРИЯ =====
        if State.Crashed then
            local stabilize = Vector3.new(pitchInput * 4, 0, -rollInput * 4)
            State.AngularVel = State.AngularVel + stabilize * dt * 3
            State.AngularVel = State.AngularVel * math.max(0, 1 - dt * 1.2)

            State.LinearVel = State.LinearVel + Vector3.new(0, -45 * dt, 0)
            State.LinearVel = State.LinearVel + Vector3.new(0, throttle * State.BaseVertSpeed * dt, 0)
            State.LinearVel = State.LinearVel * math.max(0, 1 - dt * 0.6)

            local step = State.LinearVel * dt
            local rp = RaycastParams.new()
            rp.FilterDescendantsInstances = getIgnoreList(char)
            rp.FilterType = Enum.RaycastFilterType.Exclude
            local hit = nil
            if step.Magnitude > 0.001 then
                hit = Workspace:Raycast(cfPos, step, rp)
            end

            local newPos
            if hit then
                newPos = hit.Position + hit.Normal * 1.2
                local impactSpeed = State.LinearVel.Magnitude
                if impactSpeed > 45 then
                    playImpactSound(impactSpeed)
                    triggerHitEffects(impactSpeed)
                    State.StrongHits = State.StrongHits + 1
                    updateHitDots()
                    if State.StrongHits >= 3 then
                        State.DroneCF = CFrame.new(newPos) * State.DroneCF.Rotation
                        positionDroneModel()
                        stopDrone(true)
                        return
                    end
                    State.AngularVel = State.AngularVel * 1.3
                end
                State.LinearVel = hit.Normal * impactSpeed * 0.35
                if hit.Normal.Y > 0.7 then
                    State.LinearVel = State.LinearVel * 0.3
                end
            else
                newPos = cfPos + step
            end

            local angSpeed = State.AngularVel.Magnitude
            if angSpeed > 0.001 then
                local axis = State.AngularVel.Unit
                local rotCF = CFrame.fromAxisAngle(axis, angSpeed * dt)
                State.DroneCF = CFrame.new(newPos) * rotCF * State.DroneCF.Rotation
            else
                State.DroneCF = CFrame.new(newPos) * State.DroneCF.Rotation
            end

            positionDroneModel()

            local shakeOffset = Vector3.new(0, 0, 0)
            if State.ShakeT > 0 then
                State.ShakeT = math.max(0, State.ShakeT - dt)
                local m = State.ShakeMag * (State.ShakeT / 0.3)
                shakeOffset = Vector3.new(
                    (math.random() - 0.5) * m,
                    (math.random() - 0.5) * m,
                    (math.random() - 0.5) * m
                )
            end

            if State.CameraMode == "FPV" then
                currentCam.CFrame = State.DroneCF * CFrame.new(0, 1.5, 0) * CFrame.new(shakeOffset)
            else
                local camOffsetPos = Vector3.new(0, 4, 8)
                local yawOnlyCF = CFrame.new(State.DroneCF.Position) * CFrame.Angles(0, State.DroneYaw, 0)
                local camWorldPos = (yawOnlyCF * CFrame.new(camOffsetPos)).Position
                currentCam.CFrame = CFrame.new(camWorldPos + shakeOffset) * CFrame.Angles(0, State.DroneYaw, 0) * CFrame.Angles(math.rad(-22), 0, 0)
            end

            if State.AngularVel.Magnitude < 2.5 and throttle > 0.3 then
                local targetCF = CFrame.new(State.DroneCF.Position) * CFrame.Angles(0, State.DroneYaw, 0)

                State.RecoverFromCF = State.DroneCF
                State.RecoverToCF = targetCF
                State.RecoverT = 0
                State.RecoverDur = 1.5
                State.Recovering = true
                State.Crashed = false
                State.DronePitch = 0
                State.DroneRoll = 0
                State.CurrentSpeed = State.BaseSpeed
                State.CurrentVertSpeed = State.BaseVertSpeed
            end
            return
        end

        -- ===== УМНАЯ СКОРОСТЬ =====
        local moveInputMag = Vector2.new(rollInput, pitchInput).Magnitude
        if moveInputMag > 1 then moveInputMag = 1 end
        local throttleMag = math.abs(throttle)

        local targetSpeed = State.BaseSpeed + (State.MaxSpeed - State.BaseSpeed) * moveInputMag
        local targetVertSpeed = State.BaseVertSpeed + (State.MaxVertSpeed - State.BaseVertSpeed) * throttleMag

        local smoothK = math.min(1, dt * 2.5)
        State.CurrentSpeed = State.CurrentSpeed + (targetSpeed - State.CurrentSpeed) * smoothK
        State.CurrentVertSpeed = State.CurrentVertSpeed + (targetVertSpeed - State.CurrentVertSpeed) * smoothK

        speedText.Text = string.format("SPEED: %d", math.floor(State.CurrentSpeed))

        -- ===== УМНЫЙ НАКЛОН =====
        local targetTiltPitch = 0
        local targetTiltRoll  = 0

        if pitchInput > 0.02 then
            targetTiltPitch = -pitchInput * State.MaxTiltForward
        elseif pitchInput < -0.02 then
            targetTiltPitch = pitchInput * State.MaxTiltBack
        end

        if math.abs(rollInput) > 0.02 then
            targetTiltRoll = rollInput * State.MaxTiltSide
            local sideMag = math.abs(rollInput)
            targetTiltPitch = targetTiltPitch - sideMag * State.MaxTiltForward * State.SideForwardMix
        end

        targetTiltPitch = math.clamp(targetTiltPitch, -State.MaxTiltForward, State.MaxTiltForward)

        local tiltK = math.min(1, dt * 5)
        State.DronePitch = State.DronePitch + (targetTiltPitch - State.DronePitch) * tiltK
        State.DroneRoll  = State.DroneRoll  + (targetTiltRoll  - State.DroneRoll)  * tiltK

        -- ===== ПОВОРОТ =====
        if math.abs(yawInput) > 0.05 then
            State.DroneYaw = State.DroneYaw - yawInput * State.YawSpeed * dt
        end

        local yawCF = CFrame.Angles(0, State.DroneYaw, 0)
        local flatLook = yawCF.LookVector
        local flatRight = yawCF.RightVector

        local moveDir = flatLook * pitchInput + flatRight * rollInput
        if moveDir.Magnitude > 1 then moveDir = moveDir.Unit end

        local vertical = Vector3.new(0, throttle, 0)
        local desiredVel = moveDir * State.CurrentSpeed + vertical * State.CurrentVertSpeed

        State.LinearVel = desiredVel

        local stepVec = desiredVel * dt

        local rp = RaycastParams.new()
        rp.FilterDescendantsInstances = getIgnoreList(char)
        rp.FilterType = Enum.RaycastFilterType.Exclude

        local newPos = cfPos
        if stepVec.Magnitude > 0.001 then
            local ray = Workspace:Raycast(cfPos, stepVec, rp)
            if ray then
                local hitDist = (ray.Position - cfPos).Magnitude
                local allowedDist = math.max(0, hitDist - 1.2)
                newPos = cfPos + stepVec.Unit * allowedDist

                local impact = desiredVel.Magnitude
                local result = triggerCrash(ray.Normal, impact, desiredVel)

                if result == "destroy" then
                    State.DroneCF = CFrame.new(newPos)
                        * CFrame.Angles(0, State.DroneYaw, 0)
                        * CFrame.Angles(State.DronePitch, 0, State.DroneRoll)
                    positionDroneModel()
                    stopDrone(true)
                    return
                elseif result == "crash" then
                    State.DroneCF = CFrame.new(newPos) * State.DroneCF.Rotation
                    positionDroneModel()
                    return
                else
                    newPos = cfPos - stepVec.Unit * 0.05
                    State.CurrentSpeed = State.BaseSpeed
                    State.CurrentVertSpeed = State.BaseVertSpeed
                end
            else
                newPos = cfPos + stepVec
            end
        end

        -- ===== КАМЕРА =====
        State.CamBobT = State.CamBobT + dt
        local bobX = math.sin(State.CamBobT * 1.5) * 0.004 * moveInputMag
        local bobY = math.cos(State.CamBobT * 2.1) * 0.006 * moveInputMag

        local camPitch = State.DronePitch * State.CamTiltFactor
        local camRoll  = State.DroneRoll  * State.CamTiltFactor

        local shakeOffset = Vector3.new(0, 0, 0)
        if State.ShakeT > 0 then
            State.ShakeT = math.max(0, State.ShakeT - dt)
            local m = State.ShakeMag * (State.ShakeT / 0.3)
            shakeOffset = Vector3.new(
                (math.random() - 0.5) * m,
                (math.random() - 0.5) * m,
                (math.random() - 0.5) * m
            )
        end

        if State.CameraMode == "FPV" then
            local camLift = 1.5 + moveInputMag * 1.2
            local camPos = newPos + Vector3.new(0, camLift, 0)

            local camRay = Workspace:Raycast(newPos + Vector3.new(0, camLift + 4, 0), Vector3.new(0, -(camLift + 4), 0), rp)
            if camRay then
                local minY = camRay.Position.Y + 0.6
                if camPos.Y < minY then
                    camPos = Vector3.new(camPos.X, minY, camPos.Z)
                end
            end

            currentCam.CFrame = CFrame.new(camPos + shakeOffset)
                * CFrame.Angles(0, State.DroneYaw, 0)
                * CFrame.Angles(camPitch + bobX, 0, camRoll)
        else
            local camOffsetPos = Vector3.new(0, 4, 8)
            local yawOnlyCF = CFrame.new(newPos) * CFrame.Angles(0, State.DroneYaw, 0)
            local camWorldPos = (yawOnlyCF * CFrame.new(camOffsetPos)).Position

            currentCam.CFrame = CFrame.new(camWorldPos + shakeOffset)
                * CFrame.Angles(0, State.DroneYaw, 0)
                * CFrame.Angles(math.rad(-22) + bobX, 0, 0)
        end

        State.DroneCF = CFrame.new(newPos)
            * CFrame.Angles(0, State.DroneYaw, 0)
            * CFrame.Angles(State.DronePitch, 0, State.DroneRoll)

        positionDroneModel()
    end)

    table.insert(State.Connections, conn)
end

function stopDrone(broken)
    if not State.DroneActive then return end
    local lastCF = State.DroneCF
    State.DroneActive = false
    State.Crashed = false
    State.Recovering = false
    State.MotorsCut = false
    State.CutThrottleHold = 0
    State.TrickActive = false
    State.TrickPostSmooth = 0
    State.AngularVel = Vector3.new(0, 0, 0)
    State.LinearVel = Vector3.new(0, 0, 0)
    for _, c in ipairs(State.Connections) do
        pcall(function() c:Disconnect() end)
    end
    State.Connections = {}
    spawnBtn.Text = "SPAWN DRONE"
    spawnStroke.Color = Color3.fromRGB(90, 200, 255)
    statusDot.BackgroundColor3 = Color3.fromRGB(255, 70, 70)
    leftJoy.bg.Visible = false
    rightJoy.bg.Visible = false
    hitsContainer.Visible = false
    fpvRoot.Visible = false

    cutBtn.btn.Visible = false
    flipBtn.btn.Visible = false
    rollBtn.btn.Visible = false

    local model = State.DroneModel
    if model then
        for _, p in ipairs(model:GetDescendants()) do
            if p:IsA("BasePart") then
                if p.Name:sub(1, 4) == "Prop" then
                    p.Transparency = 0.3
                else
                    p.Transparency = 0
                end
            end
        end
    end

    local cam0 = Workspace.CurrentCamera
    if cam0 then cam0.FieldOfView = 70 end

    if broken then
        local cam = Workspace.CurrentCamera
        if cam then
            local char = LP.Character
            local hrp = char and char:FindFirstChild("HumanoidRootPart")
            if hrp then
                local targetCF = CFrame.lookAt(hrp.Position + Vector3.new(0, 3, 0), hrp.Position + hrp.CFrame.LookVector * 10 + Vector3.new(0, 3, 0))
                local t = 0
                local dur = 0.6
                local conn
                conn = RunService.RenderStepped:Connect(function(dt)
                    t = math.min(t + dt / dur, 1)
                    local alpha = TweenService:GetValue(t, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
                    if cam and t < 1 then
                        cam.CameraType = Enum.CameraType.Scriptable
                        cam.CFrame = lastCF:Lerp(targetCF, alpha)
                    else
                        if cam then cam.CameraType = Enum.CameraType.Custom end
                        conn:Disconnect()
                    end
                end)
            else
                cam.CameraType = Enum.CameraType.Custom
            end
        end

        destroyDroneModel()

        spawnBtn.Text = "DRONE BROKEN — SPAWN NEW"
        spawnBtn.TextColor3 = Color3.fromRGB(255, 120, 120)
        task.delay(2.5, function()
            if not State.DroneActive then
                spawnBtn.Text = "SPAWN DRONE"
                spawnBtn.TextColor3 = Color3.fromRGB(235, 235, 245)
            end
        end)
    else
        local cam = Workspace.CurrentCamera
        if cam then cam.CameraType = Enum.CameraType.Custom end
        startHoverLoop()
    end
end

-- [EVENT]
spawnBtn.MouseButton1Click:Connect(function()
    if State.DroneActive then stopDrone() else startDrone() end
end)

camBtn.MouseButton1Click:Connect(function()
    State.CameraMode = (State.CameraMode == "FPV") and "THIRD" or "FPV"
    camBtn.Text = "CAM: " .. State.CameraMode
    if State.DroneActive then
        fpvRoot.Visible = (State.CameraMode == "FPV")
        setDroneVisibilityForFPV(State.CameraMode == "FPV")
    end
end)

LP.CharacterAdded:Connect(function()
    task.wait(0.5)
    if State.DroneActive then stopDrone() end
end)
