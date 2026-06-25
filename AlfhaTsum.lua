-- Tsum Beta ESP v5 - Вешалки через ClothingConfig
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local RS = game:GetService("ReplicatedStorage")

local ESPEnabled = false
local SelectedRarity = "All"
local ESPObjects = {}

local RarityColors = {
    All       = Color3.fromRGB(255, 255, 255),
    Common    = Color3.fromRGB(180, 180, 180),
    Rare      = Color3.fromRGB(80, 140, 255),
    Epic      = Color3.fromRGB(180, 50, 255),
    Legendary = Color3.fromRGB(255, 190, 0),
}

-- Читаем ClothingConfig
local ClothingDB = {}
pcall(function()
    local cfg = RS:FindFirstChild("ClothingConfig")
    if cfg then
        local data = require(cfg)
        if type(data) == "table" then
            ClothingDB = data
        end
    end
end)
-- Пробуем TokyoClothingConfig тоже
pcall(function()
    local cfg = RS:FindFirstChild("TokyoClothingConfig")
    if cfg then
        local data = require(cfg)
        if type(data) == "table" then
            for k, v in pairs(data) do
                ClothingDB[k] = v
            end
        end
    end
end)

-- Получить редкость из конфига по имени
local function getRarityFromDB(name)
    -- Прямое совпадение
    if ClothingDB[name] then
        local entry = ClothingDB[name]
        if type(entry) == "table" then
            return tostring(entry.Rarity or entry.rarity or entry.Type or "Common")
        end
    end
    -- Поиск без учёта регистра
    local nl = name:lower()
    for k, v in pairs(ClothingDB) do
        if tostring(k):lower() == nl then
            if type(v) == "table" then
                return tostring(v.Rarity or v.rarity or v.Type or "Common")
            end
        end
    end
    -- По ключевым словам в имени
    if nl:find("legendary") then return "Legendary"
    elseif nl:find("epic") then return "Epic"
    elseif nl:find("rare") then return "Rare"
    end
    return "Common"
end

-- Проверить объект на вешалку
-- Вешалка = Model с BillboardGui внутри или Model с BarigaItemTemplate
local function getHangerInfo(obj)
    if not (obj:IsA("Model") or obj:IsA("BasePart")) then return nil end

    -- Ищем BillboardGui с текстом внутри
    for _, child in ipairs(obj:GetDescendants()) do
        if child:IsA("BillboardGui") then
            for _, tc in ipairs(child:GetDescendants()) do
                if tc:IsA("TextLabel") and tc.Text ~= "" and tc.Text ~= "nil" then
                    local txt = tc.Text
                    -- Пропускаем если это просто цена или число
                    if not tonumber(txt) and #txt > 1 then
                        return txt
                    end
                end
            end
        end
    end

    -- Ищем StringValue с именем предмета
    for _, child in ipairs(obj:GetChildren()) do
        if child:IsA("StringValue") then
            if child.Name:lower():find("item") or
               child.Name:lower():find("cloth") or
               child.Name:lower():find("name") or
               child.Name:lower():find("product") then
                if child.Value ~= "" then
                    return child.Value
                end
            end
        end
    end

    -- Атрибуты
    local attrs = obj:GetAttributes()
    for k, v in pairs(attrs) do
        local kl = k:lower()
        if kl:find("item") or kl:find("cloth") or kl:find("name") or kl:find("product") then
            return tostring(v)
        end
    end

    return nil
end

-- Получить BasePart из объекта
local function getPart(obj)
    if obj:IsA("BasePart") then return obj end
    if obj:IsA("Model") then
        return obj.PrimaryPart or obj:FindFirstChildWhichIsA("BasePart")
    end
    return nil
end

-- Игрок ли это
local playerChars = {}
Players.PlayerAdded:Connect(function(p)
    p.CharacterAdded:Connect(function(c) playerChars[c] = true end)
    if p.Character then playerChars[p.Character] = true end
end)
for _, p in ipairs(Players:GetPlayers()) do
    if p.Character then playerChars[p.Character] = true end
end
local function isPlayerPart(obj)
    local c = obj.Parent
    while c do
        if playerChars[c] then return true end
        c = c.Parent
    end
    return false
