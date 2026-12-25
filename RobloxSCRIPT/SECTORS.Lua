-- SECTORS.Lua (VNMA) — v4: плавный полёт (20 studs/s) + фарм сундуков + фильтр редкости
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local CollectionService = game:GetService("CollectionService")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

-- ==================== КОНФИГ ====================
local CONFIG = {
    Title = "SEKTORA",
    Subtitle = "CHEST FARM v4 · FLY SPEED 20",
    Accent = Color3.fromRGB(71, 151, 255),
    Background = Color3.fromRGB(13, 17, 25),
    Panel = Color3.fromRGB(22, 28, 39),
    Panel2 = Color3.fromRGB(29, 37, 51),
    Text = Color3.fromRGB(238, 243, 250),
    Muted = Color3.fromRGB(139, 151, 170),
    Good = Color3.fromRGB(77, 201, 139),
    Warning = Color3.fromRGB(255, 190, 80),
    Bad = Color3.fromRGB(232, 92, 92),
    FlySpeed = 20,          -- studs per second
    Sectors = {"N", "S", "E", "W"},
}

-- ==================== РЕДКОСТЬ ЛУТА ====================
local RARITY_CONFIG = {
    { level = 0, label = "Ур. 0 — Обычный",     keywords = {"common", "обычн", "normal", "wood", "дерев"} },
    { level = 1, label = "Ур. 1 — Необычный",   keywords = {"uncommon", "необычн", "stone", "камен"} },
    { level = 2, label = "Ур. 2 — Редкий",      keywords = {"rare", "редк", "copper", "медь", "iron", "желез"} },
    { level = 3, label = "Ур. 3 — Эпический",   keywords = {"epic", "эпич", "gold", "золот", "sulfur", "сер"} },
    { level = 4, label = "Ур. 4 — Легендарный", keywords = {"legendary", "легенд", "diamond", "алмаз"} },
    { level = 5, label = "Ур. 5 — Мифический",  keywords = {"mythic", "мифич", "myth"} },
}

-- ==================== СОСТОЯНИЕ ====================
local state = {
    toggles = { chests = false },
    rarityEnabled = {},
    selectedSector = 1,
    currentTab = "Обзор",
    minimized = false,
    chestFarmActive = false,
    recentChests = {},
    stats = { chests = 0, loot = 0 },
}

for _, r in ipairs(RARITY_CONFIG) do
    state.rarityEnabled[r.level] = (r.level >= 2) -- по умолчанию 2,3,4,5
end

-- ==================== УДАЛЕНИЕ СТАРОГО GUI ====================
local old = playerGui:FindFirstChild("SektoraRedesigned")
if old then old:Destroy() end

-- ==================== СОЗДАНИЕ GUI ====================
local gui = Instance.new("ScreenGui")
gui.Name = "SektoraRedesigned"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = playerGui

-- ==================== ХЕЛПЕРЫ ====================
local function corner(object, radius)
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, radius or 10)
    c.Parent = object
    return c
end

local function stroke(object, color, transparency)
    local s = Instance.new("UIStroke")
    s.Color = color or Color3.fromRGB(54, 68, 89)
    s.Transparency = transparency or 0
    s.Thickness = 1
    s.Parent = object
    return s
end

local function label(parent, text, size, color, font)
    local item = Instance.new("TextLabel")
    item.BackgroundTransparency = 1
    item.Text = text
    item.TextColor3 = color or CONFIG.Text
    item.TextSize = size or 14
    item.Font = font or Enum.Font.Gotham
    item.TextXAlignment = Enum.TextXAlignment.Left
    item.TextYAlignment = Enum.TextYAlignment.Center
    item.Parent = parent
    return item
end

-- ==================== ОСНОВНОЙ ФРЕЙМ ====================
local main = Instance.new("Frame")
main.Name = "Main"
main.AnchorPoint = Vector2.new(0.5, 0.5)
main.Position = UDim2.fromScale(0.5, 0.5)
main.Size = UDim2.fromOffset(360, 500)
main.BackgroundColor3 = CONFIG.Background
main.BorderSizePixel = 0
main.Parent = gui
corner(main, 16)
stroke(main, Color3.fromRGB(56, 83, 119), 0.15)

