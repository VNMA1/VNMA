--[[ SECTORS.Lua (VNMA) — v9.1 // FIXES · aim + esp players + esp ore ]]

local genv = (typeof(getgenv) == "function" and getgenv()) or _G
if genv.SektoraUnload then pcall(genv.SektoraUnload) end

local Players           = game:GetService("Players")
local UserInputService  = game:GetService("UserInputService")
local RunService        = game:GetService("RunService")
local CollectionService = game:GetService("CollectionService")
local HttpService       = game:GetService("HttpService")

local player    = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local okFT, ft = pcall(function() return Enum.RaycastFilterType.Exclude end)
local FILTER_EXCLUDE = okFT and ft or Enum.RaycastFilterType.Blacklist

local function new(class, parent)
    local ok, inst = pcall(Instance.new, class)
    if not ok or not inst then error("Instance.new упал: " .. tostring(class)) end
    if parent then inst.Parent = parent end
    return inst
end

task.wait(0.4)

local CONFIG = {
    Title = "SEKTORA", Subtitle = "v9.1 FIX",
    Accent = Color3.fromRGB(71, 151, 255), Bg = Color3.fromRGB(11, 14, 20),
    Panel = Color3.fromRGB(20, 25, 34), Panel2 = Color3.fromRGB(29, 36, 50),
    Text = Color3.fromRGB(238, 243, 250), Muted = Color3.fromRGB(134, 147, 167),
    Good = Color3.fromRGB(77, 201, 139), Warn = Color3.fromRGB(255, 190, 80),
    Bad = Color3.fromRGB(232, 92, 92), Player = Color3.fromRGB(90, 220, 255),
    Small = Color3.fromRGB(255, 214, 90), Large = Color3.fromRGB(255, 118, 60),
    Ore = Color3.fromRGB(140, 255, 190),
    FlySpeed = 26, MaxDistance = 400, ScanInterval = 0.5,
    ChestCooldown = 5, LootCooldown = 1.5, ArrivalOffset = 3.2,
    LargeChestSize = 7, BezierLift = 0.35, BezierMaxLift = 42,
    CellSize = 64, MaxTargets = 90,
    KeyMenu = Enum.KeyCode.RightShift, KeyFarm = Enum.KeyCode.F,
    KeyEsp = Enum.KeyCode.E, KeyAim = Enum.KeyCode.Q,
    Sectors = {"N", "S", "E", "W"}, File = "sektora_v9.json",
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
local ORE_KW   = {"ore","руд","mineral","минерал","crystal","кристалл","gem","самоцвет","vein","жила"}
local LOOT_KW  = {"loot","лут","drop","дроп","pickup","bag","мешок"}
local SELL_KW  = {"sell","прода","shop","магазин","trader","торгов"}

local state = {
    toggles = {
        farm = false, farmOre = true,
        espChestSmall = true, espChestLarge = true, espOre = true,
        espLoot = false, espPlayers = false, tracers = true,
        hud = true, antiAfk = true, autoSell = false, aimButton = true,
    },
    rarity = {}, flySpeed = CONFIG.FlySpeed, maxDistance = CONFIG.MaxDistance,
    sector = 1, minimized = false, farmActive = false,
    targets = {}, cooldowns = {}, blacklist = {}, lastScan = 0,
    stats = { chests = 0, loot = 0, ores = 0, fails = 0, startedAt = os.clock() },
    chestsSinceSell = 0,
    aim = { enabled = false, fov = 150, smooth = 0.22, part = "head",
            wallCheck = true, teamCheck = false, predict = true, hold = true, holding = false },
}
for _, r in ipairs(RARITY) do state.rarity[r.level] = (r.level >= 2) end

local conns = {}
local function track(c) table.insert(conns, c); return c end
local function safe(fn, ...)
    local ok, res = pcall(fn, ...)
    if not ok then warn("[SEKTORA] " .. tostring(res)) end
    return ok, res
end

local function saveConfig()
    if type(writefile) ~= "function" then return end
    safe(function()
        writefile(CONFIG.File, HttpService:JSONEncode({
            flySpeed = state.flySpeed, maxDistance = state.maxDistance,
            rarity = state.rarity, toggles = state.toggles,
            sector = state.sector, aim = state.aim,
        }))
    end)
end

local function loadConfig()
    if type(readfile) ~= "function" or type(isfile) ~= "function" then return end
    if not isfile(CONFIG.File) then return end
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
        if type(d.aim) == "table" then
            for k, v in pairs(d.aim) do if state.aim[k] ~= nil then state.aim[k] = v end end
            state.aim.enabled = false
            state.aim.holding = false
        end
    end)
end
loadConfig()

local function kw(name, list)
    local l = name:lower()
    for _, k in ipairs(list) do if l:find(k, 1, true) then return true end end
    return false
end
local function root()
    local c = player.Character
    return c and c:FindFirstChild("HumanoidRootPart"), c
end
local function dist(a, b) return (a - b).Magnitude end

-- ==================== BUILD ====================
local gui, main, body, nav, hud, hudText, fovCircle, aimBtn, espStore, showTab

local function build()
    local old = playerGui:FindFirstChild("SektoraRedesigned")
    if old then old:Destroy() end

    gui = new("ScreenGui")
    gui.Name = "SektoraRedesigned"
    gui.ResetOnSpawn = false
    gui.IgnoreGuiInset = true
    gui.DisplayOrder = 999
    gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

    local function corner(o, r)
        local c = new("UICorner"); c.CornerRadius = UDim.new(0, r or 10); c.Parent = o; return c
    end
    local function stroke(o, col, tr)
        local s = new("UIStroke"); s.Color = col or CONFIG.Panel2
        s.Transparency = tr or 0; s.Thickness = 1; s.Parent = o; return s
    end
    local function label(p, t, sz, col, f)
        local l = new("TextLabel")
        l.BackgroundTransparency = 1; l.Text = t; l.TextColor3 = col or CONFIG.Text
        l.TextSize = sz or 14; l.Font = f or Enum.Font.Gotham
        l.TextXAlignment = Enum.TextXAlignment.Left
        l.TextYAlignment = Enum.TextYAlignment.Center
        l.Parent = p; return l
    end

    local tracerLayer = new("Frame", gui)
    tracerLayer.Size = UDim2.fromScale(1, 1)
    tracerLayer.BackgroundTransparency = 1
    tracerLayer.ZIndex = 1

    fovCircle = new("Frame", gui)
    fovCircle.AnchorPoint = Vector2.new(0.5, 0.5)
    fovCircle.Position = UDim2.fromScale(0.5, 0.5)
    fovCircle.BackgroundTransparency = 1
    fovCircle.BorderSizePixel = 0
    fovCircle.ZIndex = 2
    fovCircle.Visible = false
    corner(fovCircle, 10000)
    local fs = new("UIStroke", fovCircle)
    fs.Color = CONFIG.Accent; fs.Thickness = 1.5; fs.Transparency = 0.4

    aimBtn = new("TextButton", gui)
    aimBtn.Size = UDim2.fromOffset(68, 68)
    aimBtn.Position = UDim2.new(1, -88, 1, -164)
    aimBtn.BackgroundColor3 = CONFIG.Panel
    aimBtn.BackgroundTransparency = 0.15
    aimBtn.Text = "AIM"; aimBtn.TextColor3 = CONFIG.Text
    aimBtn.TextSize = 13; aimBtn.Font = Enum.Font.GothamBold
    aimBtn.AutoButtonColor = false; aimBtn.ZIndex = 20
    aimBtn.Visible = state.toggles.aimButton
    corner(aimBtn, 34)
    stroke(aimBtn, CONFIG.Accent, 0.4)

    main = new("Frame", gui)
    main.AnchorPoint = Vector2.new(0.5, 0.5)
    main.Position = UDim2.fromScale(0.5, 0.5)
    main.Size = UDim2.fromOffset(384, 540)
    main.BackgroundColor3 = CONFIG.Bg
    main.BorderSizePixel = 0
    main.ZIndex = 10
    corner(main, 16)
    stroke(main, Color3.fromRGB(56, 83, 119), 0.2)

    local sc = new("UISizeConstraint", main)
    sc.MinSize = Vector2.new(310, 350); sc.MaxSize = Vector2.new(600, 820)

    local us = new("UIScale", main)
    local function rescale()
        local cam = workspace.CurrentCamera
        if not cam then return end
        local v = cam.ViewportSize
        us.Scale = math.clamp(math.min(v.X / 440, v.Y / 610), 0.68, 1)
    end
    rescale()
    if workspace.CurrentCamera then
        track(workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(rescale))
    end

    local header = new("Frame", main)
    header.Size = UDim2.new(1, 0, 0, 66)
    header.BackgroundColor3 = CONFIG.Panel
    header.BorderSizePixel = 0
    corner(header, 16)

    local acc = new("Frame", header)
    acc.Size = UDim2.new(1, 0, 0, 3)
    acc.BackgroundColor3 = CONFIG.Accent
    acc.BorderSizePixel = 0

    local brand = label(header, CONFIG.Title, 19, CONFIG.Text, Enum.Font.GothamBold)
    brand.Position = UDim2.fromOffset(16, 9)
    brand.Size = UDim2.new(1, -100, 0, 24)
    local subtitle = label(header, CONFIG.Subtitle, 9, CONFIG.Muted, Enum.Font.GothamMedium)
    subtitle.Position = UDim2.fromOffset(17, 36)
    subtitle.Size = UDim2.new(1, -100, 0, 16)

    local minimize = new("TextButton", header)
    minimize.Size = UDim2.fromOffset(38, 34)
    minimize.Position = UDim2.new(1, -50, 0, 15)
    minimize.BackgroundColor3 = CONFIG.Panel2
    minimize.Text = "—"; minimize.TextColor3 = CONFIG.Text
    minimize.TextSize = 18; minimize.Font = Enum.Font.GothamBold
    minimize.AutoButtonColor = false
    corner(minimize, 8)

    hud = new("Frame", main)
    hud.Size = UDim2.new(1, 0, 0, 26)
    hud.Position = UDim2.new(0, 0, 0, 70)
    hud.BackgroundTransparency = 1

    hudText = label(hud, "", 10, CONFIG.Muted, Enum.Font.GothamMedium)
    hudText.Size = UDim2.new(1, -24, 1, 0)
    hudText.Position = UDim2.fromOffset(12, 0)

    nav = new("ScrollingFrame", main)
    nav.Position = UDim2.fromOffset(10, 98)
    nav.Size = UDim2.new(1, -20, 0, 36)
    nav.BackgroundTransparency = 1
    nav.BorderSizePixel = 0
    nav.ScrollBarThickness = 2
    nav.ScrollingDirection = Enum.ScrollingDirection.X
    nav.CanvasSize = UDim2.new(0, 0, 0, 0)

    local nl = new("UIListLayout", nav)
    nl.FillDirection = Enum.FillDirection.Horizontal
    nl.Padding = UDim.new(0, 6)
    track(nl:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
        nav.CanvasSize = UDim2.fromOffset(nl.AbsoluteContentSize.X + 4, 0)
    end))

    body = new("ScrollingFrame", main)
    body.Position = UDim2.fromOffset(12, 142)
    body.Size = UDim2.new(1, -24, 1, -158)
    body.BackgroundTransparency = 1
    body.BorderSizePixel = 0
    body.ScrollBarThickness = 3
    body.ScrollBarImageColor3 = CONFIG.Accent
    body.CanvasSize = UDim2.new(0, 0, 0, 0)

    local bl = new("UIListLayout", body)
    bl.Padding = UDim.new(0, 8)
    track(bl:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
        body.CanvasSize = UDim2.fromOffset(0, bl.AbsoluteContentSize.Y + 12)
    end))

    local function clearBody()
        for _, c in ipairs(body:GetChildren()) do if c ~= bl then c:Destroy() end end
    end

    local grip = new("Frame", main)
    grip.Size = UDim2.fromOffset(18, 18)
    grip.Position = UDim2.new(1, -22, 1, -22)
    grip.BackgroundColor3 = CONFIG.Panel2
    grip.BorderSizePixel = 0
    corner(grip, 5)

    local toastFrame = new("Frame", main)
    toastFrame.Size = UDim2.new(1, -24, 0, 28)
    toastFrame.Position = UDim2.new(0, 12, 1, -36)
    toastFrame.BackgroundColor3 = CONFIG.Panel2
    toastFrame.BackgroundTransparency = 1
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

    local function section(t)
        local l = label(body, t, 11, CONFIG.Muted, Enum.Font.GothamBold)
        l.Size = UDim2.new(1, -4, 0, 20)
    end
    local function card(h)
        local f = new("Frame", body)
        f.Size = UDim2.new(1, -4, 0, h or 54)
        f.BackgroundColor3 = CONFIG.Panel
        f.BorderSizePixel = 0
        corner(f, 11)
        return f
    end
    local function info(title, detail, col)
        local f = card(64)
        local t = label(f, title, 13, col or CONFIG.Text, Enum.Font.GothamSemibold)
        t.Position = UDim2.fromOffset(13, 7)
        local d = label(f, detail, 10, CONFIG.Muted)
        d.Position = UDim2.fromOffset(13, 30)
        d.Size = UDim2.new(1, -26, 0, 20)
    end
    local function rowToggle(title, detail, get, set)
        local f = card(60)
        local t = label(f, title, 12, CONFIG.Text, Enum.Font.GothamSemibold)
        t.Position = UDim2.fromOffset(12, 6); t.Size = UDim2.new(1, -86, 0, 20)
        local d = label(f, detail or "", 9, CONFIG.Muted)
        d.Position = UDim2.fromOffset(12, 29); d.Size = UDim2.new(1, -86, 0, 18)
        local b = new("TextButton", f)
        b.Size = UDim2.fromOffset(52, 30)
        b.Position = UDim2.new(1, -64, 0.5, -15)
        b.BackgroundColor3 = get() and CONFIG.Good or CONFIG.Panel2
        b.Text = get() and "ВКЛ" or "ВЫКЛ"
        b.TextColor3 = CONFIG.Text; b.TextSize = 9; b.Font = Enum.Font.GothamBold
        b.AutoButtonColor = false
        corner(b, 8)
        b.Activated:Connect(function()
            local v = not get()
            safe(set, v)
            b.Text = v and "ВКЛ" or "ВЫКЛ"
            b.BackgroundColor3 = v and CONFIG.Good or CONFIG.Panel2
            saveConfig()
        end)
    end
    local function button(text, cb, col)
        local b = new("TextButton", body)
        b.Size = UDim2.new(1, -4, 0, 42)
        b.BackgroundColor3 = col or CONFIG.Panel2
        b.Text = text; b.TextColor3 = CONFIG.Text; b.TextSize = 12
        b.Font = Enum.Font.GothamSemibold; b.AutoButtonColor = false
        corner(b, 10); stroke(b, CONFIG.Panel2, 0.2)
        b.Activated:Connect(function()
            local ok, err = pcall(cb)
            if not ok then toast("Ошибка: " .. tostring(err), CONFIG.Bad) end
        end)
        return b
    end
    local function choice(title, values, get, set)
        section(title)
        local f = card(40)
        local lay = new("UIListLayout", f)
        lay.FillDirection = Enum.FillDirection.Horizontal
        lay.Padding = UDim.new(0, 6)
        local pad = new("UIPadding", f)
        pad.PaddingLeft = UDim.new(0, 8); pad.PaddingTop = UDim.new(0, 7)
        for _, v in ipairs(values) do
            local b = new("TextButton", f)
            b.Size = UDim2.fromOffset(56, 26)
            b.BackgroundColor3 = (get() == v) and CONFIG.Accent or CONFIG.Panel2
            b.Text = tostring(v); b.TextColor3 = CONFIG.Text; b.TextSize = 10
            b.Font = Enum.Font.GothamBold; b.AutoButtonColor = false
            corner(b, 7)
            b.Activated:Connect(function()
                safe(set, v); saveConfig()
                for _, o in ipairs(f:GetChildren()) do
                    if o:IsA("TextButton") then o.BackgroundColor3 = CONFIG.Panel2 end
                end
                b.BackgroundColor3 = CONFIG.Accent
            end)
        end
    end

    local function isChest(o)
        return kw(o.Name, CHEST_KW) or CollectionService:HasTag(o, "Chest")
            or CollectionService:HasTag(o, "Container")
    end
    local function isOre(o) return kw(o.Name, ORE_KW) or CollectionService:HasTag(o, "Ore") end

    local function chestClass(part)
        local model = part:FindFirstAncestorOfClass("Model")
        local size = part.Size
        if model then
            local ok, _, sz = pcall(function() return model:GetBoundingBox() end)
            if ok and sz then size = sz end
        end
        return (math.max(size.X, size.Y, size.Z) >= CONFIG.LargeChestSize) and "large" or "small"
    end

    local function rarityOf(o)
        local node, depth = o, 0
        while node and node ~= workspace and depth < 4 do
            for _, k in ipairs({"Rarity","rarity","Level","level","Tier","tier"}) do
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

    local function cellKey(v)
        return math.floor(v.X / CONFIG.CellSize) .. "|" .. math.floor(v.Y / CONFIG.CellSize)
            .. "|" .. math.floor(v.Z / CONFIG.CellSize)
    end

    -- FIX: правильно парсим ключ ячейки (экранируем '-')
    local function parseCellKey(s)
        local a, b, c = s:match("^(%-?%d+)|(%-?%d+)|(%-?%d+)$")
        return tonumber(a), tonumber(b), tonumber(c)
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
                local ore = (not chest) and isOre(o)
                local rar = (not chest and not ore) and rarityOf(o) or nil
                if chest or ore or rar then
                    local model = o:FindFirstAncestorOfClass("Model")
                    if not (model and model:FindFirstChildOfClass("Humanoid")) then
                        local k = cellKey(o.Position)
                        grid[k] = grid[k] or {}
                        table.insert(grid[k], { part = o, chest = chest, ore = ore,
                            rar = rar or 0, cls = chest and chestClass(o) or nil })
                    end
                end
            end
        end

        local list, seen = {}, {}
        local r = math.ceil(limit / CONFIG.CellSize)
        -- FIX: парсим ячейку игрока корректно
        local bx, by, bz = parseCellKey(cellKey(origin))
        if bx and by and bz then
            -- FIX (главный баг): обход вокруг ячейки ИГРОКА, а не вокруг (0,0,0)
            for x = bx - r, bx + r do
                for y = by - r, by + r do
                    for z = bz - r, bz + r do
                        local bucket = grid[x .. "|" .. y .. "|" .. z]
                        if bucket then
                            for _, c in ipairs(bucket) do
                                if not seen[c.part] then
                                    local d = dist(c.part.Position, origin)
                                    if d <= limit then
                                        seen[c.part] = true
                                        c.dist = d
                                        table.insert(list, c)
                                    end
                                end
                            end
                        end
                    end
                end
            end
        end

        table.sort(list, function(a, b)
            if a.chest ~= b.chest then return a.chest end
            if a.chest and a.cls ~= b.cls then return a.cls == "large" end
            if a.ore ~= b.ore then return a.ore end
            if a.rar ~= b.rar then return a.rar > b.rar end
            return a.dist < b.dist
        end)

        local out = {}
        for i = 1, math.min(#list, CONFIG.MaxTargets) do out[i] = list[i] end
        state.targets = out
        for part in pairs(state.blacklist) do if not part.Parent then state.blacklist[part] = nil end end
        for part in pairs(state.cooldowns) do if not part.Parent then state.cooldowns[part] = nil end end
    end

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
        flyToken += 1; flying = false
        if flyConn then flyConn:Disconnect(); flyConn = nil end
        restoreRig()
    end
    local function flyTo(target, speed)
        local hrp, char = root()
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        if not hrp or not hum then return false end
        -- FIX: отключаем старый flyConn перед новой сессией (иначе утечка)
        if flyConn then pcall(function() flyConn:Disconnect() end); flyConn = nil end
        flyToken += 1
        local token = flyToken
        flying = true
        local start = hrp.Position
        local d = dist(target, start)
        if d < 2.5 then flying = false; return true end
        local lift = math.min(d * CONFIG.BezierLift, CONFIG.BezierMaxLift)
        local ctrl = start:Lerp(target, 0.5) + Vector3.new(0, lift, 0)
        local dur = math.max(d / math.max(speed or state.flySpeed, 1), 0.1)
        hrp.Anchored = true; hrp.CanCollide = false
        hum.PlatformStand = true
        for _, p in ipairs(char:GetDescendants()) do
            if p:IsA("BasePart") and p.Name ~= "HumanoidRootPart" then p.CanCollide = false end
        end
        local t, prog, stuckAt, arrived = 0, 0, 0, false
        flyConn = RunService.Heartbeat:Connect(function(dt)
            if token ~= flyToken then
                -- FIX: самодисконнект при устаревании
                pcall(function() flyConn:Disconnect() end); flyConn = nil
                return
            end
            local r = root()
            if not r then return end
            t += dt
            local a = math.clamp(t / dur, 0, 1)
            local e = a < 0.5 and (4 * a * a * a) or (1 - ((-2 * a + 2) ^ 3) / 2)
            local u = 1 - e
            r.CFrame = CFrame.new((u * u) * start + (2 * u * e) * ctrl + (e * e) * target)
            if e > prog + 0.002 then prog = e; stuckAt = t
            elseif t - stuckAt > 0.6 and a < 1 then
                r.CFrame = CFrame.new(target)
                arrived, flying = true, false
                if flyConn then pcall(function() flyConn:Disconnect() end); flyConn = nil end
                return
            end
            if a >= 1 then
                arrived, flying = true, false
                if flyConn then pcall(function() flyConn:Disconnect() end); flyConn = nil end
            end
        end)
        while flying and token == flyToken do task.wait() end
        if token == flyToken then restoreRig() end
        return arrived
    end
    local function holdPrompt(p)
        if not p or not p.Enabled then return false end
        return (pcall(function()
            p:InputHoldBegin()
            task.wait(math.max(p.HoldDuration, 0.05))
            p:InputHoldEnd()
        end))
    end

    espStore = { small = {}, large = {}, ore = {}, loot = {}, players = {} }
    local function buildEsp(inst, col, text, withTracer)
        local hl = new("Highlight", gui)
        hl.FillColor = col; hl.FillTransparency = 0.62
        hl.OutlineColor = col; hl.OutlineTransparency = 0.05
        hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
        hl.Adornee = inst
        local bb = new("BillboardGui", gui)
        bb.Size = UDim2.fromOffset(130, 36)
        bb.StudsOffsetWorldSpace = Vector3.new(0, 2.4, 0)
        bb.AlwaysOnTop = true; bb.MaxDistance = 900
        bb.Adornee = inst
        local tl = new("TextLabel", bb)
        tl.BackgroundTransparency = 1
        tl.Size = UDim2.new(1, 0, 0, 16)
        tl.TextColor3 = col; tl.TextStrokeTransparency = 0.4
        tl.TextSize = 11; tl.Font = Enum.Font.GothamBold
        tl.Text = text or ""
        local hpBg = new("Frame", bb)
        hpBg.Size = UDim2.new(0.8, 0, 0, 4)
        hpBg.Position = UDim2.new(0.1, 0, 0, 18)
        hpBg.BackgroundColor3 = Color3.fromRGB(28, 28, 28)
        hpBg.BorderSizePixel = 0
        corner(hpBg, 2)
        local hp = new("Frame", hpBg)
        hp.Size = UDim2.new(1, 0, 1, 0)
        hp.BackgroundColor3 = CONFIG.Good
        hp.BorderSizePixel = 0
        corner(hp, 2)
        local tr
        if withTracer then
            tr = new("Frame", tracerLayer)
            tr.AnchorPoint = Vector2.new(0.5, 0)
            tr.BackgroundColor3 = col
            tr.BorderSizePixel = 0; tr.ZIndex = 1
        end
        return { hl = hl, bb = bb, text = tl, hp = hp, hpBg = hpBg, tr = tr }
    end
    local function syncEsp(cat, wanted, col, showHp, tracers)
        local store = espStore[cat]
        for inst, rec in pairs(store) do
            if not wanted[inst] then
                rec.hl:Destroy(); rec.bb:Destroy()
                if rec.tr then rec.tr:Destroy() end
                store[inst] = nil
            end
        end
        for inst, data in pairs(wanted) do
            local rec = store[inst]
            if not rec then
                rec = buildEsp(inst, col, data.text, tracers)
                store[inst] = rec
            end
            -- FIX: трассеры, включённые на лету
            if tracers and not rec.tr then
                rec.tr = new("Frame", tracerLayer)
                rec.tr.AnchorPoint = Vector2.new(0.5, 0)
                rec.tr.BackgroundColor3 = col
                rec.tr.BorderSizePixel = 0; rec.tr.ZIndex = 1
            elseif not tracers and rec.tr then
                rec.tr:Destroy(); rec.tr = nil
            end
            rec.text.Text = data.text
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
        local small, large, ore, loot, players = {}, {}, {}, {}, {}
        for _, c in ipairs(state.targets) do
            if c.chest then
                if c.cls == "large" and state.toggles.espChestLarge then
                    large[c.part] = { text = string.format("БОЛЬШОЙ [%d]", math.floor(c.dist)) }
                elseif c.cls == "small" and state.toggles.espChestSmall then
                    small[c.part] = { text = string.format("сундук [%d]", math.floor(c.dist)) }
                end
            elseif c.ore then
                if state.toggles.espOre then
                    ore[c.part] = { text = string.format("руда [%d]", math.floor(c.dist)) }
                end
            elseif state.toggles.espLoot and state.rarity[c.rar] then
                loot[c.part] = { text = string.format("Ур.%d [%d]", c.rar, math.floor(c.dist)) }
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
        syncEsp("small", small, CONFIG.Small, false)
        syncEsp("large", large, CONFIG.Large, false)
        syncEsp("ore", ore, CONFIG.Ore, false)
        syncEsp("loot", loot, CONFIG.Accent, false)
        syncEsp("players", players, CONFIG.Player, true, state.toggles.tracers)
    end
    local function clearEsp()
        for cat in pairs(espStore) do
            for _, rec in pairs(espStore[cat]) do
                rec.hl:Destroy(); rec.bb:Destroy()
                if rec.tr then rec.tr:Destroy() end
            end
            espStore[cat] = {}
        end
    end

    local rayParams = RaycastParams.new()
    rayParams.FilterType = FILTER_EXCLUDE
    rayParams.IgnoreWater = true
    local function visible(pos, targetChar)
        local char = player.Character
        local filter = {}
        if char then for _, p in ipairs(char:GetDescendants()) do
            if p:IsA("BasePart") then table.insert(filter, p) end
        end end
        if targetChar then for _, p in ipairs(targetChar:GetDescendants()) do
            if p:IsA("BasePart") then table.insert(filter, p) end
        end end
        rayParams.FilterDescendantsInstances = filter
        local cam = workspace.CurrentCamera
        if not cam then return false end
        return workspace:Raycast(cam.CFrame.Position, pos - cam.CFrame.Position, rayParams) == nil
    end
    local aimTargetRoot
    local function findAimTarget()
        local cam = workspace.CurrentCamera
        if not cam then return nil end
        local vp = cam.ViewportSize
        local center = Vector2.new(vp.X / 2, vp.Y / 2)
        local best, bestScore = nil, math.huge
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= player and p.Character then
                local skip = state.aim.teamCheck and p.Team and player.Team and p.Team == player.Team
                if not skip then
                    local h = p.Character:FindFirstChildOfClass("Humanoid")
                    local hr = p.Character:FindFirstChild("HumanoidRootPart")
                    local head = p.Character:FindFirstChild("Head")
                    if h and hr and head and h.Health > 0 then
                        local pos = (state.aim.part == "head") and head.Position or hr.Position
                        local sp, onScreen = cam:WorldToViewportPoint(pos)
                        if onScreen and sp.Z > 0 then
                            local d = (Vector2.new(sp.X, sp.Y) - center).Magnitude
                            if d <= state.aim.fov and d < bestScore then
                                if not state.aim.wallCheck or visible(pos, p.Character) then
                                    best, bestScore = p, d
                                end
                            end
                        end
                    end
                end
            end
        end
        return best
    end
    local function aimStep(dt)
        if not state.aim.enabled then
            if aimTargetRoot and espStore.players[aimTargetRoot] then
                espStore.players[aimTargetRoot].hl.OutlineColor = CONFIG.Player
            end
            aimTargetRoot = nil
            return
        end
        if state.aim.hold and not state.aim.holding then return end
        local cam = workspace.CurrentCamera
        if not cam then return end
        local tgt = findAimTarget()
        if not tgt or not tgt.Character then aimTargetRoot = nil; return end
        local hr = tgt.Character:FindFirstChild("HumanoidRootPart")
        local head = tgt.Character:FindFirstChild("Head")
        local part = (state.aim.part == "head") and head or hr
        if not part then return end
        local goalPos = part.Position
        if state.aim.predict and hr then goalPos = goalPos + hr.AssemblyLinearVelocity * 0.12 end
        -- FIX: защита от zero-length CFrame
        local delta = goalPos - cam.CFrame.Position
        if delta.Magnitude < 0.05 then return end
        local goal = CFrame.new(cam.CFrame.Position, goalPos)
        cam.CFrame = cam.CFrame:Lerp(goal, math.clamp(state.aim.smooth * dt * 60, 0, 1))
        aimTargetRoot = hr
    end

    local function handle(c)
        local hrp = root()
        if not hrp then return false end
        if dist(c.part.Position, hrp.Position) > state.maxDistance * 1.4 then return false end
        local ok = flyTo(c.part.Position + Vector3.new(0, CONFIG.ArrivalOffset, 0), state.flySpeed)
        if not ok then
            state.stats.fails += 1
            local bl = (state.blacklist[c.part] or 0) + 1
            state.blacklist[c.part] = bl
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
            elseif c.ore then
                state.stats.ores += 1
                task.wait(0.15)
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
                if c.chest then return c end
                if c.ore and state.toggles.farmOre then return c end
                if not c.ore and state.rarity[c.rar] then return c end
            end
        end
        return nil
    end

    local farmToken = 0
    local function stopFarm()
        farmToken += 1
        state.farmActive = false
        cancelFlight()
    end
    local function sellTrip()
        local hrp = root()
        if not hrp then return false end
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

    task.spawn(function()
        while gui.Parent do task.wait(0.22); safe(updateEsp) end
    end)
    task.spawn(function()
        while gui.Parent do
            task.wait(1)
            hudText.Text = string.format("цели %d · сундуки %d · руда %d · лут %d",
                #state.targets, state.stats.chests, state.stats.ores, state.stats.loot)
            hudText.TextColor3 = state.farmActive and CONFIG.Good or CONFIG.Muted
        end
    end)
    track(RunService.RenderStepped:Connect(function(dt)
        local cam = workspace.CurrentCamera
        if cam and state.toggles.espPlayers and state.toggles.tracers then
            local vp = cam.ViewportSize
            local origin = Vector2.new(vp.X / 2, vp.Y)
            for inst, rec in pairs(espStore.players) do
                if rec.tr and rec.tr.Parent then
                    local sp, onScreen = cam:WorldToViewportPoint(inst.Position)
                    if onScreen and sp.Z > 0 then
                        local delta = Vector2.new(sp.X, sp.Y) - origin
                        rec.tr.Visible = true
                        rec.tr.Size = UDim2.fromOffset(1, delta.Magnitude)
                        rec.tr.Position = UDim2.fromOffset(origin.X, origin.Y)
                        rec.tr.Rotation = math.deg(math.atan2(delta.Y, delta.X)) - 90
                    else
                        rec.tr.Visible = false
                    end
                end
            end
        end
        for _, rec in pairs(espStore.players) do
            if rec.hl.Parent then
                rec.hl.OutlineColor = (rec.hl.Adornee == aimTargetRoot) and CONFIG.Bad or CONFIG.Player
            end
        end
        safe(aimStep, dt)
    end))

    -- FIX: VirtualUser — это СЕРВИС, не Instance.new
    local vu
    pcall(function()
        vu = game:GetService("VirtualUser")
    end)
    track(player.Idled:Connect(function()
        if not state.toggles.antiAfk then return end
        if vu then
            if safe(function() vu:CaptureController(); vu:ClickButton2(Vector2.new()) end) then return end
        end
        if type(keypress) == "function" then
            if safe(keypress, 0.08) then return end
        end
        local cam = workspace.CurrentCamera
        if cam then cam.CFrame = cam.CFrame * CFrame.Angles(0, 0.002, 0) end
    end))

    local tabBtns, currentTab = {}, "Обзор"

    showTab = function(name)
        currentTab = name
        for n, b in pairs(tabBtns) do
            b.BackgroundColor3 = (n == currentTab) and CONFIG.Accent or CONFIG.Panel2
        end
        clearBody()

        if name == "Обзор" then
            section("СОСТОЯНИЕ")
            info("Фарм", state.farmActive and "АКТИВЕН" or "выключен", state.farmActive and CONFIG.Good or CONFIG.Muted)
            info("Аимбот", state.aim.enabled and "включён" or "выключен", state.aim.enabled and CONFIG.Accent or CONFIG.Muted)
            info("Собрано", string.format("сундуки %d · руда %d · лут %d",
                state.stats.chests, state.stats.ores, state.stats.loot))
            info("Профиль", string.format("скорость %d · радиус %d · fov %d",
                math.floor(state.flySpeed), math.floor(state.maxDistance), state.aim.fov))

        elseif name == "Фарм" then
            section("АВТОФАРМ")
            rowToggle("Фарм сундуков", "полёт → открытие → сбор", function() return state.toggles.farm end,
                function(v)
                    state.toggles.farm = v
                    if v then startFarm() else stopFarm() end
                end)
            rowToggle("Копать руду", "руда в целях фарма", function() return state.toggles.farmOre end,
                function(v) state.toggles.farmOre = v end)
            rowToggle("Авто-продажа", "магазин каждые 15 сундуков", function() return state.toggles.autoSell end,
                function(v) state.toggles.autoSell = v end)
            section("ФИЛЬТР ЛУТА")
            for _, r in ipairs(RARITY) do
                local f = card(42)
                local dot = new("Frame", f)
                dot.Size = UDim2.fromOffset(10, 10)
                dot.Position = UDim2.new(0, 12, 0.5, -5)
                dot.BackgroundColor3 = RCOLOR[r.level]
                dot.BorderSizePixel = 0
                corner(dot, 5)
                local t = label(f, r.label, 11, CONFIG.Text, Enum.Font.GothamMedium)
                t.Position = UDim2.fromOffset(30, 0); t.Size = UDim2.new(1, -96, 1, 0)
                local b = new("TextButton", f)
                b.Size = UDim2.fromOffset(50, 28)
                b.Position = UDim2.new(1, -62, 0.5, -14)
                b.BackgroundColor3 = state.rarity[r.level] and CONFIG.Good or CONFIG.Panel2
                b.Text = state.rarity[r.level] and "ВКЛ" or "ВЫКЛ"
                b.TextColor3 = CONFIG.Text; b.TextSize = 9; b.Font = Enum.Font.GothamBold
                b.AutoButtonColor = false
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
            button("Лог объектов", function()
                local hrp = root()
                if not hrp then return end
                print("=== [SEKTORA] ЛОГ ===")
                local n = 0
                for _, o in ipairs(workspace:GetDescendants()) do
                    if o:IsA("BasePart") and o.Parent and dist(o.Position, hrp.Position) < 60 then
                        print(string.format("%s | %s | chest=%s | ore=%s | rar=%s | prompt=%s",
                            o.Name, o.ClassName, tostring(isChest(o)), tostring(isOre(o)),
                            tostring(rarityOf(o)), tostring(findPrompt(o) ~= nil)))
                        n += 1
                        if n >= 40 then break end
                    end
                end
            end)
            button("Стоп + сброс", function()
                state.toggles.farm = false
                stopFarm()
                state.cooldowns = {}; state.blacklist = {}
                showTab("Фарм")
            end)

        elseif name == "ESP" then
            section("ОБЪЕКТЫ")
            rowToggle("Маленькие сундуки", "жёлтая подсветка", function() return state.toggles.espChestSmall end,
                function(v) state.toggles.espChestSmall = v end)
            rowToggle("Большие сундуки", "оранжевая подсветка", function() return state.toggles.espChestLarge end,
                function(v) state.toggles.espChestLarge = v end)
            rowToggle("Руда", "зелёная подсветка", function() return state.toggles.espOre end,
                function(v) state.toggles.espOre = v end)
            rowToggle("Лут по редкости", "подсветка по уровню", function() return state.toggles.espLoot end,
                function(v) state.toggles.espLoot = v end)
            section("ИГРОКИ")
            rowToggle("ESP игроков", "ник, дистанция, HP", function() return state.toggles.espPlayers end,
                function(v) state.toggles.espPlayers = v end)
            rowToggle("Трассеры", "линии от низа экрана", function() return state.toggles.tracers end,
                function(v) state.toggles.tracers = v end)
            section("ПРОЧЕЕ")
            rowToggle("HUD", "строка статистики", function() return state.toggles.hud end,
                function(v) state.toggles.hud = v; hud.Visible = v end)

        elseif name == "Аим" then
            section("АИМБОТ")
            rowToggle("Включить", "наведение на игрока", function() return state.aim.enabled end,
                function(v)
                    state.aim.enabled = v
                    fovCircle.Size = UDim2.fromOffset(state.aim.fov * 2, state.aim.fov * 2)
                    fovCircle.Visible = v
                end)
            section("ТОЧКА")
            button((state.aim.part == "head" and "✓ " or "") .. "Голова", function()
                state.aim.part = "head"; saveConfig(); showTab("Аим")
            end)
            button((state.aim.part == "body" and "✓ " or "") .. "Корпус", function()
                state.aim.part = "body"; saveConfig(); showTab("Аим")
            end)
            choice("FOV", {80, 150, 250, 400}, function() return state.aim.fov end, function(v)
                state.aim.fov = v
                fovCircle.Size = UDim2.fromOffset(v * 2, v * 2)
            end)
            choice("ПЛАВНОСТЬ", {0.08, 0.22, 0.45, 1}, function() return state.aim.smooth end,
                function(v) state.aim.smooth = v end)
            section("ПОВЕДЕНИЕ")
            rowToggle("Проверка стен", "не брать за укрытием", function() return state.aim.wallCheck end,
                function(v) state.aim.wallCheck = v end)
            rowToggle("Игнор тимейтов", "не брать союзников", function() return state.aim.teamCheck end,
                function(v) state.aim.teamCheck = v end)
            rowToggle("Предикт", "упреждение по скорости", function() return state.aim.predict end,
                function(v) state.aim.predict = v end)
            rowToggle("Режим удержания", "иначе переключатель", function() return state.aim.hold end,
                function(v) state.aim.hold = v end)
            rowToggle("Кнопка AIM", "мобильное управление", function() return state.toggles.aimButton end,
                function(v) state.toggles.aimButton = v; aimBtn.Visible = v end)

        elseif name == "Сектора" then
            section("СЕКТОРА")
            info("Выбран", CONFIG.Sectors[state.sector] or "—")
            button("Телепорт в сектор", function()
                local s = CONFIG.Sectors[state.sector]
                local hrp = root()
                if not s or not hrp then return end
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
            section("ТЕЛЕПОРТЫ")
            local function tp(list, nm)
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
                        toast(string.format("%s · %.0f", nm, bd), CONFIG.Accent)
                        flyTo(best.Position + Vector3.new(0, CONFIG.ArrivalOffset, 0), state.flySpeed)
                    else toast(nm .. ": не найдено", CONFIG.Warn) end
                end
            end
            button("Магазин", tp(SELL_KW, "Магазин"))
            button("Ближайший сундук", tp(CHEST_KW, "Сундук"))
            button("Ближайшая руда", tp(ORE_KW, "Руда"))
            section("ИГРОКИ")
            for _, p in ipairs(Players:GetPlayers()) do
                if p ~= player then
                    button(p.DisplayName, function()
                        local hr = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
                        if hr then flyTo(hr.Position + Vector3.new(0, 5, 0), state.flySpeed) end
                    end)
                end
            end

        elseif name == "Настройки" then
            choice("СКОРОСТЬ", {14, 26, 45, 80, 140}, function() return math.floor(state.flySpeed) end,
                function(v) state.flySpeed = v end)
            choice("РАДИУС", {150, 300, 400, 700, 1000}, function() return state.maxDistance end,
                function(v) state.maxDistance = v; state.lastScan = 0 end)
            section("ПРОЧЕЕ")
            rowToggle("Анти-AFK", "не кикает за простой", function() return state.toggles.antiAfk end,
                function(v) state.toggles.antiAfk = v end)
            info("Клавиши", "RShift меню · F фарм · E esp · Q аим")
            info("Версия", "v9.1 FIX")
            button("Выгрузить", function() genv.SektoraUnload() end)
        end
    end

    for i, n in ipairs({"Обзор", "Фарм", "ESP", "Аим", "Сектора", "Игрок", "Настройки"}) do
        local b = new("TextButton", nav)
        b.Size = UDim2.fromOffset(84, 32)
        b.BackgroundColor3 = CONFIG.Panel2
        b.Text = n; b.TextColor3 = CONFIG.Text; b.TextSize = 11
        b.Font = Enum.Font.GothamSemibold; b.AutoButtonColor = false
        b.LayoutOrder = i
        corner(b, 8)
        b.Activated:Connect(function() showTab(n) end)
        tabBtns[n] = b
    end

    local function setMin(v)
        state.minimized = v
        body.Visible = not v
        nav.Visible = not v
        hud.Visible = (not v) and state.toggles.hud
        grip.Visible = not v
        toastFrame.Visible = not v
        main.Size = UDim2.fromOffset(384, v and 66 or 540)
        minimize.Text = v and "+" or "—"
    end
    minimize.Activated:Connect(function() setMin(not state.minimized) end)

    local dragging, dragIn, dragStart, dragPos = false, nil, nil, nil
    track(header.InputBegan:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
            dragging = true; dragStart = i.Position; dragPos = main.Position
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
            resizing = true; resizeStart = i.Position; resizeSize = main.AbsoluteSize
            i.Changed:Connect(function()
                if i.UserInputState == Enum.UserInputState.End then resizing = false end
            end)
        end
    end))
    track(UserInputService.InputChanged:Connect(function(i)
        if resizing and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
            local d = i.Position - resizeStart
            main.Size = UDim2.fromOffset(
                math.clamp(resizeSize.X + d.X / us.Scale, 310, 600),
                math.clamp(resizeSize.Y + d.Y / us.Scale, 350, 820)
            )
        end
    end))

    aimBtn.InputBegan:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
            state.aim.holding = true
            aimBtn.BackgroundColor3 = CONFIG.Accent
        end
    end)
    aimBtn.InputEnded:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
            state.aim.holding = false
            aimBtn.BackgroundColor3 = CONFIG.Panel
        end
    end)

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
        elseif i.KeyCode == CONFIG.KeyAim then
            state.aim.holding = true
        end
    end))
    track(UserInputService.InputEnded:Connect(function(i)
        if i.KeyCode == CONFIG.KeyAim then state.aim.holding = false end
    end))

    genv.SektoraUnload = function()
        state.farmActive = false
        farmToken += 1
        cancelFlight()
        clearEsp()
        saveConfig()
        for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
        conns = {}
        if gui then gui:Destroy() end
        genv.SektoraUnload = nil
        print("[SEKTORA] выгружен")
    end

    hud.Visible = state.toggles.hud
    fovCircle.Size = UDim2.fromOffset(state.aim.fov * 2, state.aim.fov * 2)
    gui.Parent = playerGui
    showTab("Обзор")
