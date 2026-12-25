if getgenv().SektoraUnload then
    pcall(getgenv().SektoraUnload)
end

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local CollectionService = game:GetService("CollectionService")
local VirtualUser = game:GetService("VirtualUser")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

-- ==================== КОНФИГ ====================
local CONFIG = {
    Title = "SEKTORA",
    Subtitle = "CHEST FARM v5 · ENGINE REWRITE",
    Accent = Color3.fromRGB(71, 151, 255),
    Background = Color3.fromRGB(13, 17, 25),
    Panel = Color3.fromRGB(22, 28, 39),
    Panel2 = Color3.fromRGB(29, 37, 51),
    Text = Color3.fromRGB(238, 243, 250),
    Muted = Color3.fromRGB(139, 151, 170),
    Good = Color3.fromRGB(77, 201, 139),
    Warning = Color3.fromRGB(255, 190, 80),
    Bad = Color3.fromRGB(232, 92, 92),
    FlySpeed = 22,          -- studs/s
    MaxDistance = 400,
    ScanInterval = 0.55,
    ChestCooldown = 6,
    LootCooldown = 2,
    Keybind = Enum.KeyCode.RightShift,
    Sectors = {"N", "S", "E", "W"},
}

local RARITY_COLORS = {
    [0] = Color3.fromRGB(150, 160, 175),
    [1] = Color3.fromRGB(120, 200, 150),
    [2] = Color3.fromRGB(90, 170, 255),
    [3] = Color3.fromRGB(190, 130, 255),
    [4] = Color3.fromRGB(255, 200, 90),
    [5] = Color3.fromRGB(255, 90, 140),
}

local RARITY_CONFIG = {
    { level = 0, label = "Ур. 0 — Обычный",     keywords = {"common", "обычн", "normal", "wood", "дерев"} },
    { level = 1, label = "Ур. 1 — Необычный",   keywords = {"uncommon", "необычн", "stone", "камен"} },
    { level = 2, label = "Ур. 2 — Редкий",      keywords = {"rare", "редк", "copper", "медь", "iron", "желез"} },
    { level = 3, label = "Ур. 3 — Эпический",   keywords = {"epic", "эпич", "gold", "золот", "sulfur", "сер"} },
    { level = 4, label = "Ур. 4 — Легендарный", keywords = {"legendary", "легенд", "diamond", "алмаз"} },
    { level = 5, label = "Ур. 5 — Мифический",  keywords = {"mythic", "мифич", "myth"} },
}

local CHEST_KEYWORDS = {"chest", "сундук", "barrel", "бочка", "crate", "ящик"}
local LOOT_KEYWORDS  = {"ore", "руд", "loot", "лут", "drop", "дроп", "pickup"}
local SELL_KEYWORDS  = {"sell", "прода", "shop", "магазин", "trader", "торгов"}

-- ==================== СОСТОЯНИЕ ====================
local state = {
    toggles = { farm = false, esp = false, antiAfk = true },
    rarityEnabled = {},
    flySpeed = CONFIG.FlySpeed,
    maxDistance = CONFIG.MaxDistance,
    selectedSector = 1,
    minimized = false,
    farmActive = false,
    candidates = {},
    cooldowns = {},
    esp = {},
    lastScan = 0,
    stats = { chests = 0, loot = 0, startedAt = os.clock() },
}
for _, r in ipairs(RARITY_CONFIG) do
    state.rarityEnabled[r.level] = (r.level >= 2)
end

local connections = {}
local function track(conn)
    table.insert(connections, conn)
    return conn
end

-- ==================== УДАЛЕНИЕ СТАРОГО ====================
local old = playerGui:FindFirstChild("SektoraRedesigned")
if old then old:Destroy() end

-- ==================== GUI ====================
local gui = Instance.new("ScreenGui")
gui.Name = "SektoraRedesigned"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 999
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

local uiscale = Instance.new("UIScale")
uiscale.Parent = main