local sizeConstraint = Instance.new("UISizeConstraint")
sizeConstraint.MinSize = Vector2.new(290, 330)
sizeConstraint.MaxSize = Vector2.new(440, 620)
sizeConstraint.Parent = main

local scale = Instance.new("UIScale")
scale.Scale = 1
scale.Parent = main

local function updateScale()
    local camera = workspace.CurrentCamera
    if not camera then return end
    local viewport = camera.ViewportSize
    local factor = math.min(viewport.X / 420, viewport.Y / 560, 1)
    scale.Scale = math.max(0.72, factor)
end
updateScale()
if workspace.CurrentCamera then
    workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(updateScale)
end

-- ==================== ЗАГОЛОВОК ====================
local header = Instance.new("Frame")
header.Name = "Header"
header.Size = UDim2.new(1, 0, 0, 68)
header.BackgroundColor3 = CONFIG.Panel
header.BorderSizePixel = 0
header.Parent = main
corner(header, 16)

local accent = Instance.new("Frame")
accent.Size = UDim2.new(1, 0, 0, 3)
accent.BackgroundColor3 = CONFIG.Accent
accent.BorderSizePixel = 0
accent.Parent = header

local brand = label(header, CONFIG.Title, 19, CONFIG.Text, Enum.Font.GothamBold)
brand.Position = UDim2.fromOffset(16, 10)
brand.Size = UDim2.new(1, -90, 0, 25)

local subtitle = label(header, CONFIG.Subtitle, 9, CONFIG.Muted, Enum.Font.GothamMedium)
subtitle.Position = UDim2.fromOffset(17, 37)
subtitle.Size = UDim2.new(1, -90, 0, 16)

local minimize = Instance.new("TextButton")
minimize.Size = UDim2.fromOffset(34, 30)
minimize.Position = UDim2.new(1, -46, 0, 18)
minimize.BackgroundColor3 = CONFIG.Panel2
minimize.Text = "—"
minimize.TextColor3 = CONFIG.Text
minimize.TextSize = 17
minimize.Font = Enum.Font.GothamBold
minimize.Parent = header
corner(minimize, 8)

-- ==================== НАВИГАЦИЯ ====================
local nav = Instance.new("ScrollingFrame")
nav.Name = "Navigation"
nav.Position = UDim2.fromOffset(10, 78)
nav.Size = UDim2.new(1, -20, 0, 38)
nav.BackgroundTransparency = 1
nav.BorderSizePixel = 0
nav.ScrollBarThickness = 2
nav.ScrollingDirection = Enum.ScrollingDirection.X
nav.CanvasSize = UDim2.new(0, 0, 0, 0)
nav.Parent = main

local navLayout = Instance.new("UIListLayout")
navLayout.FillDirection = Enum.FillDirection.Horizontal
navLayout.Padding = UDim.new(0, 6)
navLayout.SortOrder = Enum.SortOrder.LayoutOrder
navLayout.Parent = nav
navLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
    nav.CanvasSize = UDim2.fromOffset(navLayout.AbsoluteContentSize.X + 4, 0)
end)

-- ==================== ТЕЛО ====================
local body = Instance.new("ScrollingFrame")
body.Name = "Page"
body.Position = UDim2.fromOffset(12, 125)
body.Size = UDim2.new(1, -24, 1, -137)
body.BackgroundTransparency = 1
body.BorderSizePixel = 0
body.ScrollBarThickness = 3
body.ScrollBarImageColor3 = CONFIG.Accent
body.CanvasSize = UDim2.new(0, 0, 0, 0)
body.Parent = main

local bodyLayout = Instance.new("UIListLayout")
bodyLayout.Padding = UDim.new(0, 9)
bodyLayout.SortOrder = Enum.SortOrder.LayoutOrder
bodyLayout.Parent = body
bodyLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
    body.CanvasSize = UDim2.fromOffset(0, bodyLayout.AbsoluteContentSize.Y + 12)
end)

