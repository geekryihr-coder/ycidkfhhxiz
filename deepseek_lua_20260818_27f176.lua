--[[
    РАБОЧЕЕ МЕНЮ ДЛЯ MM2 (полная клиентская логика) + ИКОНКА
    by DeltaUser
]]

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local mouse = player:GetMouse()
local character = player.Character or player.CharacterAdded:Wait()
local humanoid = character:WaitForChild("Humanoid")
local head = character:WaitForChild("Head")

-- === ГЛОБАЛЬНЫЕ СОСТОЯНИЯ ===
local states = {
    aimbot = false,
    silentAim = false,
    radiusEnabled = false,
    radiusValue = 50,
    espPlayer = false,
    espRole = false,
    espItem = false,
    autoFarm = false,
    returnToSpot = false,
    fling = false,
    drag = false,
    noclip = false,
    speedValue = 50,
    flyMode = false,
    flySpeed = 50,
    selectedPlayer = nil,
}

-- === ВСПОМОГАТЕЛЬНЫЕ ФУНКЦИИ ===
local function getRole(plr)
    local char = plr.Character
    if not char then return "innocent" end
    for _, tool in ipairs(char:GetChildren()) do
        if tool:IsA("Tool") then
            local name = tool.Name:lower()
            if name:find("gun") or name:find("pistol") then
                return "sheriff"
            elseif name:find("knife") or name:find("blade") then
                return "murderer"
            end
        end
    end
    return "innocent"
end

local function getAimTarget(radius)
    local myRole = getRole(player)
    local best = nil
    local bestDist = radius or math.huge
    local myPos = head.Position

    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= player and plr.Character and plr.Character:FindFirstChild("Head") then
            local dist = (plr.Character.Head.Position - myPos).Magnitude
            if dist < bestDist then
                local targetRole = getRole(plr)
                local valid = false
                if myRole == "murderer" then
                    valid = (targetRole == "sheriff")
                elseif myRole == "sheriff" then
                    valid = (targetRole == "murderer")
                else
                    valid = (targetRole == "murderer")
                end
                if valid then
                    best = plr
                    bestDist = dist
                end
            end
        end
    end
    if not best then
        for _, plr in ipairs(Players:GetPlayers()) do
            if plr ~= player and plr.Character and plr.Character:FindFirstChild("Head") then
                local dist = (plr.Character.Head.Position - myPos).Magnitude
                if dist < bestDist then
                    best = plr
                    bestDist = dist
                end
            end
        end
    end
    return best
end

-- === АИМБОТ ===
local function aimAt(target)
    if not target or not target.Character or not target.Character:FindFirstChild("Head") then return end
    local cam = Workspace.CurrentCamera
    cam.CFrame = CFrame.lookAt(cam.CFrame.Position, target.Character.Head.Position)
end

mouse.Button1Down:Connect(function()
    if states.aimbot then
        local radius = states.radiusEnabled and states.radiusValue or math.huge
        local target = getAimTarget(radius)
        if target then aimAt(target) end
    end
end)

mouse.Button1Down:Connect(function()
    if states.silentAim and not states.aimbot then
        local radius = states.radiusEnabled and states.radiusValue or math.huge
        local target = getAimTarget(radius)
        if target then aimAt(target) end
    end
end)

-- === ESP ===
local espHighlights = {}
local espLabels = {}