end

-- ========================
-- GUI
-- ========================
local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "TsumESP_v5"
ScreenGui.ResetOnSpawn = false
ScreenGui.IgnoreGuiInset = true
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
ScreenGui.Parent = game:GetService("CoreGui")

local OpenBtn = Instance.new("TextButton")
OpenBtn.Size = UDim2.new(0, 110, 0, 34)
OpenBtn.Position = UDim2.new(0, 12, 0.5, -17)
OpenBtn.BackgroundColor3 = Color3.fromRGB(22, 22, 38)
OpenBtn.TextColor3 = Color3.fromRGB(200, 200, 255)
OpenBtn.Font = Enum.Font.GothamBold
OpenBtn.TextSize = 13
OpenBtn.Text = "☰ ESP Menu"
OpenBtn.AutoButtonColor = false
OpenBtn.ZIndex = 10
OpenBtn.Parent = ScreenGui
Instance.new("UICorner", OpenBtn).CornerRadius = UDim.new(0, 8)
Instance.new("UIStroke", OpenBtn).Color = Color3.fromRGB(90, 90, 160)

local Frame = Instance.new("Frame")
Frame.Size = UDim2.new(0, 250, 0, 370)
Frame.Position = UDim2.new(0, 140, 0.5, -185)
Frame.BackgroundColor3 = Color3.fromRGB(14, 14, 24)
Frame.BackgroundTransparency = 0.08
Frame.BorderSizePixel = 0
Frame.Visible = false
Frame.ZIndex = 5
Frame.Parent = ScreenGui
Instance.new("UICorner", Frame).CornerRadius = UDim.new(0, 14)
local FStroke = Instance.new("UIStroke", Frame)
FStroke.Color = Color3.fromRGB(80, 80, 150)
FStroke.Thickness = 1.8

local TitleBar = Instance.new("Frame")
TitleBar.Size = UDim2.new(1, 0, 0, 42)
TitleBar.BackgroundColor3 = Color3.fromRGB(26, 26, 46)
TitleBar.BorderSizePixel = 0
TitleBar.ZIndex = 6
TitleBar.Parent = Frame
Instance.new("UICorner", TitleBar).CornerRadius = UDim.new(0, 14)
-- Фикс нижних углов
local Fix = Instance.new("Frame")
Fix.Size = UDim2.new(1, 0, 0.5, 0)
Fix.Position = UDim2.new(0, 0, 0.5, 0)
Fix.BackgroundColor3 = Color3.fromRGB(26, 26, 46)
Fix.BorderSizePixel = 0
Fix.ZIndex = 6
Fix.Parent = TitleBar

local TitleLbl = Instance.new("TextLabel")
TitleLbl.Size = UDim2.new(1, -44, 1, 0)
TitleLbl.Position = UDim2.new(0, 12, 0, 0)
TitleLbl.BackgroundTransparency = 1
TitleLbl.Text = "✦ Tsum Beta ESP"
TitleLbl.TextColor3 = Color3.fromRGB(200, 200, 255)
TitleLbl.Font = Enum.Font.GothamBold
TitleLbl.TextSize = 15
TitleLbl.TextXAlignment = Enum.TextXAlignment.Left
TitleLbl.ZIndex = 7
TitleLbl.Parent = TitleBar

local CloseBtn = Instance.new("TextButton")
CloseBtn.Size = UDim2.new(0, 26, 0, 26)
CloseBtn.Position = UDim2.new(1, -34, 0.5, -13)
CloseBtn.BackgroundColor3 = Color3.fromRGB(190, 50, 50)
CloseBtn.Text = "✕"
CloseBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
CloseBtn.Font = Enum.Font.GothamBold
CloseBtn.TextSize = 12
CloseBtn.AutoButtonColor = false
CloseBtn.ZIndex = 8
CloseBtn.Parent = TitleBar
Instance.new("UICorner", CloseBtn).CornerRadius = UDim.new(1, 0)

local Div = Instance.new("Frame")
Div.Size = UDim2.new(1, -24, 0, 1)
Div.Position = UDim2.new(0, 12, 0, 50)
Div.BackgroundColor3 = Color3.fromRGB(70, 70, 120)
Div.BorderSizePixel = 0
Div.ZIndex = 6
Div.Parent = Frame