local function clearBody()
    for _, child in ipairs(body:GetChildren()) do
        if child ~= bodyLayout then
            child:Destroy()
        end
    end
end

-- ==================== КОМПОНЕНТЫ ====================
local function sectionTitle(text)
    local t = label(body, text, 12, CONFIG.Muted, Enum.Font.GothamBold)
    t.Size = UDim2.new(1, -4, 0, 22)
    return t
end

local function card(height)
    local f = Instance.new("Frame")
    f.Size = UDim2.new(1, -4, 0, height or 54)
    f.BackgroundColor3 = CONFIG.Panel
    f.BorderSizePixel = 0
    f.Parent = body
    corner(f, 11)
    return f
end

local function infoCard(titleText, detailText)
    local f = card(68)
    local t = label(f, titleText, 14, CONFIG.Text, Enum.Font.GothamSemibold)
    t.Position = UDim2.fromOffset(13, 8)
    t.Size = UDim2.new(1, -26, 0, 22)
    local d = label(f, detailText, 11, CONFIG.Muted)
    d.Position = UDim2.fromOffset(13, 32)
    d.Size = UDim2.new(1, -26, 0, 22)
    return f
end

local function toggleRow(titleText, detailText, key, callback)
    local f = card(62)
    local t = label(f, titleText, 13, CONFIG.Text, Enum.Font.GothamSemibold)
    t.Position = UDim2.fromOffset(12, 7)
    t.Size = UDim2.new(1, -82, 0, 22)
    local d = label(f, detailText or "", 10, CONFIG.Muted)
    d.Position = UDim2.fromOffset(12, 31)
    d.Size = UDim2.new(1, -82, 0, 18)
    local button = Instance.new("TextButton")
    button.Size = UDim2.fromOffset(48, 27)
    button.Position = UDim2.new(1, -60, 0.5, -13)
    button.BackgroundColor3 = state.toggles[key] and CONFIG.Good or CONFIG.Panel2
    button.Text = state.toggles[key] and "ВКЛ" or "ВЫКЛ"
    button.TextColor3 = CONFIG.Text
    button.TextSize = 9
    button.Font = Enum.Font.GothamBold
    button.Parent = f
    corner(button, 8)
    button.Activated:Connect(function()
        state.toggles[key] = not state.toggles[key]
        button.Text = state.toggles[key] and "ВКЛ" or "ВЫКЛ"
        button.BackgroundColor3 = state.toggles[key] and CONFIG.Good or CONFIG.Panel2
        if callback then callback(state.toggles[key]) end
    end)
end

local function actionButton(text, callback)
    local b = Instance.new("TextButton")
    b.Size = UDim2.new(1, -4, 0, 44)
    b.BackgroundColor3 = CONFIG.Panel2
    b.Text = text
    b.TextColor3 = CONFIG.Text
    b.TextSize = 13
    b.Font = Enum.Font.GothamSemibold
    b.Parent = body
    corner(b, 10)
    stroke(b, Color3.fromRGB(55, 71, 95), 0.35)
    b.Activated:Connect(callback)
    return b
end

local function rarityRow(cfg)
    local f = card(46)
    local t = label(f, cfg.label, 12, CONFIG.Text, Enum.Font.GothamMedium)
    t.Position = UDim2.fromOffset(12, 0)
    t.Size = UDim2.new(1, -74, 1, 0)
    local b = Instance.new("TextButton")
    b.Size = UDim2.fromOffset(48, 26)
    b.Position = UDim2.new(1, -60, 0.5, -13)
    b.BackgroundColor3 = state.rarityEnabled[cfg.level] and CONFIG.Good or CONFIG.Panel2
    b.Text = state.rarityEnabled[cfg.level] and "ВКЛ" or "ВЫКЛ"
    b.TextColor3 = CONFIG.Text
    b.TextSize = 9
    b.Font = Enum.Font.GothamBold
    b.Parent = f
    corner(b, 8)
    b.Activated:Connect(function()
        state.rarityEnabled[cfg.level] = not state.rarityEnabled[cfg.level]
        b.Text = state.rarityEnabled[cfg.level] and "ВКЛ" or "ВЫКЛ"
        b.BackgroundColor3 = state.rarityEnabled[cfg.level] and CONFIG.Good or CONFIG.Panel2
    end)
