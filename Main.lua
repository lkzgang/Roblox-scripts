local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local CoreGui = game:GetService("CoreGui")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local SoundService = game:GetService("SoundService")
local ProximityPromptService = game:GetService("ProximityPromptService")
local Debris = game:GetService("Debris")

local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")
local Camera = workspace.CurrentCamera

--========================================================--
-- CONFIGURACION
--========================================================--

local CFG_FILE = "lkzgang_settings.txt"
local HasEnteredPanel = false

--========================================================--
-- AUDIO DE TOGGLES
--========================================================--

local function playToggleSound()
    task.spawn(function()
        local url = "https://files.catbox.moe/so5gi0.mp3"
        local fileName = "lkzgang_toggle.mp3"

        if isfile and writefile and not isfile(fileName) then
            pcall(function()
                local audioData = game:HttpGet(url)
                writefile(fileName, audioData)
            end)
        end

        local sound = Instance.new("Sound")
        sound.Parent = workspace.CurrentCamera
        sound.SoundId = (getcustomasset and isfile and isfile(fileName) and getcustomasset(fileName)) or url
        sound.Volume = 1.1
        sound.TimePosition = 0.28
        sound:Play()

        sound.Ended:Connect(function()
            sound:Destroy()
        end)
    end)
end

--========================================================--
-- LIMPIEZA PREVIA
--========================================================--

pcall(function()
    if CoreGui:FindFirstChild("CHINOHUB_ModernUI") then CoreGui.CHINOHUB_ModernUI:Destroy() end
    if CoreGui:FindFirstChild("LKZGANG_OpenButton") then CoreGui.LKZGANG_OpenButton:Destroy() end
    if PlayerGui:FindFirstChild("LKZGANG_OpenButton") then PlayerGui.LKZGANG_OpenButton:Destroy() end
    pcall(function() if gethui and gethui():FindFirstChild("LKZGANG_OpenButton") then gethui().LKZGANG_OpenButton:Destroy() end end)
    if CoreGui:FindFirstChild("FloatingSnapGui") then CoreGui.FloatingSnapGui:Destroy() end
    if CoreGui:FindFirstChild("AstralProjectionGui") then CoreGui.AstralProjectionGui:Destroy() end
    if CoreGui:FindFirstChild("ShadowBlock_Visuals") then CoreGui.ShadowBlock_Visuals:Destroy() end
    if PlayerGui:FindFirstChild("CHINOHUB_ModernUI") then PlayerGui.CHINOHUB_ModernUI:Destroy() end
    if PlayerGui:FindFirstChild("ShadowBlock_Visuals") then PlayerGui.ShadowBlock_Visuals:Destroy() end
    if workspace:FindFirstChild("AK_SurfaceCamPart") then workspace.AK_SurfaceCamPart:Destroy() end
end)

--========================================================--
-- SCREEN GUI PARA VISUALES (FOV, ESP, LINEAS)
--========================================================--

local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "ShadowBlock_Visuals"
ScreenGui.ResetOnSpawn = false
ScreenGui.IgnoreGuiInset = true
ScreenGui.DisplayOrder = 999999
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

pcall(function()
    ScreenGui.Parent = gethui and gethui() or CoreGui
end)
if not ScreenGui.Parent then ScreenGui.Parent = PlayerGui end

--========================================================--
-- ELEMENTOS VISUALES MIGRADOS
--========================================================--

local SettingsVisual = {
    Box = false,
    Lines = false,
    FOV = false,
    TargetLine = false,

    FOVRadius = 150,
    FOVMin = 145,
    FOVMax = 155,
    FOVSpeed = 2,

    LineOriginY = 1,
    LineTargetOffset = 0,

    TargetLineThickness = 1,
    TargetMarkerSize = 7
}

local CurrentTarget = nil
local FOVTime = 0

local FOVCircle = Instance.new("Frame")
FOVCircle.Name = "FOVCircle"
FOVCircle.AnchorPoint = Vector2.new(0.5, 0.5)
FOVCircle.Position = UDim2.fromScale(0.5, 0.5)
FOVCircle.Size = UDim2.fromOffset(SettingsVisual.FOVRadius * 2, SettingsVisual.FOVRadius * 2)
FOVCircle.BackgroundTransparency = 1
FOVCircle.Visible = false
FOVCircle.ZIndex = 50
FOVCircle.Parent = ScreenGui