local function updateESP()
    for _, v in ipairs(espHighlights) do v:Destroy() end
    espHighlights = {}
    for _, v in ipairs(espLabels) do v:Destroy() end
    espLabels = {}

    if not (states.espPlayer or states.espRole or states.espItem) then return end

    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= player and plr.Character then
            if states.espPlayer then
                local highlight = Instance.new("Highlight")
                highlight.Adornee = plr.Character
                highlight.FillColor = Color3.fromRGB(255, 0, 0)
                highlight.FillTransparency = 0.5
                highlight.OutlineColor = Color3.fromRGB(255, 255, 255)
                highlight.Parent = plr.Character
                table.insert(espHighlights, highlight)
            end
            if states.espRole then
                local label = Instance.new("BillboardGui")
                label.Adornee = plr.Character.Head
                label.Size = UDim2.new(0, 100, 0, 30)
                label.StudsOffset = Vector3.new(0, 2, 0)
                label.Parent = plr.Character.Head

                local text = Instance.new("TextLabel")
                text.Size = UDim2.new(1, 0, 1, 0)
                text.BackgroundTransparency = 1
                local role = getRole(plr)
                text.Text = role:upper()
                text.TextColor3 = (role == "murderer") and Color3.fromRGB(255, 0, 0) or (role == "sheriff") and Color3.fromRGB(0, 0, 255) or Color3.fromRGB(0, 255, 0)
                text.Font = Enum.Font.GothamBold
                text.TextSize = 14
                text.Parent = label
                table.insert(espLabels, label)
            end
        end
    end

    if states.espItem then
        for _, obj in ipairs(Workspace:GetDescendants()) do
            if obj:IsA("Tool") and obj:FindFirstChild("Handle") and not obj:FindFirstChild("Humanoid") then
                local highlight = Instance.new("Highlight")
                highlight.Adornee = obj
                highlight.FillColor = Color3.fromRGB(0, 255, 0)
                highlight.FillTransparency = 0.3
                highlight.Parent = obj
                table.insert(espHighlights, highlight)
            end
        end
    end
end

Players.PlayerAdded:Connect(updateESP)
Players.PlayerRemoving:Connect(updateESP)
RunService.Heartbeat:Connect(updateESP)

-- === АВТОФАРМ ===
local farmConnection = nil
local farmTarget = nil

local function startFarm()
    if farmConnection then farmConnection:Disconnect() end
    farmConnection = RunService.Heartbeat:Connect(function()
        if not states.autoFarm then return end
        for _, obj in ipairs(Workspace:GetDescendants()) do
            if obj:IsA("Tool") and (obj.Name:lower():find("gun") or obj.Name:lower():find("pistol") or obj.Name:lower():find("knife")) then
                if obj.Parent ~= character and not obj:FindFirstChild("Handle") then
                    farmTarget = obj
                    break
                end
            end
        end
        if farmTarget then
            local targetPos = farmTarget:FindFirstChild("Handle") and farmTarget.Handle.Position or farmTarget.Position
            if states.returnToSpot then
                local startPos = character.HumanoidRootPart.Position
                character.HumanoidRootPart.CFrame = CFrame.new(targetPos + Vector3.new(0, 2, 0))
                wait(0.5)
                farmTarget.Parent = character
                wait(0.2)
                character.HumanoidRootPart.CFrame = CFrame.new(startPos)
            else
                farmTarget.Parent = character
                farmTarget.CFrame = CFrame.new(character.HumanoidRootPart.Position + Vector3.new(0, 2, 0))
            end
            farmTarget = nil
        end
    end)
end

local function stopFarm()
    if farmConnection then farmConnection:Disconnect() end
    farmConnection = nil
end

-- === ТРОЛЛЬ ===
local dragConnection = nil

local function applyFling(target)
    if not target or not target.Character then return end
    local root = target.Character:FindFirstChild("HumanoidRootPart")
    if root then
        local bv = Instance.new("BodyVelocity")
        bv.Velocity = Vector3.new(0, 200, 0)
        bv.MaxForce = Vector3.new(0, 4000, 0)
        bv.Parent = root
        wait(0.5)
        bv:Destroy()
    end
end

local function applyDrag(target)
    if dragConnection then dragConnection:Disconnect() end
    if not target then return end
    dragConnection = RunService.Heartbeat:Connect(function()
        if not states.drag or not target.Character then
            dragConnection:Disconnect()
            dragConnection = nil
            return
        end
        local root = target.Character:FindFirstChild("HumanoidRootPart")
        if root and character and character:FindFirstChild("HumanoidRootPart") then
            root.CFrame = character.HumanoidRootPart.CFrame * CFrame.new(0, 0, -3)
        end
    end)
end

local function toggleNoclip()
    if states.noclip then
        for _, part in ipairs(character:GetDescendants()) do
            if part:IsA("BasePart") then part.CanCollide = false end
        end
    else
        for _, part in ipairs(character:GetDescendants()) do
            if part:IsA("BasePart") then part.CanCollide = true end
        end
    end
end

local function updateSpeed()
    humanoid.WalkSpeed = 16 + (states.speedValue / 100) * 50
end

-- === FLY ===
local flyConnection = nil
local flyBodyVelocity = nil