local function makeRow(parent, y, text)
    local Row = Instance.new("TextButton")
    Row.Size = UDim2.new(1, -24, 0, 40)
    Row.Position = UDim2.new(0, 12, 0, y)
    Row.BackgroundColor3 = Color3.fromRGB(24, 24, 40)
    Row.BackgroundTransparency = 0.2
    Row.Text = ""
    Row.AutoButtonColor = false
    Row.ZIndex = 6
    Row.Parent = parent
    Instance.new("UICorner", Row).CornerRadius = UDim.new(0, 10)

    local Lbl = Instance.new("TextLabel")
    Lbl.Size = UDim2.new(1, -50, 1, 0)
    Lbl.Position = UDim2.new(0, 12, 0, 0)
    Lbl.BackgroundTransparency = 1
    Lbl.Text = text
    Lbl.TextColor3 = Color3.fromRGB(210, 210, 255)
    Lbl.Font = Enum.Font.GothamSemibold
    Lbl.TextSize = 13
    Lbl.TextXAlignment = Enum.TextXAlignment.Left
    Lbl.ZIndex = 7
    Lbl.Parent = Row

    local Dot = Instance.new("Frame")
    Dot.Size = UDim2.new(0, 14, 0, 14)
    Dot.Position = UDim2.new(1, -26, 0.5, -7)
    Dot.BackgroundColor3 = Color3.fromRGB(200, 50, 50)
    Dot.BorderSizePixel = 0
    Dot.ZIndex = 7
    Dot.Parent = Row
    Instance.new("UICorner", Dot).CornerRadius = UDim.new(1, 0)

    local DotGlow = Instance.new("UIStroke", Dot)
    DotGlow.Color = Color3.fromRGB(200, 50, 50)
    DotGlow.Thickness = 2
    return Row, Dot, DotGlow
end

local ESPRow, ESPDot, ESPDotGlow = makeRow(Frame, 60, "🔍 ESP Toggle")

local RLbl = Instance.new("TextLabel")
RLbl.Size = UDim2.new(1, -24, 0, 22)
RLbl.Position = UDim2.new(0, 12, 0, 112)
RLbl.BackgroundTransparency = 1
RLbl.Text = "RARITY FILTER"
RLbl.TextColor3 = Color3.fromRGB(110, 110, 170)
RLbl.Font = Enum.Font.GothamBold
RLbl.TextSize = 10
RLbl.TextXAlignment = Enum.TextXAlignment.Left
RLbl.ZIndex = 6
RLbl.Parent = Frame

local rarities = {"All","Common","Rare","Epic","Legendary"}
local rarityData = {}
local icons = {All="⬡",Common="◈",Rare="◈",Epic="◈",Legendary="★"}

for i, r in ipairs(rarities) do
    local col = RarityColors[r]
    local Btn = Instance.new("TextButton")
    Btn.Size = UDim2.new(1,-24,0,36)
    Btn.Position = UDim2.new(0,12,0, 136+(i-1)*44)
    Btn.BackgroundColor3 = Color3.fromRGB(20,20,36)
    Btn.BackgroundTransparency = r=="All" and 0.1 or 0.5
    Btn.Text = ""
    Btn.AutoButtonColor = false
    Btn.ZIndex = 6
    Btn.Parent = Frame
    Instance.new("UICorner",Btn).CornerRadius = UDim.new(0,9)
    local BStroke = Instance.new("UIStroke",Btn)
    BStroke.Color = col
    BStroke.Thickness = r=="All" and 2 or 1
    local BLbl = Instance.new("TextLabel")
    BLbl.Size = UDim2.new(1,-36,1,0)
    BLbl.Position = UDim2.new(0,10,0,0)
    BLbl.BackgroundTransparency = 1
    BLbl.Text = icons[r].."  "..r
    BLbl.TextColor3 = col
    BLbl.Font = Enum.Font.GothamSemibold
    BLbl.TextSize = 13
    BLbl.TextXAlignment = Enum.TextXAlignment.Left
    BLbl.ZIndex = 7
    BLbl.Parent = Btn
    local BDot = Instance.new("Frame")
    BDot.Size = UDim2.new(0,10,0,10)
    BDot.Position = UDim2.new(1,-20,0.5,-5)
    BDot.BackgroundColor3 = r=="All" and Color3.fromRGB(50,220,90) or Color3.fromRGB(50,50,70)
    BDot.BorderSizePixel = 0
    BDot.ZIndex = 7
    BDot.Parent = Btn
    Instance.new("UICorner",BDot).CornerRadius = UDim.new(1,0)
    rarityData[r] = {btn=Btn, stroke=BStroke, dot=BDot}