local FOVCorner = Instance.new("UICorner")
FOVCorner.CornerRadius = UDim.new(1, 0)
FOVCorner.Parent = FOVCircle

local FOVStroke = Instance.new("UIStroke")
FOVStroke.Thickness = 1
FOVStroke.Transparency = 0.15
FOVStroke.Color = Color3.fromRGB(0, 212, 255)
FOVStroke.Parent = FOVCircle

local TargetLine = Instance.new("Frame")
TargetLine.Name = "TargetLine"
TargetLine.AnchorPoint = Vector2.new(0.5, 0.5)
TargetLine.BackgroundColor3 = Color3.fromRGB(0, 255, 100)
TargetLine.BackgroundTransparency = 0.05
TargetLine.BorderSizePixel = 0
TargetLine.Size = UDim2.fromOffset(0, SettingsVisual.TargetLineThickness)
TargetLine.Visible = false
TargetLine.ZIndex = 20
TargetLine.Parent = ScreenGui

local TargetMarker = Instance.new("Frame")
TargetMarker.Name = "TargetMarker"
TargetMarker.Size = UDim2.fromOffset(SettingsVisual.TargetMarkerSize, SettingsVisual.TargetMarkerSize)
TargetMarker.AnchorPoint = Vector2.new(0.5, 0.5)
TargetMarker.BackgroundColor3 = Color3.fromRGB(0, 255, 100)
TargetMarker.BorderSizePixel = 0
TargetMarker.Visible = false
TargetMarker.ZIndex = 30
TargetMarker.Parent = ScreenGui

local MarkerCorner = Instance.new("UICorner")
MarkerCorner.CornerRadius = UDim.new(1, 0)
MarkerCorner.Parent = TargetMarker

local MarkerStroke = Instance.new("UIStroke")
MarkerStroke.Thickness = 1
MarkerStroke.Color = Color3.fromRGB(0, 212, 255)
MarkerStroke.Parent = TargetMarker

local VisualPlayerObjects = {}

local function CreateVisualPlayerObjects(player)
    if player == LocalPlayer then return end
    local data = {}

    local box = Instance.new("SelectionBox")
    box.Name = "ESPBox"
    box.LineThickness = 0.015
    box.Color3 = Color3.fromRGB(0, 212, 255)
    box.SurfaceTransparency = 1
    box.Visible = false
    box.Parent = ScreenGui
    data.Box = box

    local line = Instance.new("Frame")
    line.Name = "ESPLine"
    line.AnchorPoint = Vector2.new(0.5, 0.5)
    line.BackgroundColor3 = Color3.fromRGB(0, 212, 255)
    line.BackgroundTransparency = 0.1
    line.BorderSizePixel = 0
    line.Size = UDim2.fromOffset(0, 1)
    line.Visible = false
    line.ZIndex = 10
    line.Parent = ScreenGui
    data.Line = line

    VisualPlayerObjects[player] = data
end

local function RemoveVisualPlayerObjects(player)
    if CurrentTarget == player then
        CurrentTarget = nil
        TargetLine.Visible = false
        TargetMarker.Visible = false
    end

    local data = VisualPlayerObjects[player]
    if not data then return end

    for _, object in pairs(data) do
        if object then object:Destroy() end
    end
    VisualPlayerObjects[player] = nil
end

for _, pl in ipairs(Players:GetPlayers()) do
    CreateVisualPlayerObjects(pl)
end
Players.PlayerAdded:Connect(CreateVisualPlayerObjects)
Players.PlayerRemoving:Connect(RemoveVisualPlayerObjects)

local function HasLineOfSight(targetCharacter, targetHead)
    local myCharacter = LocalPlayer.Character
    if not myCharacter then return false end

    local myHead = myCharacter:FindFirstChild("Head")
    if not myHead then return false end

    local origin = myHead.Position
    local direction = targetHead.Position - origin

    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    params.FilterDescendantsInstances = {myCharacter, targetCharacter}
    params.IgnoreWater = true

    local result = workspace:Raycast(origin, direction, params)
    return result == nil
end