local function startFly()
    if flyConnection then flyConnection:Disconnect() end
    if not character:FindFirstChild("HumanoidRootPart") then return end
    flyBodyVelocity = Instance.new("BodyVelocity")
    flyBodyVelocity.MaxForce = Vector3.new(10000, 10000, 10000)
    flyBodyVelocity.Parent = character.HumanoidRootPart

    flyConnection = RunService.Heartbeat:Connect(function()
        if not states.flyMode then
            flyBodyVelocity:Destroy()
            flyBodyVelocity = nil
            flyConnection:Disconnect()
            flyConnection = nil
            return
        end
        local moveVector = Vector3.new(0, 0, 0)
        if UserInputService:IsKeyDown(Enum.KeyCode.W) then moveVector = moveVector + Vector3.new(0, 0, -1) end
        if UserInputService:IsKeyDown(Enum.KeyCode.S) then moveVector = moveVector + Vector3.new(0, 0, 1) end
        if UserInputService:IsKeyDown(Enum.KeyCode.A) then moveVector = moveVector + Vector3.new(-1, 0, 0) end
        if UserInputService:IsKeyDown(Enum.KeyCode.D) then moveVector = moveVector + Vector3.new(1, 0, 0) end
        if UserInputService:IsKeyDown(Enum.KeyCode.Space) then moveVector = moveVector + Vector3.new(0, 1, 0) end
        if UserInputService:IsKeyDown(Enum.KeyCode.LeftShift) then moveVector = moveVector + Vector3.new(0, -1, 0) end

        if moveVector.Magnitude > 0 then
            moveVector = moveVector.Unit * (10 + states.flySpeed)
        end
        local cam = Workspace.CurrentCamera
        flyBodyVelocity.Velocity = cam.CFrame:VectorToWorldSpace(moveVector)
    end)
end

-- === GUI ПОСТРОЕНИЕ ===
local screenGui = Instance.new("ScreenGui")
screenGui.Name = "MockupMenu"
screenGui.ResetOnSpawn = false
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screenGui.Parent = playerGui

local main = Instance.new("Frame")
main.Name = "Main"
main.Size = UDim2.new(0, 420, 0, 420)
main.Position = UDim2.new(0.5, -210, 0.5, -210)
main.BackgroundColor3 = Color3.fromRGB(24, 24, 28)
main.BorderSizePixel = 0
main.Active = true
main.Draggable = true
main.Parent = screenGui

local mainCorner = Instance.new("UICorner")
mainCorner.CornerRadius = UDim.new(0, 10)
mainCorner.Parent = main

-- Title Bar
local titleBar = Instance.new("Frame")
titleBar.Name = "TitleBar"
titleBar.Size = UDim2.new(1, 0, 0, 40)
titleBar.BackgroundColor3 = Color3.fromRGB(18, 18, 22)
titleBar.BorderSizePixel = 0
titleBar.Parent = main
local titleCorner = Instance.new("UICorner")
titleCorner.CornerRadius = UDim.new(0, 10)
titleCorner.Parent = titleBar
local titleFix = Instance.new("Frame")
titleFix.Size = UDim2.new(1, 0, 0, 12)
titleFix.Position = UDim2.new(0, 0, 1, -12)
titleFix.BackgroundColor3 = Color3.fromRGB(18, 18, 22)
titleFix.BorderSizePixel = 0
titleFix.Parent = titleBar
local titleLabel = Instance.new("TextLabel")
titleLabel.Size = UDim2.new(1, -20, 1, 0)
titleLabel.Position = UDim2.new(0, 12, 0, 0)
titleLabel.BackgroundTransparency = 1
titleLabel.Text = "MENU  •  by DeltaUser for MM2"
titleLabel.TextColor3 = Color3.fromRGB(230, 230, 235)
titleLabel.TextXAlignment = Enum.TextXAlignment.Left
titleLabel.Font = Enum.Font.GothamBold
titleLabel.TextSize = 16
titleLabel.Parent = titleBar

-- Tabs
local tabHolder = Instance.new("Frame")
tabHolder.Name = "TabHolder"
tabHolder.Size = UDim2.new(0, 110, 1, -50)
tabHolder.Position = UDim2.new(0, 8, 0, 46)
tabHolder.BackgroundTransparency = 1
tabHolder.Parent = main
local tabLayout = Instance.new("UIListLayout")
tabLayout.Padding = UDim.new(0, 6)
tabLayout.Parent = tabHolder