end

-- ==================== ОПРЕДЕЛЕНИЕ РЕДКОСТИ ====================
local function getRarity(obj)
    local attr = obj:GetAttribute("Rarity")
        or obj:GetAttribute("rarity")
        or obj:GetAttribute("Level")
        or obj:GetAttribute("level")
        or obj:GetAttribute("Tier")
        or obj:GetAttribute("tier")

    if attr ~= nil then
        if type(attr) == "number" then
            return attr
        end
        local s = tostring(attr):lower()
        for _, r in ipairs(RARITY_CONFIG) do
            for _, kw in ipairs(r.keywords) do
                if s:find(kw) then
                    return r.level
                end
            end
        end
    end

    local name = obj.Name:lower()
    for _, r in ipairs(RARITY_CONFIG) do
        for _, kw in ipairs(r.keywords) do
            if name:find(kw) then
                return r.level
            end
        end
    end

    local num = name:match("lvl(%d+)")
        or name:match("level(%d+)")
        or name:match("tier(%d+)")
        or name:match("rarity(%d+)")
    if num then
        return tonumber(num)
    end

    return nil
end

-- ==================== ПЛАВНЫЙ ПОЛЁТ (20 studs/s) ====================
local function flyTo(targetPart)
    local char = player.Character
    if not char then return false end
    local hrp = char:FindFirstChild("HumanoidRootPart")
    if not hrp then return false end

    local distance = (hrp.Position - targetPart.Position).Magnitude
    if distance > 500 then return false end

    local duration = distance / CONFIG.FlySpeed
    local tweenInfo = TweenInfo.new(duration, Enum.EasingStyle.Linear)
    local goal = { CFrame = targetPart.CFrame + Vector3.new(0, 3, 0) }
    local tween = TweenService:Create(hrp, tweenInfo, goal)
    tween:Play()
    tween.Completed:Wait()  -- ждём окончания полёта
    return true
end

-- ==================== ВСПОМОГАТЕЛЬНЫЕ ФУНКЦИИ ====================
local function collectPrompt(prompt)
    if prompt and prompt:IsA("ProximityPrompt") and prompt.Enabled then
        prompt:InputHoldBegin()
        task.wait(prompt.HoldDuration)
        prompt:InputHoldEnd()
        return true
    end
    return false
end

local function isContainer(obj)
    local name = obj.Name:lower()
    if name:find("chest") or name:find("сундук") or
       name:find("barrel") or name:find("бочка") or
       name:find("ore") or name:find("руд") then
        return true
    end
    return CollectionService:HasTag(obj, "Chest") or CollectionService:HasTag(obj, "Container")
end

-- ==================== СБОР ЛУТА (ПРИОРИТЕТ) ====================
local function collectOneLoot()
    local char = player.Character
    if not char then return false end
    local hrp = char:FindFirstChild("HumanoidRootPart")
    if not hrp then return false end

    for _, obj in ipairs(workspace:GetDescendants()) do
        if obj:IsA("BasePart") or obj:IsA("Model") then
            if not isContainer(obj) then
                local rarity = getRarity(obj)
                if rarity and state.rarityEnabled[rarity] then
                    local part = obj:IsA("BasePart") and obj or obj:FindFirstChildWhichIsA("BasePart", true)
                    if part and (part.Position - hrp.Position).Magnitude < 250 then
                        -- Плавный полёт к луту
                        flyTo(part)
                        task.wait(0.15)
                        local prompt = obj:FindFirstChildWhichIsA("ProximityPrompt", true)
                        if prompt and prompt.Enabled then
                            collectPrompt(prompt)
                        end
                        state.stats.loot = state.stats.loot + 1
                        return true
                    end
                end
            end
        end
    end
    return false
end