local function updateScale()
    local camera = workspace.CurrentCamera
    if not camera then return end
    local vp = camera.ViewportSize
    uiscale.Scale = math.clamp(math.min(vp.X / 420, vp.Y / 560), 0.72, 1)
end
updateScale()
if workspace.CurrentCamera then
    track(workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(updateScale))
end

-- тост-уведомления
local toastHolder = Instance.new("Frame")
toastHolder.Size = UDim2.new(1, 0, 0, 40)
toastHolder.Position = UDim2.new(0, 0, 1, 8)
toastHolder.BackgroundTransparency = 1
toastHolder.Parent = main

local function toast(text, color)
    local t = Instance.new("TextLabel")
    t.Size = UDim2.new(1, -24, 0, 30)
    t.Position = UDim2.fromOffset(12, 0)
    t.BackgroundColor3 = CONFIG.Panel2
    t.BackgroundTransparency = 0.05
    t.Text = " " .. text
    t.TextXAlignment = Enum.TextXAlignment.Left
    t.TextColor3 = color or CONFIG.Text
    t.TextSize = 11
    t.Font = Enum.Font.GothamMedium
    t.Parent = toastHolder
    corner(t, 8)
    stroke(t, color or CONFIG.Accent, 0.5)
    task.delay(1.8, function()
        t:TweenBackgroundColor3?()
        if t and t.Parent then t:Destroy() end
    end)
end

-- заголовок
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

-- навигация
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
track(navLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
    nav.CanvasSize = UDim2.fromOffset(navLayout.AbsoluteContentSize.X + 4, 0)
end))

-- тело
local body = Instance.new("ScrollingFrame")
body.Name = "Page"
body.Position = UDim2.fromOffset(12, 125)
body.Size = UDim2.new(1, -24, 1, -175)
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
track(bodyLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
    body.CanvasSize = UDim2.fromOffset(0, bodyLayout.AbsoluteContentSize.Y + 12)
end))

local function clearBody()
    for _, child in ipairs(body:GetChildren()) do
        if child ~= bodyLayout then child:Destroy() end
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

local function infoCard(titleText, detailText, color)
    local f = card(66)
    local t = label(f, titleText, 14, color or CONFIG.Text, Enum.Font.GothamSemibold)
    t.Position = UDim2.fromOffset(13, 7)
    t.Size = UDim2.new(1, -26, 0, 22)
    local d = label(f, detailText, 11, CONFIG.Muted)
    d.Position = UDim2.fromOffset(13, 31)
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
    button.AutoButtonColor = false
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
    b.Size = UDim2.new(1, -4, 0, 42)
    b.BackgroundColor3 = CONFIG.Panel2
    b.Text = text
    b.TextColor3 = CONFIG.Text
    b.TextSize = 12
    b.Font = Enum.Font.GothamSemibold
    b.AutoButtonColor = false
    b.Parent = body
    corner(b, 10)
    stroke(b, Color3.fromRGB(55, 71, 95), 0.35)
    b.Activated:Connect(function()
        local ok, err = pcall(callback)
        if not ok then toast("Ошибка: " .. tostring(err), CONFIG.Bad) end
    end)
    return b
end

local function rarityRow(cfg)
    local f = card(44)
    local dot = Instance.new("Frame")
    dot.Size = UDim2.fromOffset(10, 10)
    dot.Position = UDim2.new(0, 12, 0.5, -5)
    dot.BackgroundColor3 = RARITY_COLORS[cfg.level] or CONFIG.Text
    dot.BorderSizePixel = 0
    dot.Parent = f
    corner(dot, 5)

    local t = label(f, cfg.label, 12, CONFIG.Text, Enum.Font.GothamMedium)
    t.Position = UDim2.fromOffset(30, 0)
    t.Size = UDim2.new(1, -94, 1, 0)

    local b = Instance.new("TextButton")
    b.Size = UDim2.fromOffset(48, 26)
    b.Position = UDim2.new(1, -60, 0.5, -13)
    b.BackgroundColor3 = state.rarityEnabled[cfg.level] and CONFIG.Good or CONFIG.Panel2
    b.Text = state.rarityEnabled[cfg.level] and "ВКЛ" or "ВЫКЛ"
    b.TextColor3 = CONFIG.Text
    b.TextSize = 9
    b.Font = Enum.Font.GothamBold
    b.AutoButtonColor = false
    b.Parent = f
    corner(b, 8)
    b.Activated:Connect(function()
        state.rarityEnabled[cfg.level] = not state.rarityEnabled[cfg.level]
        b.Text = state.rarityEnabled[cfg.level] and "ВКЛ" or "ВЫКЛ"
        b.BackgroundColor3 = state.rarityEnabled[cfg.level] and CONFIG.Good or CONFIG.Panel2
    end)