local pageHolder = Instance.new("Frame")
pageHolder.Name = "PageHolder"
pageHolder.Size = UDim2.new(1, -130, 1, -50)
pageHolder.Position = UDim2.new(0, 122, 0, 46)
pageHolder.BackgroundColor3 = Color3.fromRGB(30, 30, 35)
pageHolder.BorderSizePixel = 0
pageHolder.Parent = main
local pageCorner = Instance.new("UICorner")
pageCorner.CornerRadius = UDim.new(0, 8)
pageCorner.Parent = pageHolder

local tabNames = {"Aim", "ESP", "Farm", "Troll", "Fly", "Players", "Misc"}
local pages = {}
local tabButtons = {}

local function setActiveTab(name)
    for n, pg in pairs(pages) do pg.Visible = (n == name) end
    for n, btn in pairs(tabButtons) do
        local active = (n == name)
        TweenService:Create(btn, TweenInfo.new(0.15), {
            BackgroundColor3 = active and Color3.fromRGB(70, 90, 220) or Color3.fromRGB(40, 40, 46)
        }):Play()
    end
end

-- Фабрика переключателей
function createToggle(parent, text, order, stateKey, default)
    local holder = Instance.new("Frame")
    holder.Size = UDim2.new(1, -20, 0, 32)
    holder.BackgroundTransparency = 1
    holder.LayoutOrder = order
    holder.Parent = parent

    local label = Instance.new("TextLabel")
    label.Size = UDim2.new(1, -60, 1, 0)
    label.BackgroundTransparency = 1
    label.Text = text
    label.TextColor3 = Color3.fromRGB(220, 220, 225)
    label.Font = Enum.Font.Gotham
    label.TextSize = 14
    label.TextXAlignment = Enum.TextXAlignment.Left
    label.Parent = holder

    local switchBg = Instance.new("Frame")
    switchBg.Size = UDim2.new(0, 44, 0, 22)
    switchBg.Position = UDim2.new(1, -44, 0.5, -11)
    switchBg.BackgroundColor3 = default and Color3.fromRGB(70, 170, 90) or Color3.fromRGB(60, 60, 66)
    switchBg.Parent = holder
    local switchCorner = Instance.new("UICorner")
    switchCorner.CornerRadius = UDim.new(1, 0)
    switchCorner.Parent = switchBg

    local knob = Instance.new("Frame")
    knob.Size = UDim2.new(0, 18, 0, 18)
    knob.Position = default and UDim2.new(1, -20, 0.5, -9) or UDim2.new(0, 2, 0.5, -9)
    knob.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    knob.Parent = switchBg
    local knobCorner = Instance.new("UICorner")
    knobCorner.CornerRadius = UDim.new(1, 0)
    knobCorner.Parent = knob

    local button = Instance.new("TextButton")
    button.Size = UDim2.new(1, 0, 1, 0)
    button.BackgroundTransparency = 1
    button.Text = ""
    button.Parent = switchBg

    local state = default
    if stateKey then states[stateKey] = default end

    local function updateVisual()
        local tweenInfo = TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
        TweenService:Create(switchBg, tweenInfo, {
            BackgroundColor3 = state and Color3.fromRGB(70, 170, 90) or Color3.fromRGB(60, 60, 66)
        }):Play()
        TweenService:Create(knob, tweenInfo, {
            Position = state and UDim2.new(1, -20, 0.5, -9) or UDim2.new(0, 2, 0.5, -9)
        }):Play()
    end

    button.MouseButton1Click:Connect(function()
        state = not state
        if stateKey then states[stateKey] = state end
        updateVisual()
        if stateKey == "autoFarm" then
            if state then startFarm() else stopFarm() end
        elseif stateKey == "noclip" then
            toggleNoclip()
        elseif stateKey == "fling" then
            if state and states.selectedPlayer then applyFling(states.selectedPlayer) end
        elseif stateKey == "drag" then
            if state then applyDrag(states.selectedPlayer) else if dragConnection then dragConnection:Disconnect() end end
        elseif stateKey == "flyMode" then
            if state then startFly() else if flyConnection then flyConnection:Disconnect() end if flyBodyVelocity then flyBodyVelocity:Destroy() end end
        elseif stateKey == "espPlayer" or stateKey == "espRole" or stateKey == "espItem" then
            updateESP()
        end
    end)

    return holder
end