end

-- ========================
-- ESP ЛОГИКА
-- ========================
local function clearESP()
    for _, v in ipairs(ESPObjects) do
        pcall(function() v:Destroy() end)
    end
    ESPObjects = {}
end

local function buildESP()
    clearESP()
    if not ESPEnabled then return end

    local processed = {}

    for _, obj in ipairs(workspace:GetDescendants()) do
        if processed[obj] then continue end
        if isPlayerPart(obj) then continue end

        -- Способ 1: BillboardGui уже есть — читаем текст из него
        if obj:IsA("BillboardGui") and not isPlayerPart(obj) then
            local itemName = nil
            local price = nil
            for _, tc in ipairs(obj:GetDescendants()) do
                if tc:IsA("TextLabel") and tc.Text ~= "" and tc.Text ~= "nil" then
                    local txt = tc.Text
                    if tonumber(txt) then
                        price = txt
                    elseif #txt > 1 then
                        itemName = txt
                    end
                end
            end

            if itemName then
                processed[obj] = true
                local rarity = getRarityFromDB(itemName)
                if SelectedRarity == "All" or rarity == SelectedRarity then
                    local adornee = obj.Adornee
                    if not adornee and obj.Parent and obj.Parent:IsA("BasePart") then
                        adornee = obj.Parent
                    end
                    if adornee then
                        local color = RarityColors[rarity] or RarityColors.Common
                        local displayText = itemName .. "\n[" .. rarity .. "]"
                        if price then displayText = displayText .. "\n💰" .. price end

                        local BB = Instance.new("BillboardGui")
                        BB.Adornee = adornee
                        BB.Size = UDim2.new(0, 150, 0, 52)
                        BB.StudsOffset = Vector3.new(0, 4, 0)
                        BB.AlwaysOnTop = true
                        BB.MaxDistance = 9999
                        BB.Parent = adornee

                        local BG = Instance.new("Frame")
                        BG.Size = UDim2.new(1,0,1,0)
                        BG.BackgroundColor3 = Color3.fromRGB(8,8,18)
                        BG.BackgroundTransparency = 0.2
                        BG.BorderSizePixel = 0
                        BG.Parent = BB
                        Instance.new("UICorner",BG).CornerRadius = UDim.new(0,7)
                        local BGS = Instance.new("UIStroke",BG)
                        BGS.Color = color
                        BGS.Thickness = 1.5

                        local TL = Instance.new("TextLabel")
                        TL.Size = UDim2.new(1,-8,1,0)
                        TL.Position = UDim2.new(0,4,0,0)
                        TL.BackgroundTransparency = 1
                        TL.Text = displayText
                        TL.TextColor3 = color
                        TL.Font = Enum.Font.GothamBold
                        TL.TextSize = 11
                        TL.TextStrokeTransparency = 0.3
                        TL.TextXAlignment = Enum.TextXAlignment.Left
                        TL.Parent = BG

                        table.insert(ESPObjects, BB)
                    end
                end
            end
        end

        -- Способ 2: Model/BasePart с StringValue или атрибутом
        if (obj:IsA("Model") or obj:IsA("BasePart")) and not processed[obj] then
            local itemName = getHangerInfo(obj)
            if itemName then
                processed[obj] = true
                local rarity = getRarityFromDB(itemName)
                if SelectedRarity == "All" or rarity == SelectedRarity then
                    local part = getPart(obj)
                    if part then
                        local color = RarityColors[rarity] or RarityColors.Common

                        local BB = Instance.new("BillboardGui")
                        BB.Adornee = part
                        BB.Size = UDim2.new(0, 150, 0, 44)
                        BB.StudsOffset = Vector3.new(0, 3.5, 0)
                        BB.AlwaysOnTop = true
                        BB.MaxDistance = 9999
                        BB.Parent = part

                        local BG = Instance.new("Frame")
                        BG.Size = UDim2.new(1,0,1,0)
                        BG.BackgroundColor3 = Color3.fromRGB(8,8,18)
                        BG.BackgroundTransparency = 0.2
                        BG.BorderSizePixel = 0
                        BG.Parent = BB
                        Instance.new("UICorner",BG).CornerRadius = UDim.new(0,7)
                        local BGS = Instance.new("UIStroke",BG)
                        BGS.Color = color
                        BGS.Thickness = 1.5

                        local TL = Instance.new("TextLabel")
                        TL.Size = UDim2.new(1,-8,1,0)
                        TL.Position = UDim2.new(0,4,0,0)
                        TL.BackgroundTransparency = 1
                        TL.Text = itemName.."\n["..rarity.."]"
                        TL.TextColor3 = color
                        TL.Font = Enum.Font.GothamBold
                        TL.TextSize = 11
                        TL.TextStrokeTransparency = 0.3
                        TL.TextXAlignment = Enum.TextXAlignment.Left
                        TL.Parent = BG

                        local HL = Instance.new("SelectionBox")
                        HL.Adornee = part
                        HL.Color3 = color
                        HL.LineThickness = 0.04
                        HL.SurfaceTransparency = 0.9
                        HL.SurfaceColor3 = color
                        HL.Parent = workspace

                        table.insert(ESPObjects, BB)
                        table.insert(ESPObjects, HL)
                    end
                end
            end
        end
    end