end

-- ==================== РЕДКОСТЬ / КЛАССИФИКАЦИЯ ====================
local function matchKeywords(name, list)
    local lower = name:lower()
    for _, kw in ipairs(list) do
        if lower:find(kw, 1, true) then return true end
    end
    return false
end

local function isChest(obj)
    if matchKeywords(obj.Name, CHEST_KEYWORDS) then return true end
    if CollectionService:HasTag(obj, "Chest") or CollectionService:HasTag(obj, "Container") then return true end
    return false
end

local function rarityOf(obj)
    local node = obj
    local depth = 0
    while node and node ~= workspace and depth < 4 do
        for _, key in ipairs({"Rarity", "rarity", "Level", "level", "Tier", "tier", "RarityLevel"}) do
            local v = node:GetAttribute(key)
            if v ~= nil then
                if type(v) == "number" then
                    return math.clamp(math.floor(v), 0, 5)
                end
                local s = tostring(v):lower()
                for _, r in ipairs(RARITY_CONFIG) do
                    for _, kw in ipairs(r.keywords) do
                        if s:find(kw, 1, true) then return r.level end
                    end
                end
            end
        end
        node = node.Parent
        depth += 1
    end

    local name = obj.Name:lower()
    for _, r in ipairs(RARITY_CONFIG) do
        for _, kw in ipairs(r.keywords) do
            if name:find(kw, 1, true) then return r.level end
        end
    end

    local n = name:match("lvl%s*(%d)") or name:match("level%s*(%d)") or name:match("tier%s*(%d)")
    if n then return tonumber(n) end
    return nil
end

local function findPrompt(obj)
    local direct = obj:FindFirstChildOfClass("ProximityPrompt")
    if direct then return direct end
    local d = obj:FindFirstChildWhichIsA("ProximityPrompt", true)
    if d then return d end
    local parent = obj.Parent
    local depth = 0
    while parent and parent ~= workspace and depth < 3 do
        local q = parent:FindFirstChildOfClass("ProximityPrompt")
        if q then return q end
        for _, ch in ipairs(parent:GetChildren()) do
            if ch:IsA("ProximityPrompt") then return ch end
        end
        parent = parent.Parent
        depth += 1
    end
    return nil
end

-- ==================== СКАНЕР + ESP ====================
local function clearEsp()
    for _, hl in pairs(state.esp) do
        if hl then hl:Destroy() end
    end
    state.esp = {}
end

local function updateEsp()
    clearEsp()
    if not state.toggles.esp then return end
    for _, c in ipairs(state.candidates) do
        local color = c.isChest and CONFIG.Warning or (RARITY_COLORS[c.rarity] or CONFIG.Accent)
        local hl = Instance.new("Highlight")
        hl.FillColor = color
        hl.FillTransparency = 0.6
        hl.OutlineColor = color
        hl.OutlineTransparency = 0.1
        hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
        hl.Adornee = c.part
        hl.Parent = gui
        state.esp[c.part] = hl
    end
end

local function cleanCooldowns()
    if #state.candidates > 0 then
        for part in pairs(state.cooldowns) do
            if not part.Parent then state.cooldowns[part] = nil end
        end
    end
end