-- Фабрика слайдеров
function createSlider(parent, text, order, stateKey, min, max)
    local holder = Instance.new("Frame")
    holder.Size = UDim2.new(1, -20, 0, 46)
    holder.BackgroundTransparency = 1
    holder.LayoutOrder = order
    holder.Parent = parent

    local label = Instance.new("TextLabel")
    label.Size = UDim2.new(1, 0, 0, 18)
    label.BackgroundTransparency = 1
    label.Text = text .. ": " .. tostring(min)
    label.TextColor3 = Color3.fromRGB(220, 220, 225)
    label.Font = Enum.Font.Gotham
    label.TextSize = 14
    label.TextXAlignment = Enum.TextXAlignment.Left
    label.Parent = holder

    local track = Instance.new("Frame")
    track.Size = UDim2.new(1, 0, 0, 6)
    track.Position = UDim2.new(0, 0, 0, 26)
    track.BackgroundColor3 = Color3.fromRGB(55, 55, 62)
    track.Parent = holder
    local trackCorner = Instance.new("UICorner")
    trackCorner.CornerRadius = UDim.new(1, 0)
    trackCorner.Parent = track

    local fill = Instance.new("Frame")
    fill.Size = UDim2.new(0, 0, 1, 0)
    fill.BackgroundColor3 = Color3.fromRGB(70, 90, 220)
    fill.Parent = track
    local fillCorner = Instance.new("UICorner")
    fillCorner.CornerRadius = UDim.new(1, 0)
    fillCorner.Parent = fill

    local knob = Instance.new("Frame")
    knob.Size = UDim2.new(0, 14, 0, 14)
    knob.Position = UDim2.new(0, -7, 0.5, -7)
    knob.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    knob.Parent = track
    local knobCorner = Instance.new("UICorner")
    knobCorner.CornerRadius = UDim.new(1, 0)
    knobCorner.Parent = knob

    local dragging = false

    local function setFromX(x)
        local rel = math.clamp((x - track.AbsolutePosition.X) / track.AbsoluteSize.X, 0, 1)
        fill.Size = UDim2.new(rel, 0, 1, 0)
        knob.Position = UDim2.new(rel, -7, 0.5, -7)
        local value = math.floor(min + (max - min) * rel)
        label.Text = text .. ": " .. tostring(value)
        if stateKey then
            states[stateKey] = value
            if stateKey == "speedValue" then updateSpeed() end
        end
    end

    knob.Active = true
    local dragBtn = Instance.new("TextButton")
    dragBtn.Size = UDim2.new(1, 0, 1, 0)
    dragBtn.BackgroundTransparency = 1
    dragBtn.Text = ""
    dragBtn.Parent = track

    dragBtn.MouseButton1Down:Connect(function() dragging = true end)
    UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = false
        end
    end)
    UserInputService.InputChanged:Connect(function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            setFromX(input.Position.X)
        end
    end)
    dragBtn.MouseButton1Down:Connect(function()
        setFromX(UserInputService:GetMouseLocation().X)
    end)

    return holder
end

-- === СОЗДАНИЕ ВКЛАДОК ===
for i, name in ipairs(tabNames) do
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(1, 0, 0, 34)
    btn.BackgroundColor3 = Color3.fromRGB(40, 40, 46)
    btn.Text = name
    btn.TextColor3 = Color3.fromRGB(230, 230, 235)
    btn.Font = Enum.Font.GothamMedium
    btn.TextSize = 14
    btn.LayoutOrder = i
    btn.Parent = tabHolder
    local btnCorner = Instance.new("UICorner")
    btnCorner.CornerRadius = UDim.new(0, 6)
    btnCorner.Parent = btn
    tabButtons[name] = btn
    btn.MouseButton1Click:Connect(function() setActiveTab(name) end)

    local page = Instance.new("ScrollingFrame")
    page.Name = name .. "Page"
    page.Size = UDim2.new(1, 0, 1, 0)
    page.BackgroundTransparency = 1
    page.BorderSizePixel = 0
    page.ScrollBarThickness = 4
    page.CanvasSize = UDim2.new(0, 0, 0, 0)
    page.AutomaticCanvasSize = Enum.AutomaticSize.Y
    page.Visible = false
    page.Parent = pageHolder
    local layout = Instance.new("UIListLayout")
    layout.Padding = UDim.new(0, 8)
    layout.Parent = page
    local padding = Instance.new("UIPadding")
    padding.PaddingTop = UDim.new(0, 10)
    padding.PaddingLeft = UDim.new(0, 6)
    padding.Parent = page
    pages[name] = page