-- ==================== ОТКРЫТИЕ СУНДУКА (ПРИОРИТЕТ 2) ====================
local function openOneChest()
    local char = player.Character
    if not char then return false end
    local hrp = char:FindFirstChild("HumanoidRootPart")
    if not hrp then return false end

    local now = tick()
    for _, obj in ipairs(workspace:GetDescendants()) do
        if obj:IsA("BasePart") or obj:IsA("Model") then
            local name = obj.Name:lower()
            local isChest = name:find("chest") or name:find("сундук") or CollectionService:HasTag(obj, "Chest")
            if isChest then
                local last = state.recentChests[obj]
                if not last or (now - last) >= 5 then
                    local part = obj:IsA("BasePart") and obj or obj:FindFirstChildWhichIsA("BasePart", true)
                    if part and (part.Position - hrp.Position).Magnitude < 300 then
                        state.recentChests[obj] = now
                        -- Плавный полёт к сундуку
                        flyTo(part)
                        task.wait(0.15)
                        local prompt = obj:FindFirstChildWhichIsA("ProximityPrompt", true)
                        if prompt and prompt.Enabled then
                            collectPrompt(prompt)
                            state.stats.chests = state.stats.chests + 1
                            task.wait(0.4) -- даём луту появиться
                        end
                        return true
                    end
                end
            end
        end
    end
    return false
end

-- ==================== ЗАПУСК / ОСТАНОВКА ФАРМА ====================
local function stopFarm()
    state.chestFarmActive = false
end

local function startChestFarm()
    stopFarm()
    state.chestFarmActive = true
    task.spawn(function()
        while state.chestFarmActive do
            task.wait(0.1)
            if not state.toggles.chests then
                state.chestFarmActive = false
                break
            end

            -- Приоритет 1: подобрать подходящий лут
            local collected = collectOneLoot()
            if not collected then
                -- Приоритет 2: открыть сундук
                openOneChest()
            end
        end
    end)
end