end

-- ========================
-- ПЕРЕТАСКИВАНИЕ
-- ========================
local dragging, dragStart, frameStart = false, nil, nil
TitleBar.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1
    or input.UserInputType == Enum.UserInputType.Touch then
        dragging = true
        dragStart = input.Position
        frameStart = Frame.Position
    end
end)
TitleBar.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1
    or input.UserInputType == Enum.UserInputType.Touch then
        dragging = false
    end
end)
UserInputService.InputChanged:Connect(function(input)
    if dragging and (
        input.UserInputType == Enum.UserInputType.MouseMovement or
        input.UserInputType == Enum.UserInputType.Touch
    ) then
        local delta = input.Position - dragStart
        Frame.Position = UDim2.new(
            frameStart.X.Scale, frameStart.X.Offset + delta.X,
            frameStart.Y.Scale, frameStart.Y.Offset + delta.Y
        )
    end
end)

-- ========================
-- КНОПКИ
-- ========================
ESPRow.MouseButton1Click:Connect(function()
    ESPEnabled = not ESPEnabled
    local c = ESPEnabled and Color3.fromRGB(50,220,90) or Color3.fromRGB(200,50,50)
    ESPDot.BackgroundColor3 = c
    ESPDotGlow.Color = c
    buildESP()
end)

local function selectRarity(r)
    SelectedRarity = r
    for name, data in pairs(rarityData) do
        local active = (name == r)
        data.btn.BackgroundTransparency = active and 0.1 or 0.5
        data.stroke.Thickness = active and 2 or 1
        data.dot.BackgroundColor3 = active and Color3.fromRGB(50,220,90) or Color3.fromRGB(50,50,70)
    end
    if ESPEnabled then buildESP() end
end
for r, data in pairs(rarityData) do
    data.btn.MouseButton1Click:Connect(function() selectRarity(r) end)
end

OpenBtn.MouseButton1Click:Connect(function()
    Frame.Visible = not Frame.Visible
end)
CloseBtn.MouseButton1Click:Connect(function()
    Frame.Visible = false
end)

-- Обновление каждые 3 секунды
local ticker = 0
RunService.Heartbeat:Connect(function(dt)
    ticker += dt
    if ticker >= 3 then
        ticker = 0
        if ESPEnabled then buildESP() end
    end
end)

print("[TsumESP v5] Загружено! Товаров в конфиге: " .. (function()
    local c = 0
    for _ in pairs(ClothingDB) do c = c + 1 end
    return c
end)())