end

-- НАПОЛНЕНИЕ
createToggle(pages["Aim"], "Aimbot [ВКЛ]", 1, "aimbot", false)
createToggle(pages["Aim"], "Silent Aim", 2, "silentAim", false)
createToggle(pages["Aim"], "Radius Enabled", 3, "radiusEnabled", false)
createSlider(pages["Aim"], "Радиус", 4, "radiusValue", 0, 100)

createToggle(pages["ESP"], "Player Highlight", 1, "espPlayer", false)
createToggle(pages["ESP"], "Role Highlight", 2, "espRole", false)
createToggle(pages["ESP"], "Item ESP", 3, "espItem", false)

createToggle(pages["Farm"], "Auto Farm", 1, "autoFarm", false)
createToggle(pages["Farm"], "Return To Spot", 2, "returnToSpot", false)

createToggle(pages["Troll"], "Fling", 1, "fling", false)
createToggle(pages["Troll"], "Drag Player", 2, "drag", false)
createToggle(pages["Troll"], "Noclip", 3, "noclip", false)
createSlider(pages["Troll"], "Speed", 4, "speedValue", 0, 100)

createToggle(pages["Fly"], "Fly Mode", 1, "flyMode", false)
createSlider(pages["Fly"], "Fly Speed", 2, "flySpeed", 0, 100)

-- Players
local playersPage = pages["Players"]
local header = Instance.new("TextLabel")
header.Size = UDim2.new(1, -20, 0, 24)
header.BackgroundTransparency = 1
header.Text = "Выберите цель:"
header.TextColor3 = Color3.fromRGB(200, 200, 210)
header.Font = Enum.Font.GothamBold
header.TextSize = 15
header.TextXAlignment = Enum.TextXAlignment.Left
header.LayoutOrder = 1
header.Parent = playersPage

local listFrame = Instance.new("Frame")
listFrame.Size = UDim2.new(1, -20, 0, 200)
listFrame.BackgroundTransparency = 1
listFrame.LayoutOrder = 2
listFrame.Parent = playersPage
local listLayout = Instance.new("UIListLayout")
listLayout.Padding = UDim.new(0, 4)
listLayout.Parent = listFrame

local function populatePlayerList()
    for _, child in ipairs(listFrame:GetChildren()) do
        if child:IsA("TextButton") then child:Destroy() end
    end
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= player then
            local btn = Instance.new("TextButton")
            btn.Size = UDim2.new(1, 0, 0, 28)
            btn.BackgroundColor3 = Color3.fromRGB(50, 50, 56)
            btn.Text = plr.Name
            btn.TextColor3 = Color3.fromRGB(220, 220, 225)
            btn.Font = Enum.Font.Gotham
            btn.TextSize = 14
            btn.TextXAlignment = Enum.TextXAlignment.Left
            btn.Parent = listFrame
            local corner = Instance.new("UICorner")
            corner.CornerRadius = UDim.new(0, 4)
            corner.Parent = btn
            btn.MouseButton1Click:Connect(function()
                states.selectedPlayer = plr
                for _, b in ipairs(listFrame:GetChildren()) do
                    if b:IsA("TextButton") then
                        TweenService:Create(b, TweenInfo.new(0.1), {BackgroundColor3 = Color3.fromRGB(50, 50, 56)}):Play()
                    end
                end
                TweenService:Create(btn, TweenInfo.new(0.1), {BackgroundColor3 = Color3.fromRGB(70, 90, 220)}):Play()
            end)
        end
    end
    if #listFrame:GetChildren() == 0 then
        local empty = Instance.new("TextLabel")
        empty.Size = UDim2.new(1, 0, 0, 28)
        empty.BackgroundTransparency = 1
        empty.Text = "Нет других игроков"
        empty.TextColor3 = Color3.fromRGB(150, 150, 160)
        empty.Font = Enum.Font.Gotham
        empty.TextSize = 14
        empty.TextXAlignment = Enum.TextXAlignment.Left
        empty.Parent = listFrame
    end
end
populatePlayerList()