end

local ok, err = xpcall(build, function(e) return tostring(e) .. "\n" .. debug.traceback() end)

if ok then
    print("[SEKTORA] v9.1 FIX запущен · RShift меню · F фарм · E esp · Q аим")
else
    warn("[SEKTORA] ОШИБКА: " .. err)
    local fg = new("ScreenGui", playerGui)
    fg.Name = "SektoraError"
    fg.ResetOnSpawn = false
    fg.DisplayOrder = 1000
    local f = new("Frame", fg)
    f.Size = UDim2.new(0.9, 0, 0.55, 0)
    f.Position = UDim2.fromScale(0.05, 0.22)
    f.BackgroundColor3 = Color3.fromRGB(18, 18, 22)
    local c = new("UICorner", f); c.CornerRadius = UDim.new(0, 10)
    local l = new("TextLabel", f)
    l.Size = UDim2.new(1, -20, 1, -20)
    l.Position = UDim2.fromOffset(10, 10)
    l.BackgroundTransparency = 1
    l.TextColor3 = Color3.fromRGB(255, 120, 120)
    l.TextSize = 11
    l.Font = Enum.Font.Code
    l.TextXAlignment = Enum.TextXAlignment.Left
    l.TextYAlignment = Enum.TextYAlignment.Top
    l.TextWrapped = true
    l.Text = "SEKTORA CRASH\n\n" .. err
end
