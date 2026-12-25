local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local CONFIG = {
    Title = "SEKTORA",
    Subtitle = "MOBILE CONTROL PANEL",
    Accent = Color3.fromRGB(71, 151, 255),
    Background = Color3.fromRGB(13, 17, 25),
    Panel = Color3.fromRGB(22, 28, 39),
    Panel2 = Color3.fromRGB(29, 37, 51),
    Text = Color3.fromRGB(238, 243, 250),
    Muted = Color3.fromRGB(139, 151, 170),
    Good = Color3.fromRGB(77, 201, 139),
    Warning = Color3.fromRGB(255, 190, 80),

    -- Пример, реальные названия нужно уточнить.
    Sectors = {"N", "S", "E", "W"},
    Ores = {"Камень", "Медь", "Железо", "Сера", "Золото"},
}

local state = {
    toggles = {
        barrels = false,
        chests = false,
        notifications = true,
        safeOnly = true,
    },
    ores = {},
    selectedSector = 1,
    currentTab = "Обзор",
    minimized = false,
}

for _, ore in ipairs(CONFIG.Ores) do
    state.ores[ore] = false
end

local old = playerGui:FindFirstChild("SektoraRedesigned")
if old then old:Destroy() end

local gui = Instance.new("ScreenGui")
gui.Name = "SektoraRedesigned"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = playerGui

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

local function toggleRow(titleText, detailText, key)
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

local function oreRow(ore)
    local f = card(48)

    local t = label(f, ore, 13, CONFIG.Text, Enum.Font.GothamMedium)
    t.Position = UDim2.fromOffset(12, 0)
    t.Size = UDim2.new(1, -70, 1, 0)

    local b = Instance.new("TextButton")
    b.Size = UDim2.fromOffset(34, 28)
    b.Position = UDim2.new(1, -46, 0.5, -14)
    b.BackgroundColor3 = state.ores[ore] and CONFIG.Accent or CONFIG.Panel2
    b.Text = state.ores[ore] and "✓" or "+"
    b.TextColor3 = CONFIG.Text
    b.TextSize = 15
    b.Font = Enum.Font.GothamBold
    b.Parent = f
    corner(b, 8)

    b.Activated:Connect(function()
        state.ores[ore] = not state.ores[ore]
        b.Text = state.ores[ore] and "✓" or "+"
        b.BackgroundColor3 = state.ores[ore] and CONFIG.Accent or CONFIG.Panel2
    end)
end
local function showTab(tabName)
    state.currentTab = tabName
    clearBody()

    if tabName == "Обзор" then
        sectionTitle("ПАНЕЛЬ УПРАВЛЕНИЯ")
        infoCard("Добро пожаловать", "Мобильный интерфейс SEKTORA")
        infoCard("Режим работы", "Демонстрационный интерфейс • без автодействий")

        sectionTitle("БЫСТРЫЕ ПЕРЕКЛЮЧАТЕЛИ")
        toggleRow("Сбор бочек", "Состояние переключателя интерфейса", "barrels")
        toggleRow("Поиск сундуков", "Состояние переключателя интерфейса", "chests")
        toggleRow("Уведомления", "Локальные уведомления интерфейса", "notifications")

    elseif tabName == "Фарм" then
        sectionTitle("КАТЕГОРИИ")
        toggleRow("Бочки", "Переключатель категории", "barrels")

        sectionTitle("ВЫБОР РУД")
        infoCard("Выбранные ресурсы", "Отметь нужные позиции ниже")

        for _, ore in ipairs(CONFIG.Ores) do
            oreRow(ore)
        end

    elseif tabName == "Сундуки" then
        sectionTitle("ПОИСК СУНДУКОВ")
        toggleRow("Поиск сундуков", "Только настройка интерфейса", "chests")
        toggleRow("Только доступные места", "Не учитывать закрытые зоны", "safeOnly")
        toggleRow("Уведомления", "Уведомлять о событиях интерфейса", "notifications")

        infoCard("Правило", "Недоступные места не должны обрабатываться.")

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

            actionButton(
                (selected and "✓  " or "○  ") .. sector,
                function()
                    state.selectedSector = index
                    showTab("Сектора")
                end
            )
        end

        infoCard(
            "Внимание",
            "N / S / E / W — пример. Замени список на реальные сектора."
        )

    elseif tabName == "Игрок" then
        sectionTitle("ИНФОРМАЦИЯ")

        infoCard("Имя", player.Name)
        infoCard("Отображаемое имя", player.DisplayName)
        infoCard("UserId", tostring(player.UserId))

    elseif tabName == "Настройки" then
        sectionTitle("НАСТРОЙКИ ИНТЕРФЕЙСА")

        infoCard("Версия", "SEKTORA MOBILE UI")
        infoCard("Устройство", "Адаптация под мобильный экран")

        actionButton("Свернуть меню", function()
            state.minimized = true
            body.Visible = false
            nav.Visible = false
            main.Size = UDim2.fromOffset(360, 68)
        end)

        actionButton("Закрыть интерфейс", function()
            gui:Destroy()
        end)
    end
end

local tabs = {
    "Обзор",
    "Фарм",
    "Сундуки",
    "Сектора",
    "Игрок",
    "Настройки",
}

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

-- Перемещение окна пальцем или мышью
local dragging = false
local dragInput
local dragStart
local startPosition

header.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then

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
    if input.UserInputType == Enum.UserInputType.MouseMovement
        or input.UserInputType == Enum.UserInputType.Touch then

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

print("[SEKTORA] Интерфейс загружен.")