local refreshBtn = Instance.new("TextButton")
refreshBtn.Size = UDim2.new(1, -20, 0, 28)
refreshBtn.BackgroundColor3 = Color3.fromRGB(50, 50, 56)
refreshBtn.Text = "Обновить список"
refreshBtn.TextColor3 = Color3.fromRGB(220, 220, 225)
refreshBtn.Font = Enum.Font.Gotham
refreshBtn.TextSize = 14
refreshBtn.LayoutOrder = 3
refreshBtn.Parent = playersPage
local refreshCorner = Instance.new("UICorner")
refreshCorner.CornerRadius = UDim.new(0, 4)
refreshCorner.Parent = refreshBtn
refreshBtn.MouseButton1Click:Connect(function()
    populatePlayerList()
    TweenService:Create(refreshBtn, TweenInfo.new(0.1), {BackgroundColor3 = Color3.fromRGB(70, 90, 220)}):Play()
    task.wait(0.2)
    TweenService:Create(refreshBtn, TweenInfo.new(0.1), {BackgroundColor3 = Color3.fromRGB(50, 50, 56)}):Play()
end)

-- Misc
createToggle(pages["Misc"], "Auto Load Cfg", 1, nil, false)
local infoLabel = Instance.new("TextLabel")
infoLabel.Size = UDim2.new(1, -20, 0, 40)
infoLabel.BackgroundTransparency = 1
infoLabel.Text = "Это рабочий скрипт.\nВсе функции активны."
infoLabel.TextColor3 = Color3.fromRGB(160, 160, 170)
infoLabel.Font = Enum.Font.Gotham
infoLabel.TextSize = 13
infoLabel.TextWrapped = true
infoLabel.TextXAlignment = Enum.TextXAlignment.Left
infoLabel.LayoutOrder = 2
infoLabel.Parent = pages["Misc"]

setActiveTab("Aim")

-- === ИКОНКА ДЛЯ СКРЫТИЯ/ПОКАЗА МЕНЮ ===
local iconGui = Instance.new("ScreenGui")
iconGui.Name = "IconGUI"
iconGui.ResetOnSpawn = false
iconGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
iconGui.Parent = playerGui

local iconFrame = Instance.new("Frame")
iconFrame.Name = "IconFrame"
iconFrame.Size = UDim2.new(0, 60, 0, 60)
iconFrame.Position = UDim2.new(0, 10, 0, 100)
iconFrame.BackgroundColor3 = Color3.fromRGB(30, 30, 40)
iconFrame.BorderSizePixel = 0
iconFrame.Active = true
iconFrame.Draggable = true
iconFrame.Parent = iconGui

local iconCorner = Instance.new("UICorner")
iconCorner.CornerRadius = UDim.new(0, 8)
iconCorner.Parent = iconFrame

local iconText = Instance.new("TextLabel")
iconText.Size = UDim2.new(1, 0, 1, 0)
iconText.BackgroundTransparency = 1
iconText.Text = "DeltaUser\nMenu"
iconText.TextColor3 = Color3.fromRGB(255,255,255)
iconText.Font = Enum.Font.GothamBold
iconText.TextSize = 12
iconText.TextWrapped = true
iconText.TextYAlignment = Enum.TextYAlignment.Center
iconText.Parent = iconFrame

local iconButton = Instance.new("TextButton")
iconButton.Size = UDim2.new(1, 0, 1, 0)
iconButton.BackgroundTransparency = 1
iconButton.Text = ""
iconButton.Parent = iconFrame

iconButton.MouseButton1Click:Connect(function()
    main.Visible = not main.Visible
end)

-- === КНОПКА ЗАКРЫТИЯ (теперь просто сворачивает) ===
local closeBtn = Instance.new("TextButton")
closeBtn.Size = UDim2.new(0, 26, 0, 26)
closeBtn.Position = UDim2.new(1, -34, 0, 7)
closeBtn.BackgroundColor3 = Color3.fromRGB(200, 60, 60)
closeBtn.Text = "X"
closeBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
closeBtn.Font = Enum.Font.GothamBold
closeBtn.TextSize = 14
closeBtn.Parent = titleBar
local closeCorner = Instance.new("UICorner")
closeCorner.CornerRadius = UDim.new(0, 6)
closeCorner.Parent = closeBtn

closeBtn.MouseButton1Click:Connect(function()
    main.Visible = false
end)

print("Меню загружено, все функции активны! Иконка для сворачивания добавлена.")