```lua
--[[
    SECTORS.Lua (VNMA) — v6 // OVERDRIVE
    Engine rewrite: bezier flight, spatial-grid scanner, diff-based ESP
    (small/large chests, loot, players), persistence, HUD, blacklist, retries.
]]

if getgenv().SektoraUnload then pcall(getgenv().SektoraUnload) end

local Players            = game:GetService("Players")
local UserInputService   = game:GetService("UserInputService")
local RunService         = game:GetService("RunService")
local CollectionService  = game:GetService("CollectionService")
local HttpService        = game:GetService("HttpService")
local VirtualUser        = game:GetService("VirtualUser")

local player    = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

-- ======================================================================
-- CONFIG
-- ======================================================================
local CONFIG = {
    Title = "SEKTORA", Subtitle = "OVERDRIVE v6",
    Accent   = Color3.fromRGB(71, 151, 255),
    Bg       = Color3.fromRGB(12, 15, 22),
    Panel    = Color3.fromRGB(21, 26, 36),
    Panel2   = Color3.fromRGB(29, 36, 50),
    Text     = Color3.fromRGB(238, 243, 250),
    Muted    = Color3.fromRGB(134, 147, 167),
    Good     = Color3.fromRGB(77, 201, 139),
    Warn     = Color3.fromRGB(255, 190, 80),
    Bad      = Color3.fromRGB(232, 92, 92),
    Player   = Color3.fromRGB(90, 220, 255),
    SmallChest = Color3.fromRGB(255, 214, 90),
    LargeChest = Color3.fromRGB(255, 118, 60),

    FlySpeed = 26, MaxDistance = 400, ScanInterval = 0.5,
    ChestCooldown = 5, LootCooldown = 1.5, ArrivalOffset = 3.2,
    LargeChestSize = 7, BezierLift = 0.35, BezierMaxLift = 42,
    CellSize = 64, MaxTargets = 80,
    KeyMenu = Enum.KeyCode.RightShift,
    KeyFarm = Enum.KeyCode.F,
    KeyEsp  = Enum.KeyCode.E,
    Sectors = {"N", "S", "E", "W"},
    File = "sektora_v6.json",
}

local RARITY = {
    { level = 0, label = "Ур.0 · Обычный",     kw = {"common","обычн","normal","wood","дерев"} },
    { level = 1, label = "Ур.1 · Необычный",   kw = {"uncommon","необычн","stone","камен"} },
    { level = 2, label = "Ур.2 · Редкий",      kw = {"rare","редк","copper","медь","iron","желез"} },
    { level = 3, label = "Ур.3 · Эпический",   kw = {"epic","эпич","gold","золот","sulfur","сер"} },
    { level = 4, label = "Ур.4 · Легендарный", kw = {"legendary","легенд","diamond","алмаз"} },
    { level = 5, label = "Ур.5 · Мифический",  kw = {"mythic","мифич","myth"} },
}
local RCOLOR = {
    [0] = Color3.fromRGB(150,160,175), [1] = Color3.fromRGB(120,200,150),
    [2] = Color3.fromRGB(90,170,255),  [3] = Color3.fromRGB(190,130,255),
    [4] = Color3.fromRGB(255,200,90),  [5] = Color3.fromRGB(255,90,140),
}

local CHEST_KW = {"chest","сундук","barrel","бочка","crate","ящик","case","locker"}
local LOOT_KW  = {"ore","руд","loot","лут","drop","дроп","pickup","gem","кристалл"}
local SELL_KW  = {"sell","прода","shop","магазин","trader","торгов"}

-- ======================================================================
-- STATE
-- ======================================================================
local state = {
    toggles = {
        farm = false, espChestSmall = true, espChestLarge = true,
        espLoot = false, espPlayers = false, hud = true, antiAfk = true,
        autoSell = false,
    },
    rarity = {}, flySpeed = CONFIG.FlySpeed, maxDistance = CONFIG.MaxDistance,
    sector = 1, minimized = false, farmActive = false,
    targets = {}, cooldowns = {}, blacklist = {},
    lastScan = 0, lastPlayerScan = 0,
    stats = { chests = 0, loot = 0, fails = 0, startedAt = os.clock() },
    chestsSinceSell = 0,
}
for _, r in ipairs(RARITY) do state.rarity[r.level] = (r.level >= 2) end

local conns = {}
local function track(c) table.insert(conns, c); return c end
local function safe(fn, ...)
    local ok, res = pcall(fn, ...)
    if not ok then warn("[SEKTORA] " .. tostring(res)) end
    return ok, res
end

-- ======================================================================
-- PERSISTENCE
-- ======================================================================
local function saveConfig()
    if not writefile then return end
    safe(function()
        writefile(CONFIG.File, HttpService:JSONEncode({
            flySpeed = state.flySpeed, maxDistance = state.maxDistance,
            rarity = state.rarity, toggles = state.toggles, sector = state.sector,
        }))
    end)
end

local function loadConfig()
    if not (isfile and readfile and isfile(CONFIG.File)) then return end
    safe(function()
        local d = HttpService:JSONDecode(readfile(CONFIG.File))
        if type(d) ~= "table" then return end
        state.flySpeed = tonumber(d.flySpeed) or state.flySpeed
        state.maxDistance = tonumber(d.maxDistance) or state.maxDistance
        state.sector = tonumber(d.sector) or state.sector
        if type(d.rarity) == "table" then
            for k, v in pairs(d.rarity) do state.rarity[tonumber(k)] = v and true or false end
        end
        if type(d.toggles) == "table" then
            for k, v in pairs(d.toggles) do
                if state.toggles[k] ~= nil then state.toggles[k] = v and true or false end
            end
        end
    end)
end
loadConfig()

-- ======================================================================
-- UTIL
-- ======================================================================
local function kw(name, list)
    local l = name:lower()
    for _, k in ipairs(list) do if l:find(k, 1, true) then return true end end
    return false
end

local function root()
    local c = player.Character
    return c and c:FindFirstChild("HumanoidRootPart"), c
end

local function fmt(n) return n >= 1000 and string.format("%.1fk", n / 1000) or tostring(math.floor(n)) end
local function dist(a, b) return (a - b).Magnitude end

-- ======================================================================
-- GUI SHELL
-- ======================================================================
local old = playerGui:FindFirstChild("SektoraRedesigned")
if old then old:Destroy() end

local gui = Instance.new("ScreenGui")
gui.Name = "SektoraRedesigned"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 999
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = playerGui

local function corner(o, r)
    local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0, r or 10); c.Parent = o; return c
end
local function stroke(o, col, tr)
    local s = Instance.new("UIStroke"); s.Color = col or CONFIG.Panel2
    s.Transparency = tr or 0; s.Thickness = 1; s.Parent = o; return s
end
local function label(p, t, sz, col, f)
    local l = Instance.new("TextLabel")
    l.BackgroundTransparency = 1; l.Text = t; l.TextColor3 = col or CONFIG.Text
    l.TextSize = sz or 14; l.Font = f or Enum.Font.Gotham
    l.TextXAlignment = Enum.TextXAlignment.Left
    l.TextYAlignment = Enum.TextYAlignment.Center
    l.Parent = p; return l
end

local main = Instance.new("Frame")
main.AnchorPoint = Vector2.new(0.5, 0.5)
main.Position = UDim2.fromScale(0.5, 0.5)
main.Size = UDim2.fromOffset(372, 520)
main.BackgroundColor3 = CONFIG.Bg
main.BorderSizePixel = 0
main.Parent = gui
corner(main, 16)
stroke(main, Color3.fromRGB(56, 83, 119), 0.2)

local sc = Instance.new("UISizeConstraint")
sc.MinSize = Vector2.new(300, 340); sc.MaxSize = Vector2.new(560, 780); sc.Parent = main

local us = Instance.new("UIScale"); us.Parent = main
local function rescale()
    local cam = workspace.CurrentCamera
    if not cam then return end
    local v = cam.ViewportSize
    us.Scale = math.clamp(math.min(v.X / 430, v.Y / 590), 0.7, 1)
end
rescale()
if workspace.CurrentCamera then
    track(workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(rescale))
end

-- header
local header = Instance.new("Frame")
header.Size = UDim2.new(1, 0, 0, 66)
header.BackgroundColor3 = CONFIG.Panel
header.BorderSizePixel = 0
header.Parent = main
corner(header, 16)

local accent = Instance.new("Frame")
accent.Size = UDim2.new(1, 0, 0, 3)
accent.BackgroundColor3 = CONFIG.Accent
accent.BorderSizePixel = 0
accent.Parent = header

label(header, CONFIG.Title, 19, CONFIG.Text, Enum.Font.GothamBold).Position = UDim2.fromOffset(16, 9)
local sub = label(header, CONFIG.Subtitle, 9, CONFIG.Muted, Enum.Font.GothamMedium)
sub.Position = UDim2.fromOffset(17, 36)

local minimize = Instance.new("TextButton")
minimize.Size = UDim2.fromOffset(34, 30)
minimize.Position = UDim2.new(1, -46, 0, 17)
minimize.BackgroundColor3 = CONFIG.Panel2
minimize.Text = "—"
minimize.TextColor3 = CONFIG.Text
minimize.TextSize = 17
minimize.Font = Enum.Font.GothamBold
minimize.AutoButtonColor = false
minimize.Parent = header
corner(minimize, 8)

-- HUD
local hud = Instance.new("Frame")
hud.Size = UDim2.new(1, 0, 0, 26)
hud.Position = UDim2.new(0, 0, 0, 70)
hud.BackgroundTransparency = 1
hud.Parent = main

local hudText = label(hud, "", 10, CONFIG.Muted, Enum.Font.GothamMedium)
hudText.Size = UDim2.new(1, -24, 1, 0)
hudText.Position = UDim2.fromOffset(12, 0)

-- nav
local nav = Instance.new("ScrollingFrame")
nav.Position = UDim2.fromOffset(10, 98)
nav.Size = UDim2.new(1, -20, 0, 36)
nav.BackgroundTransparency = 1
nav.BorderSizePixel = 0
nav.ScrollBarThickness = 2
nav.ScrollingDirection = Enum.ScrollingDirection.X
nav.CanvasSize = UDim2.new(0, 0, 0, 0)
nav.Parent = main

local nl = Instance.new("UIListLayout")
nl.FillDirection = Enum.FillDirection.Horizontal
nl.Padding = UDim.new(0, 6)
nl.Parent = nav
track(nl:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
    nav.CanvasSize = UDim2.fromOffset(nl.AbsoluteContentSize.X + 4, 0)
end))

-- body
local body = Instance.new("ScrollingFrame")
body.Position = UDim2.fromOffset(12, 142)
body.Size = UDim2.new(1, -24, 1, -156)
body.BackgroundTransparency = 1
body.BorderSizePixel = 0
body.ScrollBarThickness = 3
body.ScrollBarImageColor3 = CONFIG.Accent
body.CanvasSize = UDim2.new(0, 0, 0, 0)
body.Parent = main

local bl = Instance.new("UIListLayout")
bl.Padding = UDim.new(0, 8)
bl.Parent = body
track(bl:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
    body.CanvasSize = UDim2.fromOffset(0, bl.AbsoluteContentSize.Y + 12)
end))

local function clearBody()
    for _, c in ipairs(body:GetChildren()) do
        if c ~= bl then c:Destroy() end
    end
end

-- resize grip
local grip = Instance.new("Frame")
grip.Size = UDim2.fromOffset(16, 16)
grip.Position = UDim2.new(1, -20, 1, -20)
grip.BackgroundColor3 = CONFIG.Panel2
grip.BorderSizePixel = 0
grip.Parent = main
corner(grip, 4)

-- toast
local toastFrame = Instance.new("Frame")
toastFrame.Size = UDim2.new(1, -24, 0, 28)
toastFrame.Position = UDim2.new(0, 12, 1, -34)
toastFrame.BackgroundColor3 = CONFIG.Panel2
toastFrame.BackgroundTransparency = 1
toastFrame.Parent = main
corner(toastFrame, 8)

local toastLabel = label(toastFrame, "", 11, CONFIG.Text, Enum.Font.GothamMedium)
toastLabel.Size = UDim2.new(1, -16, 1, 0)
toastLabel.Position = UDim2.fromOffset(8, 0)

local toastToken = 0
local function toast(text, col)
    toastToken += 1
    local my = toastToken
    toastFrame.BackgroundTransparency = 0.05
    toastLabel.Text = text
    toastLabel.TextColor3 = col or CONFIG.Text
    task.delay(2, function()
        if my == toastToken then
            toastFrame.BackgroundTransparency = 1
            toastLabel.Text = ""
        end
    end)
end

-- ======================================================================
-- COMPONENTS
-- ======================================================================
local function section(t)
    local l = label(body, t, 11, CONFIG.Muted, Enum.Font.GothamBold)
    l.Size = UDim2.new(1, -4, 0, 20)
end

local function card(h)
    local f = Instance.new("Frame")
    f.Size = UDim2.new(1, -4, 0, h or 52)
    f.BackgroundColor3 = CONFIG.Panel
    f.BorderSizePixel = 0
    f.Parent = body
    corner(f, 11)
    return f
end

local function info(title, detail, col)
    local f = card(64)
    label(f, title, 13, col or CONFIG.Text, Enum.Font.GothamSemibold).Position = UDim2.fromOffset(13, 7)
    local d = label(f, detail, 10, CONFIG.Muted)
    d.Position = UDim2.fromOffset(13, 30)
    d.Size = UDim2.new(1, -26, 0, 20)
end

local function toggleRow(title, detail, key, cb)
    local f = card(60)
    local t = label(f, title, 12, CONFIG.Text, Enum.Font.GothamSemibold)
    t.Position = UDim2.fromOffset(12, 6); t.Size = UDim2.new(1, -82, 0, 20)
    local d = label(f, detail or "", 9, CONFIG.Muted)
    d.Position = UDim2.fromOffset(12, 29); d.Size = UDim2.new(1, -82, 0, 18)

    local b = Instance.new("TextButton")
    b.Size = UDim2.fromOffset(48, 26)
    b.Position = UDim2.new(1, -60, 0.5, -13)
    b.BackgroundColor3 = state.toggles[key] and CONFIG.Good or CONFIG.Panel2
    b.Text = state.toggles[key] and "ВКЛ" or "ВЫКЛ"
    b.TextColor3 = CONFIG.Text; b.TextSize = 9; b.Font = Enum.Font.GothamBold
    b.AutoButtonColor = false; b.Parent = f
    corner(b, 8)
    b.Activated:Connect(function()
        state.toggles[key] = not state.toggles[key]
        b.Text = state.toggles[key] and "ВКЛ" or "ВЫКЛ"
        b.BackgroundColor3 = state.toggles[key] and CONFIG.Good or CONFIG.Panel2
        if cb then safe(cb, state.toggles[key]) end
        saveConfig()
    end)
end

local function button(text, cb, col)
    local b = Instance.new("TextButton")
    b.Size = UDim2.new(1, -4, 0, 40)
    b.BackgroundColor3 = col or CONFIG.Panel2
    b.Text = text; b.TextColor3 = CONFIG.Text; b.TextSize = 12
    b.Font = Enum.Font.GothamSemibold; b.AutoButtonColor = false
    b.Parent = body
    corner(b, 10); stroke(b, CONFIG.Panel2, 0.2)
    b.Activated:Connect(function()
        local ok, err = pcall(cb)
        if not ok then toast("Ошибка: " .. tostring(err), CONFIG.Bad) end
    end)
    return b
end

-- ======================================================================
-- CLASSIFICATION
-- ======================================================================
local function isChest(o)
    return kw(o.Name, CHEST_KW)
        or CollectionService:HasTag(o, "Chest")
        or CollectionService:HasTag(o, "Container")
end

local function chestClass(part)
    local model = part:FindFirstAncestorOfClass("Model")
    local size = part.Size
    if model then
        local ok, _, sz = pcall(model.GetBoundingBox, model)
        if ok and sz then size = sz end
    end
    return (math.max(size.X, size.Y, size.Z) >= CONFIG.LargeChestSize) and "large" or "small"
end

local function rarityOf(o)
    local node, depth = o, 0
    while node and node ~= workspace and depth < 4 do
        for _, k in ipairs({"Rarity","rarity","Level","level","Tier","tier","RarityLevel"}) do
            local v = node:GetAttribute(k)
            if v ~= nil then
                if type(v) == "number" then return math.clamp(math.floor(v), 0, 5) end
                local s = tostring(v):lower()
                for _, r in ipairs(RARITY) do
                    for _, kk in ipairs(r.kw) do if s:find(kk, 1, true) then return r.level end end
                end
            end
        end
        node = node.Parent; depth += 1
    end
    local n = o.Name:lower()
    for _, r in ipairs(RARITY) do
        for _, kk in ipairs(r.kw) do if n:find(kk, 1, true) then return r.level end end
    end
    local m = n:match("lvl%s*(%d)") or n:match("level%s*(%d)") or n:match("tier%s*(%d)")
    return m and tonumber(m) or nil
end

local function findPrompt(o)
    local p = o:FindFirstChildOfClass("ProximityPrompt")
    if p then return p end
    local d = o:FindFirstChildWhichIsA("ProximityPrompt", true)
    if d then return d end
    local par, depth = o.Parent, 0
    while par and par ~= workspace and depth < 3 do
        local q = par:FindFirstChildOfClass("ProximityPrompt")
        if q then return q end
        for _, c in ipairs(par:GetChildren()) do
            if c:IsA("ProximityPrompt") then return c end
        end
        par = par.Parent; depth += 1
    end
    return nil
end

-- ======================================================================
-- SCANNER (spatial grid)
-- ======================================================================
local function cellKey(v)
    return math.floor(v.X / CONFIG.CellSize) .. "|" .. math.floor(v.Y / CONFIG.CellSize)
        .. "|" .. math.floor(v.Z / CONFIG.CellSize)
end

local function refreshTargets(force)
    local now = os.clock()
    if not force and now - state.lastScan < CONFIG.ScanInterval then return end
    state.lastScan = now

    local hrp = root()
    if not hrp then return end
    local origin, limit = hrp.Position, state.maxDistance

    local grid = {}
    for _, o in ipairs(workspace:GetDescendants()) do
        if o:IsA("BasePart") and o.Parent then
            local chest = isChest(o)
            local rar = chest and nil or rarityOf(o)
            if chest or rar then
                local model = o:FindFirstAncestorOfClass("Model")
                local isChar = model and model:FindFirstChildOfClass("Humanoid")
                if not isChar then
                    local k = cellKey(o.Position)
                    grid[k] = grid[k] or {}
                    table.insert(grid[k], { part = o, chest = chest, rar = rar or 0,
                        cls = chest and chestClass(o) or nil })
                end
            end
        end
    end

    local list = {}
    local seen = {}
    local function harvest(k, dmin, dmax)
        local b = grid[k]
        if not b then return end
        for _, c in ipairs(b) do
            if not seen[c.part] then
                local d = dist(c.part.Position, origin)
                if d >= dmin and d <= dmax then
                    seen[c.part] = true
                    c.dist = d
                    table.insert(list, c)
                end
            end
        end
    end

    local r = math.ceil(limit / CONFIG.CellSize)
    local base = cellKey(origin)
    local bx, by, bz = base:match("^(-?%d+)|(-?%d+)|(-?%d+)$")
    bx, by, bz = tonumber(bx), tonumber(by), tonumber(bz)
    if bx then
        for x = -r, r do
            for y = -r, r do
                for z = -r, r do
                    harvest(x .. "|" .. y .. "|" .. z, 0, limit)
                end
            end
        end
    end

    table.sort(list, function(a, b)
        if a.chest ~= b.chest then return a.chest end
        if a.chest and a.cls ~= b.cls then return a.cls == "large" end
        if not a.chest and a.rar ~= b.rar then return a.rar > b.rar end
        return a.dist < b.dist
    end)

    local out = {}
    for i = 1, math.min(#list, CONFIG.MaxTargets) do out[i] = list[i] end
    state.targets = out

    for part in pairs(state.blacklist) do
        if not part.Parent then state.blacklist[part] = nil end
    end
    for part in pairs(state.cooldowns) do
        if not part.Parent then state.cooldowns[part] = nil end
    end
end

-- ======================================================================
-- FLIGHT ENGINE (bezier + noclip + cancel)
-- ======================================================================
local flyToken, flyConn, flying = 0, nil, false

local function restoreRig()
    local hrp, char = root()
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if hrp then hrp.Anchored = false; hrp.CanCollide = true end
    if char then
        for _, p in ipairs(char:GetDescendants()) do
            if p:IsA("BasePart") and p.Name ~= "HumanoidRootPart" then p.CanCollide = true end
        end
    end
    if hum then
        hum.PlatformStand = false
        safe(function() hum:ChangeState(Enum.HumanoidStateType.Freefall) end)
    end
end

local function cancelFlight()
    flyToken += 1
    flying = false
    if flyConn then flyConn:Disconnect(); flyConn = nil end
    restoreRig()
end

local function flyTo(target, speed)
    local hrp, char = root()
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if not hrp or not hum then return false end

    flyToken += 1
    local token = flyToken
    flying = true

    local start = hrp.Position
    local d = dist(target, start)
    if d < 2.5 then flying = false; return true end

    local lift = math.min(d * CONFIG.BezierLift, CONFIG.BezierMaxLift)
    local ctrl = start:Lerp(target, 0.5) + Vector3.new(0, lift, 0)
    local dur = math.max(d / math.max(speed or state.flySpeed, 1), 0.1)

    hrp.Anchored = true
    hrp.CanCollide = false
    hum.PlatformStand = true
    for _, p in ipairs(char:GetDescendants()) do
        if p:IsA("BasePart") and p.Name ~= "HumanoidRootPart" then p.CanCollide = false end
    end

    local t, lastProgress, stuckAt = 0, 0, 0
    local arrived = false

    flyConn = RunService.Heartbeat:Connect(function(dt)
        if token ~= flyToken then return end
        local r, c = root()
        if not r then return end

        t += dt
        local a = math.clamp(t / dur, 0, 1)
        local e = a < 0.5 and (4 * a * a * a) or (1 - ((-2 * a + 2) ^ 3) / 2)
        local u = 1 - e
        local pos = (u * u) * start + (2 * u * e) * ctrl + (e * e) * target
        r.CFrame = CFrame.new(pos)

        if e > lastProgress + 0.002 then
            lastProgress = e; stuckAt = t
        elseif t - stuckAt > 0.6 and a < 1 then
            r.CFrame = CFrame.new(target)
            arrived = true
            flying = false
            if flyConn then flyConn:Disconnect(); flyConn = nil end
            return
        end

        if a >= 1 then
            arrived = true
            flying = false
            if flyConn then flyConn:Disconnect(); flyConn = nil end
        end
    end)

    while flying and token == flyToken do task.wait() end
    if token == flyToken then restoreRig() end
    return arrived
end

local function holdPrompt(p)
    if not p or not p.Enabled then return false end
    local ok = pcall(function()
        p:InputHoldBegin()
        task.wait(math.max(p.HoldDuration, 0.05))
        p:InputHoldEnd()
    end)
    return ok
end

-- ======================================================================
-- ESP (diff based)
-- ======================================================================
local espStore = { small = {}, large = {}, loot = {}, players = {} }

local function buildEsp(inst, col, text)
    local hl = Instance.new("Highlight")
    hl.FillColor = col
    hl.FillTransparency = 0.62
    hl.OutlineColor = col
    hl.OutlineTransparency = 0.05
    hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
    hl.Adornee = inst
    hl.Parent = gui

    local bb = Instance.new("BillboardGui")
    bb.Size = UDim2.fromOffset(120, 34)
    bb.StudsOffsetWorldSpace = Vector3.new(0, 2.4, 0)
    bb.AlwaysOnTop = true
    bb.MaxDistance = 800
    bb.Adornee = inst
    bb.Parent = gui

    local tl = Instance.new("TextLabel")
    tl.BackgroundTransparency = 1
    tl.Size = UDim2.new(1, 0, 0, 16)
    tl.TextColor3 = col
    tl.TextStrokeTransparency = 0.4
    tl.TextSize = 11
    tl.Font = Enum.Font.GothamBold
    tl.Text = text or ""
    tl.Parent = bb

    local hpBg = Instance.new("Frame")
    hpBg.Size = UDim2.new(0.8, 0, 0, 4)
    hpBg.Position = UDim2.new(0.1, 0, 0, 18)
    hpBg.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
    hpBg.BorderSizePixel = 0
    hpBg.Parent = bb
    corner(hpBg, 2)

    local hp = Instance.new("Frame")
    hp.Size = UDim2.new(1, 0, 1, 0)
    hp.BackgroundColor3 = CONFIG.Good
    hp.BorderSizePixel = 0
    hp.Parent = hpBg
    corner(hp, 2)

    return { hl = hl, bb = bb, text = tl, hp = hp, hpBg = hpBg }
end

local function syncEsp(cat, wanted, col, showHp)
    local store = espStore[cat]
    for inst, rec in pairs(store) do
        if not wanted[inst] then
            rec.hl:Destroy(); rec.bb:Destroy()
            store[inst] = nil
        end
    end
    for inst, data in pairs(wanted) do
        local rec = store[inst]
        if not rec then
            rec = buildEsp(inst, col, data.text)
            store[inst] = rec
        end
        if rec.text then rec.text.Text = data.text end
        if showHp then
            rec.hpBg.Visible = true
            rec.hp.Size = UDim2.new(math.clamp(data.hp or 1, 0, 1), 0, 1, 0)
            rec.hp.BackgroundColor3 = (data.hp or 1) > 0.5 and CONFIG.Good or CONFIG.Bad
        else
            rec.hpBg.Visible = false
        end
    end
end

local function updateEsp()
    local hrp = root()
    if not hrp then return end
    local origin = hrp.Position

    local small, large, loot, players = {}, {}, {}, {}

    if state.toggles.espChestSmall or state.toggles.espChestLarge or state.toggles.espLoot then
        for _, c in ipairs(state.targets) do
            if c.chest then
                if c.cls == "large" and state.toggles.espChestLarge then
                    large[c.part] = { text = string.format("БОЛЬШОЙ [%d]", math.floor(c.dist)) }
                elseif c.cls == "small" and state.toggles.espChestSmall then
                    small[c.part] = { text = string.format("сундук [%d]", math.floor(c.dist)) }
                end
            elseif state.toggles.espLoot and state.rarity[c.rar] then
                loot[c.part] = { text = string.format("Ур.%d [%d]", c.rar, math.floor(c.dist)) }
            end
        end
    end

    if state.toggles.espPlayers then
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= player and p.Character then
                local h = p.Character:FindFirstChildOfClass("Humanoid")
                local hr = p.Character:FindFirstChild("HumanoidRootPart")
                if h and hr and h.Health > 0 then
                    players[hr] = {
                        text = string.format("%s [%d]", p.DisplayName, math.floor(dist(hr.Position, origin))),
                        hp = h.Health / math.max(h.MaxHealth, 1),
                    }
                end
            end
        end
    end

    syncEsp("small", small, CONFIG.SmallChest, false)
    syncEsp("large", large, CONFIG.LargeChest, false)
    syncEsp("loot", loot, CONFIG.Accent, false)
    syncEsp("players", players, CONFIG.Player, true)
end

local function clearEsp()
    for cat in pairs(espStore) do
        for inst, rec in pairs(espStore[cat]) do
            rec.hl:Destroy(); rec.bb:Destroy()
        end
        espStore[cat] = {}
    end
end

-- ======================================================================
-- ACTION
-- ======================================================================
local function handle(c)
    local hrp = root()
    if not hrp then return false end
    if dist(c.part.Position, hrp.Position) > state.maxDistance * 1.4 then return false end

    local ok = flyTo(c.part.Position + Vector3.new(0, CONFIG.ArrivalOffset, 0), state.flySpeed)
    if not ok then
        state.stats.fails += 1
        local bl = state.blacklist[c.part] or 0
        state.blacklist[c.part] = bl + 1
        if bl >= 3 then state.cooldowns[c.part] = os.clock() + 8 end
        return false
    end

    task.wait(0.07)
    local prompt = findPrompt(c.part)
    if prompt and prompt.Enabled then
        holdPrompt(prompt)
        if c.chest then
            state.stats.chests += 1
            state.chestsSinceSell += 1
            task.wait(0.4)
            state.lastScan = 0
        else
            state.stats.loot += 1
        end
        state.cooldowns[c.part] = os.clock()
        return true
    end
    state.cooldowns[c.part] = os.clock()
    return false
end

local function pick()
    local now = os.clock()
    for _, c in ipairs(state.targets) do
        local cd = state.cooldowns[c.part]
        local ready = not cd or now - cd > (c.chest and CONFIG.ChestCooldown or CONFIG.LootCooldown)
        if ready and not state.blacklist[c.part] then
            if c.chest or state.rarity[c.rar] then return c end
        end
    end
    return nil
end

-- ======================================================================
-- LOOPS
-- ======================================================================
local farmToken = 0

local function stopFarm()
    farmToken += 1
    state.farmActive = false
    cancelFlight()
end

local function sellTrip()
    local hrp = root()
    if not hrp then return end
    local best, bd = nil, math.huge
    for _, o in ipairs(workspace:GetDescendants()) do
        if o:IsA("BasePart") and o.Parent and kw(o.Name, SELL_KW) then
            local d = dist(o.Position, hrp.Position)
            if d < bd then best, bd = o, d end
        end
    end
    if not best then return false end
    flyTo(best.Position + Vector3.new(0, CONFIG.ArrivalOffset, 0), state.flySpeed)
    task.wait(0.15)
    local p = findPrompt(best)
    if p then holdPrompt(p); task.wait(0.3) end
    return true
end

local function startFarm()
    stopFarm()
    state.farmActive = true
    local token = farmToken
    task.spawn(function()
        while state.farmActive and token == farmToken do
            local hrp, char = root()
            local hum = char and char:FindFirstChildOfClass("Humanoid")
            if not hrp or (hum and hum.Health <= 0) then task.wait(0.4); continue end

            if state.toggles.autoSell and state.chestsSinceSell >= 15 then
                state.chestsSinceSell = 0
                if sellTrip() then task.wait(0.3) end
            end

            refreshTargets()
            local target = pick()
            if target then handle(target) else task.wait(0.25) end
        end
    end)
end

local vu = Instance.new("VirtualUser")
vu.Parent = game:GetService("VirtualUser")
track(player.Idled:Connect(function()
    if state.toggles.antiAfk then
        safe(function() vu:CaptureController(); vu:ClickButton2(Vector2.new()) end)
    end
end))

task.spawn(function()
    while gui.Parent do
        task.wait(0.25)
        if not state.toggles.espPlayers and #Players:GetPlayers() <= 1 then
            syncEsp("players", {}, CONFIG.Player, true)
        end
        safe(updateEsp)
    end
end)

task.spawn(function()
    while gui.Parent do
        task.wait(1)
        local cpm = state.stats.chests / math.max((os.clock() - state.stats.startedAt) / 60, 1)
        hudText.Text = string.format("целей %d · сундуков %d · лут %d · %d/мин · фейлов %d",
            #state.targets, state.stats.chests, state.stats.loot, math.floor(cpm), state.stats.fails)
        hudText.TextColor3 = state.farmActive and CONFIG.Good or CONFIG.Muted
    end
end)

-- ======================================================================
-- TABS
-- ======================================================================
local tabBtns = {}
local currentTab = "Обзор"
local showTab

local function markTabs()
    for n, b in pairs(tabBtns) do
        b.BackgroundColor3 = (n == currentTab) and CONFIG.Accent or CONFIG.Panel2
    end
end

showTab = function(name)
    currentTab = name
    markTabs()
    clearBody()

    if name == "Обзор" then
        section("СОСТОЯНИЕ")
        info("Фарм", state.farmActive and "АКТИВЕН" or "выключен", state.farmActive and CONFIG.Good or CONFIG.Muted)
        local en = {}
        for _, r in ipairs(RARITY) do if state.rarity[r.level] then table.insert(en, tostring(r.level)) end end
        info("Фильтр лута", #en > 0 and ("Ур. " .. table.concat(en, ",")) or "пусто")
        info("Собрано", string.format("сундуков %d · лута %d", state.stats.chests, state.stats.loot))
        info("Профиль", string.format("скорость %d · радиус %d", math.floor(state.flySpeed), math.floor(state.maxDistance)))
        info("Сессия", string.format("%d мин", math.floor((os.clock() - state.stats.startedAt) / 60)))

    elseif name == "Фарм" then
        section("АВТОФАРМ")
        toggleRow("Фарм сундуков", "полёт → открытие → сбор по фильтру", "farm", function(on)
            if on then startFarm() else stopFarm() end
        end)
        toggleRow("Авто-продажа", "слетать в зону продажи каждые 15 сундуков", "autoSell")
        section("ESP")
        toggleRow("Маленькие сундуки", "жёлтая подсветка", "espChestSmall")
        toggleRow("Большие сундуки", "оранжевая подсветка + приоритет", "espChestLarge")
        toggleRow("Лут по редкости", "подсветка предметов", "espLoot")
        toggleRow("Игроки", "ник, дистанция, здоровье", "espPlayers")
        section("ФИЛЬТР ЛУТА")
        for _, r in ipairs(RARITY) do
            local f = card(42)
            local dot = Instance.new("Frame")
            dot.Size = UDim2.fromOffset(10, 10)
            dot.Position = UDim2.new(0, 12, 0.5, -5)
            dot.BackgroundColor3 = RCOLOR[r.level]
            dot.BorderSizePixel = 0
            dot.Parent = f
            corner(dot, 5)
            local t = label(f, r.label, 11, CONFIG.Text, Enum.Font.GothamMedium)
            t.Position = UDim2.fromOffset(30, 0); t.Size = UDim2.new(1, -92, 1, 0)
            local b = Instance.new("TextButton")
            b.Size = UDim2.fromOffset(46, 24)
            b.Position = UDim2.new(1, -58, 0.5, -12)
            b.BackgroundColor3 = state.rarity[r.level] and CONFIG.Good or CONFIG.Panel2
            b.Text = state.rarity[r.level] and "ВКЛ" or "ВЫКЛ"
            b.TextColor3 = CONFIG.Text; b.TextSize = 9; b.Font = Enum.Font.GothamBold
            b.AutoButtonColor = false; b.Parent = f
            corner(b, 7)
            b.Activated:Connect(function()
                state.rarity[r.level] = not state.rarity[r.level]
                b.Text = state.rarity[r.level] and "ВКЛ" or "ВЫКЛ"
                b.BackgroundColor3 = state.rarity[r.level] and CONFIG.Good or CONFIG.Panel2
                saveConfig()
            end)
        end
        section("ДЕЙСТВИЯ")
        button("Сканировать", function()
            refreshTargets(true)
            toast(string.format("целей: %d", #state.targets), CONFIG.Accent)
        end)
        button("Лог объектов (консоль)", function()
            local hrp = root()
            if not hrp then return end
            print("=== [SEKTORA] ЛОГ ===")
            local n = 0
            for _, o in ipairs(workspace:GetDescendants()) do
                if o:IsA("BasePart") and o.Parent and dist(o.Position, hrp.Position) < 60 then
                    print(string.format("%s | %s | chest=%s | rarity=%s | prompt=%s",
                        o.Name, o.ClassName, tostring(isChest(o)),
                        tostring(rarityOf(o)), tostring(findPrompt(o) ~= nil)))
                    n += 1
                    if n >= 40 then break end
                end
            end
        end)
        button("Стоп + сброс кд", function()
            state.toggles.farm = false
            stopFarm()
            state.cooldowns = {}
            state.blacklist = {}
            showTab("Фарм")
        end)
        button("Сброс статистики", function()
            state.stats = { chests = 0, loot = 0, fails = 0, startedAt = os.clock() }
            showTab("Фарм")
        end)

    elseif name == "Сектора" then
        section("СЕКТОРА")
        info("Выбран", CONFIG.Sectors[state.sector] or "—")
        button("Телепорт в сектор", function()
            local s = CONFIG.Sectors[state.sector]
            if not s then return end
            local hrp = root()
            if not hrp then return end
            local best, bd = nil, math.huge
            for _, o in ipairs(workspace:GetDescendants()) do
                if o:IsA("BasePart") and o.Parent and (kw(o.Name, {s}) or kw(o.Name, {"sector", "сектор"})) then
                    local d = dist(o.Position, hrp.Position)
                    if d < bd then best, bd = o, d end
                end
            end
            if best then flyTo(best.Position + Vector3.new(0, CONFIG.ArrivalOffset, 0), state.flySpeed)
            else toast("сектор не найден", CONFIG.Warn) end
        end)
        button("Следующий", function()
            state.sector = (state.sector % #CONFIG.Sectors) + 1
            saveConfig(); showTab("Сектора")
        end)
        for i, s in ipairs(CONFIG.Sectors) do
            button((i == state.sector and "✓ " or "○ ") .. s, function()
                state.sector = i; saveConfig(); showTab("Сектора")
            end)
        end

    elseif name == "Игрок" then
        section("ПРОФИЛЬ")
        info("Имя", player.Name)
        info("DisplayName", player.DisplayName)
        info("UserId", tostring(player.UserId))
        section("БЫСТРЫЕ ТЕЛЕПОРТЫ")
        local function tp(list, name2)
            return function()
                local hrp = root()
                if not hrp then return end
                local best, bd = nil, math.huge
                for _, o in ipairs(workspace:GetDescendants()) do
                    if o:IsA("BasePart") and o.Parent and kw(o.Name, list) then
                        local d = dist(o.Position, hrp.Position)
                        if d < bd then best, bd = o, d end
                    end
                end
                if best then
                    toast(string.format("%s · %.0f", name2, bd), CONFIG.Accent)
                    flyTo(best.Position + Vector3.new(0, CONFIG.ArrivalOffset, 0), state.flySpeed)
                else toast(name2 .. ": не найдено", CONFIG.Warn) end
            end
        end
        button("Зона продажи", tp(SELL_KW, "Продажа"))
        button("Ближайший сундук", tp(CHEST_KW, "Сундук"))
        button("Ближайший лут", tp(LOOT_KW, "Лут"))
        section("ИГРОКИ В ИГРЕ")
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= player then
                button(p.DisplayName, function()
                    local hr = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
                    if hr then flyTo(hr.Position + Vector3.new(0, 5, 0), state.flySpeed) end
                end)
            end
        end

    elseif name == "Настройки" then
        section("СКОРОСТЬ")
        for _, v in ipairs({14, 26, 45, 80, 140}) do
            button(((math.floor(state.flySpeed) == v) and "✓ " or "") .. v, function()
                state.flySpeed = v; saveConfig(); showTab("Настройки")
            end)
        end
        section("РАДИУС")
        for _, v in ipairs({150, 300, 400, 700, 1000}) do
            button(((state.maxDistance == v) and "✓ " or "") .. v, function()
                state.maxDistance = v; state.lastScan = 0; saveConfig(); showTab("Настройки")
            end)
        end
        section("ПРОЧЕЕ")
        toggleRow("HUD", "строка статистики сверху", "hud", function(on) hud.Visible = on end)
        toggleRow("Анти-AFK", "не кикает за простой", "antiAfk")
        info("Клавиши", "меню RShift · фарм F · esp E")
        button("Сброс настроек", function()
            state.flySpeed = CONFIG.FlySpeed
            state.maxDistance = CONFIG.MaxDistance
            for _, r in ipairs(RARITY) do state.rarity[r.level] = (r.level >= 2) end
            saveConfig(); showTab("Настройки")
            toast("сброшено", CONFIG.Warn)
        end)
        button("Выгрузить", function() getgenv().SektoraUnload() end)
    end
end

for i, n in ipairs({"Обзор", "Фарм", "Сектора", "Игрок", "Настройки"}) do
    local b = Instance.new("TextButton")
    b.Size = UDim2.fromOffset(92, 32)
    b.BackgroundColor3 = CONFIG.Panel2
    b.Text = n; b.TextColor3 = CONFIG.Text; b.TextSize = 11
    b.Font = Enum.Font.GothamSemibold; b.AutoButtonColor = false
    b.LayoutOrder = i; b.Parent = nav
    corner(b, 8)
    b.Activated:Connect(function() showTab(n) end)
    tabBtns[n] = b
end

-- ======================================================================
-- MINIMIZE / DRAG / RESIZE / KEYS
-- ======================================================================
local function setMin(v)
    state.minimized = v
    body.Visible = not v
    nav.Visible = not v
    hud.Visible = (not v) and state.toggles.hud
    grip.Visible = not v
    main.Size = UDim2.fromOffset(372, v and 66 or 520)
    minimize.Text = v and "+" or "—"
end

minimize.Activated:Connect(function() setMin(not state.minimized) end)

local dragging, dragIn, dragStart, dragPos = false, nil, nil, nil

track(header.InputBegan:Connect(function(i)
    if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
        dragging = true
        dragStart = i.Position
        dragPos = main.Position
        i.Changed:Connect(function()
            if i.UserInputState == Enum.UserInputState.End then dragging = false end
        end)
    end
end))

track(header.InputChanged:Connect(function(i)
    if i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch then
        dragIn = i
    end
end))

track(UserInputService.InputChanged:Connect(function(i)
    if dragging and i == dragIn then
        local d = i.Position - dragStart
        main.Position = UDim2.new(dragPos.X.Scale, dragPos.X.Offset + d.X, dragPos.Y.Scale, dragPos.Y.Offset + d.Y)
    end
end))

local resizing, resizeStart, resizeSize = false, nil, nil

track(grip.InputBegan:Connect(function(i)
    if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
        resizing = true
        resizeStart = i.Position
        resizeSize = main.AbsoluteSize
        i.Changed:Connect(function()
            if i.UserInputState == Enum.UserInputState.End then resizing = false end
        end)
    end
end))

track(UserInputService.InputChanged:Connect(function(i)
    if resizing and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
        local d = i.Position - resizeStart
        main.Size = UDim2.fromOffset(
            math.clamp(resizeSize.X + d.X / us.Scale, 300, 560),
            math.clamp(resizeSize.Y + d.Y / us.Scale, 340, 780)
        )
    end
end))

track(UserInputService.InputBegan:Connect(function(i, proc)
    if proc then return end
    if i.KeyCode == CONFIG.KeyMenu then
        gui.Enabled = not gui.Enabled
    elseif i.KeyCode == CONFIG.KeyFarm then
        state.toggles.farm = not state.toggles.farm
        if state.toggles.farm then startFarm() else stopFarm() end
        toast(state.toggles.farm and "фарм ВКЛ" or "фарм ВЫКЛ", state.toggles.farm and CONFIG.Good or CONFIG.Warn)
    elseif i.KeyCode == CONFIG.KeyEsp then
        local on = not (state.toggles.espChestSmall or state.toggles.espChestLarge)
        state.toggles.espChestSmall, state.toggles.espChestLarge = on, on
        toast(on and "esp ВКЛ" or "esp ВЫКЛ", on and CONFIG.Good or CONFIG.Warn)
    end
end))

-- ======================================================================
-- UNLOAD
-- ======================================================================
getgenv().SektoraUnload = function()
    state.farmActive = false
    farmToken += 1
    cancelFlight()
    clearEsp()
    saveConfig()
    for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
    conns = {}
    if gui then gui:Destroy() end
    getgenv().SektoraUnload = nil
    print("[SEKTORA] выгружен")
end

hud.Visible = state.toggles.hud
showTab("Обзор")
print("[SEKTORA] v6 OVERDRIVE готов · RShift меню · F фарм · E esp")
```