local function GetBestVisualTarget()
    local center = Vector2.new(Camera.ViewportSize.X / 2, Camera.ViewportSize.Y / 2)
    local bestPlayer = nil
    local bestDistance = SettingsVisual.FOVRadius

    for player in pairs(VisualPlayerObjects) do
        local character = player.Character
        if character then
            local head = character:FindFirstChild("Head") or character:FindFirstChild("UpperTorso") or character:FindFirstChild("Torso")

            if head then
                local position, visible = Camera:WorldToViewportPoint(head.Position)
                if visible and position.Z > 0 then
                    local screenPosition = Vector2.new(position.X, position.Y)
                    local distance = (screenPosition - center).Magnitude

                    if distance <= SettingsVisual.FOVRadius and distance < bestDistance then
                        bestDistance = distance
                        bestPlayer = player
                    end
                end
            end
        end
    end
    return bestPlayer
end

local function UpdateTargetLine()
    if not SettingsVisual.TargetLine or not CurrentTarget then
        TargetLine.Visible = false
        TargetMarker.Visible = false
        return
    end

    local myCharacter = LocalPlayer.Character
    local targetCharacter = CurrentTarget.Character
    if not myCharacter or not targetCharacter then
        TargetLine.Visible = false
        TargetMarker.Visible = false
        return
    end

    local myHead = myCharacter:FindFirstChild("Head")
    local targetHead = targetCharacter:FindFirstChild("Head") or targetCharacter:FindFirstChild("UpperTorso") or targetCharacter:FindFirstChild("Torso")
    if not myHead or not targetHead then
        TargetLine.Visible = false
        TargetMarker.Visible = false
        return
    end

    local myPosition, myVisible = Camera:WorldToViewportPoint(myHead.Position)
    local targetPosition, targetVisible = Camera:WorldToViewportPoint(targetHead.Position)

    if not myVisible or not targetVisible or myPosition.Z <= 0 or targetPosition.Z <= 0 then
        TargetLine.Visible = false
        TargetMarker.Visible = false
        return
    end

    local from = Vector2.new(myPosition.X, myPosition.Y)
    local target = Vector2.new(targetPosition.X, targetPosition.Y)
    local difference = target - from
    local length = difference.Magnitude

    if length <= 0 then return end

    local visible = HasLineOfSight(targetCharacter, targetHead)
    if visible then
        TargetLine.BackgroundColor3 = Color3.fromRGB(0, 255, 100)
        TargetMarker.BackgroundColor3 = Color3.fromRGB(0, 255, 100)
    else
        TargetLine.BackgroundColor3 = Color3.fromRGB(0, 212, 255)
        TargetMarker.BackgroundColor3 = Color3.fromRGB(0, 212, 255)
    end

    TargetLine.Position = UDim2.fromOffset((from.X + target.X) / 2, (from.Y + target.Y) / 2)
    TargetLine.Size = UDim2.fromOffset(length, SettingsVisual.TargetLineThickness)
    TargetLine.Rotation = math.deg(math.atan2(difference.Y, difference.X))
    TargetLine.Visible = true

    TargetMarker.Position = UDim2.fromOffset(target.X, target.Y)
    TargetMarker.Visible = true
end

--========================================================--
-- VARIABLES DE ESTADOS Y CONTROL
--========================================================--

local ThemeColor = Color3.fromRGB(0, 212, 255)
local DynamicColorElements = {}
local MainHubFrameRef = nil

local SilentAimEnabled = false
local TargetHitPart = "Neck"
local CurrentLockedTarget = nil
local WallbangEnabled = false

local P = {}

local InfiniteJumpEnabled = false
local JumpPowerBypassValue = 50
local InfStaminaEnabled = false
local OriginalSprintUpdate = nil
local AutoSprintLoop = nil

local SpeedHackEnabled = false
local SpeedValue = 4
local HeadHidingAntiAim = false

local SkipCratesEnabled = false
local PotatoBoostEnabled = false
local OriginalCameraFOV = Camera.FieldOfView

local AutoSafeDamageEnabled = false
local AutoSafeActive = false
local AutoSafeDepth = 25
local SavedAutoSafeY = nil
local TargetAutoSafeY = nil
local FrozenCameraCFrame = nil

local PlayerESP_Name = false
local PlayerESP_Health = false
local PlayerESP_Dist = false
local PlayerESP_Highlight = false
local WeaponESPEnabled = false
local ItemESPEnabled = false