local function refreshCandidates(force)
    local now = os.clock()
    if not force and (now - state.lastScan) < CONFIG.ScanInterval then return end
    state.lastScan = now

    local char = player.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    if not hrp then return end
    local origin = hrp.Position
    local limit = state.maxDistance

    local list = {}
    for _, obj in ipairs(workspace:GetDescendants()) do
        if obj:IsA("BasePart") and obj.Parent and not obj:IsDescendantOf(char) then
            local chest = isChest(obj)
            local rarity = rarityOf(obj)
            if chest or rarity then
                local dist = (obj.Position - origin).Magnitude
                if dist <= limit then
                    table.insert(list, {
                        part = obj,
                        dist = dist,
                        rarity = rarity or 0,
                        isChest = chest,
                    })
                end
            end
        end
    end
    table.sort(list, function(a, b) return a.dist < b.dist end)

    local trimmed = {}
    for i = 1, math.min(#list, 60) do trimmed[i] = list[i] end
    state.candidates = trimmed

    cleanCooldowns()
    updateEsp()
end

-- ==================== ДВИЖОК ПОЛЁТА ====================
local flyToken = 0
local flyConn = nil
local flying = false

local function restoreRoot()
    local char = player.Character
    local root = char and char:FindFirstChild("HumanoidRootPart")
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if root then
        root.Anchored = false
        root.CanCollide = true
    end
    if hum then
        hum.PlatformStand = false
        pcall(function() hum:ChangeState(Enum.HumanoidStateType.Freefall) end)
    end
end

local function cancelFlight()
    flyToken += 1
    flying = false
    if flyConn then
        flyConn:Disconnect()
        flyConn = nil
    end
    restoreRoot()
end

local function flyTo(targetPos, speed)
    local char = player.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if not hrp or not hum then return false end

    flyToken += 1
    local token = flyToken
    flying = true

    local start = hrp.Position
    local dist = (targetPos - start).Magnitude
    if dist < 2 then
        flying = false
        return true
    end

    local duration = math.max(dist / math.max(speed or state.flySpeed, 1), 0.06)
    hrp.Anchored = true
    hrp.CanCollide = false
    hum.PlatformStand = true

    local elapsed = 0
    flyConn = RunService.Heartbeat:Connect(function(dt)
        if token ~= flyToken then return end
        local c = player.Character
        local root = c and c:FindFirstChild("HumanoidRootPart")
        if not root then return end
        elapsed += dt
        local a = math.clamp(elapsed / duration, 0, 1)
        local e = a < 0.5 and (2 * a * a) or (1 - ((-2 * a + 2) ^ 2) / 2)
        root.CFrame = CFrame.new(start:Lerp(targetPos, e))
        if a >= 1 then
            flying = false
            if flyConn then
                flyConn:Disconnect()
                flyConn = nil
            end
        end
    end)

    while flying and token == flyToken do
        task.wait()
    end

    if token == flyToken then restoreRoot() end
    return token == flyToken
end

-- ==================== ПРОМПТЫ ====================
local function holdPrompt(prompt)
    if not prompt or not prompt:IsA("ProximityPrompt") or not prompt.Enabled then return false end
    local ok = pcall(function()
        prompt:InputHoldBegin()
        if prompt.HoldDuration > 0 then
            task.wait(prompt.HoldDuration)
        else
            task.wait()
        end
        prompt:InputHoldEnd()
    end)
    return ok
end

-- ==================== ОБРАБОТКА ЦЕЛИ ====================
local function handleTarget(c)
    local char = player.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    if not hrp then return false end

    if (c.part.Position - hrp.Position).Magnitude > state.maxDistance then return false end

    local arrived = flyTo(c.part.Position + Vector3.new(0, 3, 0), state.flySpeed)
    if not arrived then return false end
    task.wait(0.08)

    local prompt = findPrompt(c.part)
    if prompt and prompt.Enabled then
        holdPrompt(prompt)
        if c.isChest then
            state.stats.chests += 1
            task.wait(0.45)       -- ждём спавн лута
            state.lastScan = 0    -- принудительный рескан
        else
            state.stats.loot += 1
        end
        state.cooldowns[c.part] = os.clock()
        return true
    end
    state.cooldowns[c.part] = os.clock()
    return false
end

local function pickTarget()
    local now = os.clock()
    for _, c in ipairs(state.candidates) do
        local cd = state.cooldowns[c.part]
        local ready = not cd or (now - cd) > (c.isChest and CONFIG.ChestCooldown or CONFIG.LootCooldown)
        if ready then
            if c.isChest and state.toggles.farm then
                return c
            elseif not c.isChest and state.rarityEnabled[c.rarity] then
                return c
            end
        end
    end
    return nil
end

-- ==================== ЦИКЛ ФАРМА ====================
local farmThread = nil
local farmToken = 0

local function stopFarm()
    farmToken += 1
    state.farmActive = false
    cancelFlight()
end

local function startFarm()
    stopFarm()
    state.farmActive = true
    local token = farmToken

    farmThread = task.spawn(function()
        while state.farmActive and token == farmToken do
            local char = player.Character
            local hum = char and char:FindFirstChildOfClass("Humanoid")
            if not char or not char:FindFirstChild("HumanoidRootPart") or (hum and hum.Health <= 0) then
                task.wait(0.5)
                continue
            end

            refreshCandidates()
            local target = pickTarget()
            if target then
                handleTarget(target)
            else
                task.wait(0.3)
            end
        end
    end)
end

-- ==================== ТЕЛЕПОРТ К ОБЪЕКТАМ ====================
local function teleportToKeywords(keywords, labelText)
    local char = player.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    if not hrp then return end

    local best, bestDist = nil, math.huge
    for _, obj in ipairs(workspace:GetDescendants()) do
        if obj:IsA("BasePart") and obj.Parent and not obj:IsDescendantOf(char) then
            if matchKeywords(obj.Name, keywords) then
                local d = (obj.Position - hrp.Position).Magnitude
                if d < bestDist then best, bestDist = obj, d end
            end
        end
    end

    if not best then
        toast("Не найдено: " .. labelText, CONFIG.Warning)
        return
    end
    toast(string.format("%s → %.0f studs", labelText, bestDist), CONFIG.Accent)
    flyTo(best.Position + Vector3.new(0, 3, 0), state.flySpeed)
end

-- ==================== АНТИ-AFK ====================
local vu = Instance.new("VirtualUser")
vu.Parent = game:GetService("VirtualUser")
track(player.Idled:Connect(function()
    if state.toggles.antiAfk then
        vu:CaptureController()
        vu:ClickButton2(Vector2.new())
    end
end))

-- ==================== ВКЛАДКИ ====================
local tabButtons = {}
local activeTab = "Обзор"

local function highlightTabs()
    for name, btn in pairs(tabButtons) do
        if name == activeTab then
            btn.BackgroundColor3 = CONFIG.Accent
        else
            btn.BackgroundColor3 = CONFIG.Panel2
        end
    end
end

local showTab

showTab = function(tabName)
    activeTab = tabName
    highlightTabs()
    clearBody()

    if tabName == "Обзор" then
        sectionTitle("СТАТУС")
        infoCard("Фарм", state.toggles.farm and "АКТИВЕН" or "выключен",
            state.toggles.farm and CONFIG.Good or CONFIG.Muted)
        infoCard("ESP", state.toggles.esp and "включён" or "выключен",
            state.toggles.esp and CONFIG.Accent or CONFIG.Muted)
        local enabled = {}
        for _, r in ipairs(RARITY_CONFIG) do
            if state.rarityEnabled[r.level] then table.insert(enabled, tostring(r.level)) end
        end
        infoCard("Фильтр редкости", #enabled > 0 and ("Ур. " .. table.concat(enabled, ", ")) or "ничего не выбрано")
        infoCard("Собрано", string.format("Сундуков: %d · Лута: %d", state.stats.chests, state.stats.loot))
        local mins = math.floor((os.clock() - state.stats.startedAt) / 60)
        infoCard("Сессия", string.format("%d мин · скорость %d · радиус %d",
            mins, math.floor(state.flySpeed), math.floor(state.maxDistance)))

    elseif tabName == "Фарм" then
        sectionTitle("АВТОФАРМ")
        toggleRow("Фарм сундуков + лута", "Полёт → открытие → сбор по фильтру", "farm", function(on)
            if on then startFarm() else stopFarm() end
        end)
        toggleRow("ESP сундуков и лута", "Подсветка целей по цвету редкости", "esp", function()
            if state.toggles.esp then refreshCandidates(true) else clearEsp() end
        end)

        sectionTitle("ФИЛЬТР РЕДКОСТИ ЛУТА")
        for _, r in ipairs(RARITY_CONFIG) do
            rarityRow(r)
        end

        sectionTitle("ДЕЙСТВИЯ")
        actionButton("Сканировать сейчас", function()
            refreshCandidates(true)
            toast(string.format("Целей рядом: %d", #state.candidates), CONFIG.Accent)
        end)
        actionButton("Лог сканирования (консоль)", function()
            local char = player.Character
            local hrp = char and char:FindFirstChild("HumanoidRootPart")
            if not hrp then return end
            print("=== [SEKTORA] ЛОГ СКАНИРОВАНИЯ ===")
            local count = 0
            for _, obj in ipairs(workspace:GetDescendants()) do
                if obj:IsA("BasePart") and obj.Parent and not obj:IsDescendantOf(char) then
                    local d = (obj.Position - hrp.Position).Magnitude
                    if d < 70 then
                        print(string.format("%s | %s | %d studs | chest=%s | rarity=%s | prompt=%s",
                            obj.Name, obj.ClassName, math.floor(d),
                            tostring(isChest(obj)), tostring(rarityOf(obj)),
                            tostring(findPrompt(obj) ~= nil)))
                        count += 1
                        if count >= 40 then break end
                    end
                end
            end
            print("=== [SEKTORA] конец ===")
        end)
        actionButton("Остановить фарм", function()
            state.toggles.farm = false
            stopFarm()
            showTab("Фарм")
        end)
        actionButton("Сброс статистики", function()
            state.stats.chests = 0
            state.stats.loot = 0
            state.stats.startedAt = os.clock()
            state.cooldowns = {}
            showTab("Фарм")
        end)

    elseif tabName == "Сектора" then
        sectionTitle("СЕКТОРА")
        infoCard("Текущий", CONFIG.Sectors[state.selectedSector] or "—")
        actionButton("Телепорт в сектор", function()
            local s = CONFIG.Sectors[state.selectedSector]
            if s then
                teleportToKeywords({s, "sector", "сектор"}, "Сектор " .. s)
            end
        end)
        actionButton("Следующий сектор", function()
            state.selectedSector = (state.selectedSector % #CONFIG.Sectors) + 1
            showTab("Сектора")
        end)
        for i, s in ipairs(CONFIG.Sectors) do
            actionButton(((i == state.selectedSector) and "✓ " or "○ ") .. s, function()
                state.selectedSector = i
                showTab("Сектора")
            end)
        end

    elseif tabName == "Игрок" then
        sectionTitle("ПРОФИЛЬ")
        infoCard("Имя", player.Name)
        infoCard("DisplayName", player.DisplayName)
        infoCard("UserId", tostring(player.UserId))
        sectionTitle("ПОЛЕЗНОЕ")
        actionButton("Телепорт к зоне продажи", function()
            teleportToKeywords(SELL_KEYWORDS, "Зона продажи")
        end)
        actionButton("Телепорт к сундуку", function()
            teleportToKeywords(CHEST_KEYWORDS, "Сундук")
        end)

    elseif tabName == "Настройки" then
        sectionTitle("СКОРОСТЬ ПОЛЁТА")
        for _, v in ipairs({12, 22, 40, 70, 120}) do
            actionButton(((math.floor(state.flySpeed) == v) and "✓ " or "") .. v .. " studs/s", function()
                state.flySpeed = v
                showTab("Настройки")
                toast("Скорость: " .. v, CONFIG.Accent)
            end)
        end
        sectionTitle("РАДИУС ПОИСКА")
        for _, v in ipairs({150, 300, 400, 600, 900}) do
            actionButton(((state.maxDistance == v) and "✓ " or "") .. v .. " studs", function()
                state.maxDistance = v
                state.lastScan = 0
                showTab("Настройки")
            end)
        end
        sectionTitle("ПРОЧЕЕ")
        toggleRow("Анти-AFK", "Не выкидывает за простой", "antiAfk")
        infoCard("Клавиша меню", tostring(CONFIG.Keybind.Name))
        infoCard("Версия", "SEKTORA v5 · ENGINE REWRITE")
        actionButton("Свернуть", function()
            state.minimized = true
            body.Visible = false
            nav.Visible = false
            toastHolder.Visible = false
            main.Size = UDim2.fromOffset(360, 68)
            minimize.Text = "+"
        end)
        actionButton("Выгрузить скрипт", function()
            if getgenv().SektoraUnload then getgenv().SektoraUnload() end
        end)
    end
end

for index, tabName in ipairs({"Обзор", "Фарм", "Сектора", "Игрок", "Настройки"}) do
    local button = Instance.new("TextButton")
    button.Size = UDim2.fromOffset(92, 32)
    button.BackgroundColor3 = CONFIG.Panel2
    button.Text = tabName
    button.TextColor3 = CONFIG.Text
    button.TextSize = 11
    button.Font = Enum.Font.GothamSemibold
    button.AutoButtonColor = false
    button.LayoutOrder = index
    button.Parent = nav
    corner(button, 8)
    button.Activated:Connect(function() showTab(tabName) end)
    tabButtons[tabName] = button
end

-- ==================== СВОРАЧИВАНИЕ ====================
minimize.Activated:Connect(function()
    state.minimized = not state.minimized
    if state.minimized then
        body.Visible = false
        nav.Visible = false
        toastHolder.Visible = false
        main.Size = UDim2.fromOffset(360, 68)
        minimize.Text = "+"
    else
        body.Visible = true
        nav.Visible = true
        toastHolder.Visible = true
        main.Size = UDim2.fromOffset(360, 500)
        minimize.Text = "—"
    end
end)

-- ==================== ПЕРЕТАСКИВАНИЕ ====================
local dragging = false
local dragInput
local dragStart
local startPosition

track(header.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        dragging = true
        dragStart = input.Position
        startPosition = main.Position
        input.Changed:Connect(function()
            if input.UserInputState == Enum.UserInputState.End then dragging = false end
        end)
    end
end))

track(header.InputChanged:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
        dragInput = input
    end
end))

track(UserInputService.InputChanged:Connect(function(input)
    if dragging and input == dragInput then
        local delta = input.Position - dragStart
        main.Position = UDim2.new(
            startPosition.X.Scale,
            startPosition.X.Offset + delta.X,
            startPosition.Y.Scale,
            startPosition.Y.Offset + delta.Y
        )
    end
end))

-- ==================== КЛАВИША ====================
track(UserInputService.InputBegan:Connect(function(input, processed)
    if processed then return end
    if input.KeyCode == CONFIG.Keybind then
        gui.Enabled = not gui.Enabled
    end
end))

-- ==================== ВЫГРУЗКА ====================
getgenv().SektoraUnload = function()
    state.farmActive = false
    farmToken += 1
    cancelFlight()
    clearEsp()
    for _, conn in ipairs(connections) do
        pcall(function() conn:Disconnect() end)
    end
    connections = {}
    if gui then gui:Destroy() end
    getgenv().SektoraUnload = nil
    print("[SEKTORA] выгружен")
end

showTab("Обзор")
print("[SEKTORA] v5 загружен. Меню: RightShift. Фарм: вкладка «Фарм».")
```