-- ==================== ВКЛАДКИ ====================
local function showTab(tabName)
    state.currentTab = tabName
    clearBody()

    if tabName == "Обзор" then
        sectionTitle("СТАТУС ФАРМА")
        infoCard("Сундуки", state.toggles.chests and "Активен" or "Выключен")
        local enabledRarities = {}
        for _, r in ipairs(RARITY_CONFIG) do
            if state.rarityEnabled[r.level] then
                table.insert(enabledRarities, tostring(r.level))
            end
        end
        infoCard("Лутаемая редкость", #enabledRarities > 0 and ("Ур. " .. table.concat(enabledRarities, ", ")) or "Ничего не выбрано")
        infoCard("Собрано", string.format("Сундуков: %d · Лута: %d", state.stats.chests, state.stats.loot))

    elseif tabName == "Фарм" then
        sectionTitle("СУНДУКИ (единственный источник)")
        toggleRow("Фарм сундуков", "Плавный полёт (20 studs/s) → открытие → сбор лута", "chests", function(on)
            if on then startChestFarm() else stopFarm() end
        end)

        sectionTitle("РЕДКОСТЬ ЛУТА (что подбирать)")
        for _, r in ipairs(RARITY_CONFIG) do
            rarityRow(r)
        end

        sectionTitle("ДЕЙСТВИЯ")
        actionButton("🔍 Сканировать ближайшие предметы (консоль)", function()
            local char = player.Character
            if not char then return end
            local hrp = char:FindFirstChild("HumanoidRootPart")
            if not hrp then return end
            print("=== [SEKTORA] Сканирование ===")
            local found = 0
            for _, obj in ipairs(workspace:GetDescendants()) do
                if obj:IsA("BasePart") or obj:IsA("Model") then
                    local part = obj:IsA("BasePart") and obj or obj:FindFirstChildWhichIsA("BasePart", true)
                    if part and (part.Position - hrp.Position).Magnitude < 60 then
                        local rarity = getRarity(obj)
                        if rarity then
                            print(string.format("[SEKTORA] %s | class=%s | rarity=%d | container=%s",
                                obj.Name, obj.ClassName, rarity, tostring(isContainer(obj))))
                            found = found + 1
                        end
                    end
                end
            end
            print("[SEKTORA] Найдено с редкостью: " .. found)
        end)

        actionButton("⏹ Остановить фарм", function()
            stopFarm()
            state.toggles.chests = false
            showTab("Фарм")
        end)

        actionButton("♻ Сброс статистики", function()
            state.stats.chests = 0
            state.stats.loot = 0
            state.recentChests = {}
            showTab("Фарм")
        end)

    elseif tabName == "Сектора" then
        sectionTitle("ВЫБОР СЕКТОРА")
        local current = CONFIG.Sectors[state.selectedSector]
        infoCard("Текущий сектор", current or "Не выбран")
        actionButton("Следующий сектор", function()
            state.selectedSector += 1
            if state.selectedSector > #CONFIG.Sectors then
                state.selectedSector = 1
            end
            showTab("Сектора")
        end)
        sectionTitle("ДОСТУПНЫЕ СЕКТОРА")
        for index, sector in ipairs(CONFIG.Sectors) do
            local selected = index == state.selectedSector
            actionButton((selected and "✓ " or "○ ") .. sector, function()
                state.selectedSector = index
                showTab("Сектора")
            end)
        end

    elseif tabName == "Игрок" then
        sectionTitle("ИНФОРМАЦИЯ")
        infoCard("Имя", player.Name)
        infoCard("Отображаемое имя", player.DisplayName)
        infoCard("UserId", tostring(player.UserId))

    elseif tabName == "Настройки" then
        sectionTitle("НАСТРОЙКИ")
        infoCard("Версия", "SEKTORA CHEST FARM v4 (FLY 20)")
        infoCard("Фарм", "Сундуки → лут по редкости")
        actionButton("Свернуть меню", function()
            state.minimized = true
            body.Visible = false
            nav.Visible = false
            main.Size = UDim2.fromOffset(360, 68)
        end)
        actionButton("Закрыть интерфейс", function()
            stopFarm()
            gui:Destroy()
        end)
    end
end

-- ==================== ВКЛАДКИ-КНОПКИ ====================
local tabs = {"Обзор", "Фарм", "Сектора", "Игрок", "Настройки"}
for index, tabName in ipairs(tabs) do
    local button = Instance.new("TextButton")
    button.Name = "Tab_" .. tabName
    button.Size = UDim2.fromOffset(92, 32)
    button.BackgroundColor3 = CONFIG.Panel2
    button.Text = tabName
    button.TextColor3 = CONFIG.Text
    button.TextSize = 11
    button.Font = Enum.Font.GothamSemibold
    button.LayoutOrder = index
    button.Parent = nav
    corner(button, 8)
    button.Activated:Connect(function()
        showTab(tabName)
    end)
end

-- ==================== СВОРАЧИВАНИЕ ====================
minimize.Activated:Connect(function()
    state.minimized = not state.minimized
    if state.minimized then
        body.Visible = false
        nav.Visible = false
        main.Size = UDim2.fromOffset(360, 68)
        minimize.Text = "+"
    else
        body.Visible = true
        nav.Visible = true
        main.Size = UDim2.fromOffset(360, 500)
        minimize.Text = "—"
    end
end)

-- ==================== ПЕРЕТАСКИВАНИЕ ====================
local dragging = false
local dragInput
local dragStart
local startPosition

header.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        dragging = true
        dragStart = input.Position
        startPosition = main.Position
        input.Changed:Connect(function()
            if input.UserInputState == Enum.UserInputState.End then
                dragging = false
            end
        end)
    end
end)

header.InputChanged:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
        dragInput = input
    end
end)

UserInputService.InputChanged:Connect(function(input)
    if dragging and input == dragInput then
        local delta = input.Position - dragStart
        main.Position = UDim2.new(
            startPosition.X.Scale,
            startPosition.X.Offset + delta.X,
            startPosition.Y.Scale,
            startPosition.Y.Offset + delta.Y
        )
    end
end)

showTab("Обзор")
print("[SEKTORA] v4 загружен: плавный полёт 20 studs/s, фарм сундуков, фильтр редкости (2,3,4,5 по умолчанию).")