local GunModsActive = false
local FireRateVal = 1000
local AccuracyVal = 1
local RecoilVal = 0
local ReloadVal = 0.1
local AutomaticVal = true
local DurabilityVal = 999999999

local MeleeAuraEnabled = false
local AutoAttackEnabled = false
local SavedMeleeAttributes = {}

-- TUNING DE VEHÍCULOS
local VehAcceleration = 20
local VehBraking = 40
local VehDeceleration = 10
local VehForwardMaxSpeed = 120
local VehReverseMaxSpeed = 45
local VehSuspension = 2

local VehAcceleration_Enabled = true
local VehBraking_Enabled = true
local VehDeceleration_Enabled = true
local VehForwardMaxSpeed_Enabled = true
local VehReverseMaxSpeed_Enabled = true
local VehSuspension_Enabled = true

local AutoPickupEnabled = false
local AutoPickupRadius = 85
local AutoInteractEnabled = false
local HideNameEnabled = false

local HighlightCache = {}
local PlayerBillboards = {}
local WeaponBillboardCache = {}
local WeaponCacheTokens = {}
local ItemDrawingsCache = {}
local RegisteredWeaponDB = {}
local VelocityHistory = {}

local FloatingSnapActive = false
local FloatingSnapDepth = 15
local FloatingSavedSurfaceY = nil
local FloatingTargetY = nil

local AstralActive = false
local AstralOrb = nil
local AstralConnection = nil
local AstralSpeed = 40
local FrozenCharCF = nil

local RemotesFolder = ReplicatedStorage:WaitForChild("Remotes", 10)
local SendRemote = RemotesFolder and RemotesFolder:FindFirstChild("Send")
local GetRemote = RemotesFolder and RemotesFolder:FindFirstChild("Get")
local DroppedItems = workspace:WaitForChild("DroppedItems", 10)
local ItemsFolder = ReplicatedStorage:WaitForChild("Items", 10)
local GunsFolder = ItemsFolder and ItemsFolder:FindFirstChild("gun")
local MeleeFolder = ItemsFolder and ItemsFolder:FindFirstChild("melee")
local ThrowableFolder = ItemsFolder and ItemsFolder:FindFirstChild("throwable")

local RemoteCounter
pcall(function()
    for _, obj in ipairs(getgc(true)) do
        if typeof(obj) == "table" and rawget(obj, "event") and rawget(obj, "func") then
            RemoteCounter = obj
            break
        end
    end
end)

local RawCallCount = 0
local function FireServerHook(...)
    if not SendRemote then return end
    local args = {...}
    if RemoteCounter and type(RemoteCounter.event) == "number" then
        RemoteCounter.event = RemoteCounter.event + 1
        pcall(function() SendRemote:FireServer(RemoteCounter.event, unpack(args)) end)
    else
        RawCallCount = RawCallCount + 1
        pcall(function() SendRemote:FireServer(RawCallCount, unpack(args)) end)
    end
end

local function InvokeServerHook(...)
    if not GetRemote then return end
    local args = {...}
    if RemoteCounter and type(RemoteCounter.func) == "number" then
        RemoteCounter.func = RemoteCounter.func + 1
        local ok, res = pcall(function() return GetRemote:InvokeServer(RemoteCounter.func, unpack(args)) end)
        return res
    else
        local ok, res = pcall(function() return GetRemote:InvokeServer(unpack(args)) end)
        return res
    end
end

--========================================================--
-- SISTEMA DE NIEVE
--========================================================--

local ActiveSnowContainers = {}

local function AttachSnowEffect(parentFrame)
    local container = Instance.new("Frame")
    container.Name = "SnowContainer"
    container.Size = UDim2.new(1, 0, 1, 0)
    container.BackgroundTransparency = 1
    container.ClipsDescendants = true
    container.ZIndex = 2
    container.Parent = parentFrame
    Instance.new("UICorner", container).CornerRadius = UDim.new(0, 16)
    
    table.insert(ActiveSnowContainers, container)

    task.spawn(function()
        while container.Parent do
            task.wait(math.random(7, 18) / 100)
            task.spawn(function()
                if not container.Parent then return end
                local startX = math.random()
                local size = math.random(2, 5)
                local flake = Instance.new("Frame", container)
                flake.Size = UDim2.new(0, size, 0, size)
                flake.Position = UDim2.new(startX, 0, -0.1, 0)
                flake.BackgroundColor3 = (math.random(1, 3) == 1 and Color3.fromRGB(255, 255, 255)) or ThemeColor
                flake.BackgroundTransparency = math.random(20, 50) / 100
                flake.BorderSizePixel = 0
                flake.ZIndex = 2
                Instance.new("UICorner", flake).CornerRadius = UDim.new(1, 0)

                local fallTime = math.random(18, 35) / 10
                local tw = TweenService:Create(flake, TweenInfo.new(fallTime, Enum.EasingStyle.Linear), {
                    Position = UDim2.new(startX + (math.random(-4, 4) / 100), 0, 1.1, 0),
                    BackgroundTransparency = 1
                })
                tw:Play()
                tw.Completed:Connect(function()
                    flake:Destroy()
                end)
            end)
        end
    end)
end

--========================================================--
-- BASE DE DATOS Y ENGINES
--========================================================--

local RarityColors = {
    Common = Color3.fromRGB(255, 255, 255),
    Uncommon = Color3.fromRGB(99, 255, 52),
    Rare = Color3.fromRGB(51, 170, 255),
    Epic = Color3.fromRGB(237, 44, 255),
    Legendary = Color3.fromRGB(255, 150, 0),
    Omega = Color3.fromRGB(255, 20, 51)
}

local function registerFolderItems(folder)
    if not folder then return end
    for _, item in ipairs(folder:GetChildren()) do
        if item:IsA("Tool") then
            local handle = item:FindFirstChild("Handle")
            local dName = item:GetAttribute("DisplayName") or item.Name
            local iId = item:GetAttribute("ItemId") or item:GetAttribute("Id") or item.Name
            local rarity = item:GetAttribute("RarityName") or "Common"
            local img = item:GetAttribute("ImageId") or "rbxassetid://7072725737"
            local key
            if handle then
                local mesh = handle:FindFirstChildOfClass("SpecialMesh")
                if mesh and mesh.MeshId ~= "" then
                    key = mesh.MeshId .. (mesh.TextureId or "") .. "_RARITY_" .. rarity
                elseif handle:IsA("MeshPart") and handle.MeshId ~= "" then
                    key = handle.MeshId .. (handle.TextureID or "") .. "_RARITY_" .. rarity
                end
            end
            if not key and iId ~= "" and iId ~= item.Name then key = "ITEMID_" .. iId .. "_RARITY_" .. rarity end
            if not key then key = "NAME_" .. dName .. "_" .. item.Name .. "_RARITY_" .. rarity end
            RegisteredWeaponDB[key] = {Name = dName, Rarity = rarity, ImageId = img, ToolName = item.Name}
        end
    end
end

if ItemsFolder then
    for _, sub in ipairs({"gun", "melee", "throwable", "consumable", "farming", "misc", "rod", "fish"}) do
        registerFolderItems(ItemsFolder:FindFirstChild(sub))
    end
end

local function getWeaponData(tool)
    if not tool or not tool:IsA("Tool") then return nil end
    local handle = tool:FindFirstChild("Handle")
    local dName = tool:GetAttribute("DisplayName") or tool.Name
    local iId = tool:GetAttribute("ItemId") or tool:GetAttribute("Id") or tool.Name
    local rarity = tool:GetAttribute("RarityName") or "Common"
    local key
    if handle then
        local mesh = handle:FindFirstChildOfClass("SpecialMesh")
        if mesh and mesh.MeshId ~= "" then key = mesh.MeshId .. (mesh.TextureId or "") .. "_RARITY_" .. rarity
        elseif handle:IsA("MeshPart") and handle.MeshId ~= "" then key = handle.MeshId .. (handle.TextureID or "") .. "_RARITY_" .. rarity end
    end
    if not key and iId ~= "" and iId ~= tool.Name then key = "ITEMID_" .. iId .. "_RARITY_" .. rarity end
    if not key then key = "NAME_" .. dName .. "_" .. tool.Name .. "_RARITY_" .. rarity end
    return RegisteredWeaponDB[key]
end

local function getPing()
    local pGui = LocalPlayer:F
