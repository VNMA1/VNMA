--[[ СТЕНЫ v12.1 — VNMA_OFFICIAL ]]
-- Меню всегда поверх инвентаря и других GUI (DisplayOrder = MAX + watchdog).
-- Аимбот без плавности. ESP: руды (выбор), сундуки (малые/большие/сейфы/железные), игроки (бокс/HP/ник/дист/трейсер).
-- Друзья: авто-добавление, ручное добавление/удаление, зелёный ESP.

local genv = (typeof(getgenv) == "function" and getgenv()) or _G
if genv.StenyUnload then pcall(genv.StenyUnload) end

local Players           = game:GetService("Players")
local UserInputService  = game:GetService("UserInputService")
local RunService        = game:GetService("RunService")
local CollectionService = game:GetService("CollectionService")
local HttpService       = game:GetService("HttpService")

local player    = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local okFT, ft = pcall(function() return Enum.RaycastFilterType.Exclude end)
local FILTER_EXCLUDE = okFT and ft or Enum.RaycastFilterType.Blacklist

local MAX_DISPLAY = 2147483647

local function new(class, parent)
    local ok, inst = pcall(Instance.new, class)
    if not ok or not inst then error("Instance.new failed: " .. tostring(class)) end
    if parent then inst.Parent = parent end
    return inst
end

task.wait(0.2)

-- ==================== КОНФИГ ====================
local CONFIG = {
    Title = "СТЕНЫ", Subtitle = "v12.1 · VNMA",
    Accent = Color3.fromRGB(71, 151, 255),
    Bg = Color3.fromRGB(11, 14, 20),
    Panel = Color3.fromRGB(20, 25, 34),
    Panel2 = Color3.fromRGB(29, 36, 50),
    Panel3 = Color3.fromRGB(38, 46, 63),
    Text = Color3.fromRGB(238, 243, 250),
    Muted = Color3.fromRGB(134, 147, 167),
    Good = Color3.fromRGB(77, 201, 139),
    Warn = Color3.fromRGB(255, 190, 80),
    Bad = Color3.fromRGB(232, 92, 92),
    Player = Color3.fromRGB(90, 220, 255),
    Friend = Color3.fromRGB(60, 255, 100),
    Small = Color3.fromRGB(255, 214, 90),
    Large = Color3.fromRGB(255, 118, 60),
    Safe = Color3.fromRGB(180, 120, 255),
    Iron = Color3.fromRGB(160, 170, 185),
    Ore = Color3.fromRGB(140, 255, 190),
    Tree = Color3.fromRGB(120, 210, 130),
    FlySpeed = 26, MaxDistance = 400, ScanInterval = 0.45,
    ResourceCooldown = 1.2,
    ArrivalOffset = 2.2, MineArrival = 1.6,
    LargeChestSize = 7, BezierLift = 0.3, BezierMaxLift = 35,
    KeyMenu = Enum.KeyCode.RightShift, KeyEsp = Enum.KeyCode.E,
    KeyAim = Enum.KeyCode.Q, KeyHit = Enum.KeyCode.R,
    Walls = {"N", "S", "E", "W"}, File = "steny_v12.json",
    TG = "VNMA_OFFICIAL",
}

local ORE_TYPES = {
    { id = "iron",    label = "Железо",    kw = {"iron", "желез"} },
    { id = "gold",    label = "Золото",    kw = {"gold", "золот"} },
    { id = "diamond", label = "Алмаз",     kw = {"diamond", "алмаз"} },
    { id = "titanium",label = "Титан",     kw = {"titanium", "титан"} },
    { id = "coal",    label = "Уголь",     kw = {"coal", "уголь"} },
    { id = "copper",  label = "Медь",      kw = {"copper", "медь"} },
    { id = "sulfur",  label = "Сера",      kw = {"sulfur", "сер"} },
    { id = "crystal", label = "Кристалл",  kw = {"crystal", "кристалл"} },
    { id = "gem",     label = "Самоцвет",  kw = {"gem", "самоцвет"} },
    { id = "stone",   label = "Камень",    kw = {"stone", "камень", "rock", "скала"} },
}

local RARITY = {
    { level = 0, label = "Ур.0 · Обычный",     kw = {"common","обычн","normal","wood","дерев"} },
    { level = 1, label = "Ур.1 · Необычный",   kw = {"uncommon","необычн","stone","камен"} },
    { level = 2, label = "Ур.2 · Редкий",      kw = {"rare","редк","copper","медь","iron","желез"} },
    { level = 3, label = "Ур.3 · Эпический",   kw = {"epic","эпич","gold","золот","sulfur","сер"} },
    { level = 4, label = "Ур.4 · Легендарный", kw = {"legendary","легенд","diamond","алмаз"} },
    { level = 5, label = "Ур.5 · Мифический",  kw = {"mythic","мифич","myth"} },
}

local CHEST_KW = {"chest","сундук","barrel","бочка","crate","ящик","case","locker","supply","drop","box","короб"}
local SAFE_KW  = {"safe","сейф","vault","хранилище"}
local IRON_KW  = {"iron","желез","metal","сталь","steel"}
local ORE_KW   = {"ore","руд","mineral","минерал","crystal","кристалл","gem","самоцвет","vein","жила",
                  "titanium","титан","iron","желез","gold","золот","diamond","алмаз","coal","уголь","stone","камень","rock","скала"}
local TREE_KW  = {"tree","дерев","wood","log","trunk","ствол","branch","ветк","pine","oak","birch","сосн","дуб","берёз",
                  "timber","heartwood","deadwood","great wood","лес"}
local LOOT_KW  = {"loot","лут","drop","дроп","pickup","bag","мешок"}
local SELL_KW  = {"sell","прода","shop","магазин","trader","торгов","market","workbench","верстак"}
local TOOL_KW  = {"pick","axe","кирк","топор","молот","hammer","drill","бур","saw","пила",
                  "pickaxe","shovel","лопат","knife","sword","sniper","gun","weapon"}
local WALL_KW  = {"wall","стена","стены","barrier","преграда"}

local state = {
    toggles = {
        espChestSmall = true, espChestLarge = true, espSafe = true, espIronChest = true,
        espOre = true, espTree = true, espLoot = false,
        espPlayers = false,
        espPlayerBox = true, espPlayerHP = true, espPlayerName = true,
        espPlayerDist = true, espPlayerTracer = false,
        hud = true, antiAfk = true,
        aimButton = true, hitButton = true,
    },
    rarity = {}, oreEnabled = {},
    flySpeed = CONFIG.FlySpeed, maxDistance = CONFIG.MaxDistance,
    wall = 1, minimized = false,
    targets = {}, cooldowns = {}, blacklist = {}, lastScan = 0,
    stats = { chests = 0, loot = 0, ores = 0, trees = 0 },
    hitTarget = nil, hitBusy = false,
    aim = { enabled = false, fov = 150, part = "head",
            wallCheck = true, teamCheck = false, friendCheck = true,
            predict = true, hold = false, holding = false },
}
for _, r in ipairs(RARITY) do state.rarity[r.level] = (r.level >= 2) end
for _, ore in ipairs(ORE_TYPES) do state.oreEnabled[ore.id] = true end

-- ==================== ДРУЗЬЯ ====================
local Friends = {}
local function isFriend(plr) return plr and Friends[plr.UserId] == true end

local function addFriend(plr, silent)
    if not plr or Friends[plr.UserId] then return end
    Friends[plr.UserId] = true
    if not silent then print("[СТЕНЫ] + друг: " .. plr.Name) end
end

local function removeFriend(plr)
    if not plr or not Friends[plr.UserId] then return end
    Friends[plr.UserId] = nil
    print("[СТЕНЫ] - друг: " .. plr.Name)
end

local function toggleFriend(plr)
    if isFriend(plr) then removeFriend(plr) else addFriend(plr) end
end

local function clearFriends()
    Friends = {}
    print("[СТЕНЫ] список друзей очищен")
end

local function tryAutoAddFriend(plr)
    if plr == player then return end
    task.spawn(function()
        local ok, isFr = pcall(function() return player:IsFriendsWith(plr.UserId) end)
        if ok and isFr then addFriend(plr, true) end
    end)
end

for _, plr in ipairs(Players:GetPlayers()) do tryAutoAddFriend(plr) end
Players.PlayerAdded:Connect(tryAutoAddFriend)

-- ==================== УТИЛИТЫ ====================
local conns = {}
local function track(c) table.insert(conns, c); return c end
local function safe(fn, ...)
    local ok, res = pcall(fn, ...)
    if not ok then warn("[СТЕНЫ] " .. tostring(res)) end
    return ok, res
end

local function saveConfig()
    if type(writefile) ~= "function" then return end
    safe(function()
        writefile(CONFIG.File, HttpService:JSONEncode({
            flySpeed = state.flySpeed, maxDistance = state.maxDistance,
            rarity = state.rarity, oreEnabled = state.oreEnabled,
            toggles = state.toggles, wall = state.wall, aim = state.aim,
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
        state.wall = tonumber(d.wall) or state.wall
        if type(d.rarity) == "table" then
            for k, v in pairs(d.rarity) do state.rarity[tonumber(k)] = v and true or false end
        end
        if type(d.oreEnabled) == "table" then
            for id, v in pairs(d.oreEnabled) do
                if state.oreEnabled[id] ~= nil then state.oreEnabled[id] = v and true or false end
            end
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

local function kw(text, list)
    local l = tostring(text):lower()
    for _, k in ipairs(list) do
        if l:find(k, 1, true) then return true end
    end
    return false
end

local function root()
    local c = player.Character
    return c and c:FindFirstChild("HumanoidRootPart"), c
end
local function dist(a, b) return (a - b).Magnitude end

local has_mousemoverel = type(mousemoverel) == "function"
local has_fireprompt    = type(fireproximityprompt) == "function"
local has_fireclick     = type(fireclickdetector) == "function"
local has_firesignal    = type(firesignal) == "function"
local has_openurl       = type(openurl) == "function"
local has_setclipboard  = type(setclipboard) == "function"
local HAS_DRAWING       = (typeof(Drawing) == "table")

local function newDrawing(class, props)
    if not HAS_DRAWING then return nil end
    local ok, obj = pcall(Drawing.new, class)
    if not ok or not obj then return nil end
    for k, v in pairs(props or {}) do pcall(function() obj[k] = v end) end
    return obj
end
local function destroyDrawing(obj) if obj then pcall(function() obj:Remove() end) end end

-- ==================== BUILD ====================
local gui, main, body, navScroll, hud, hudText, fovCircle, aimBtn, hitBtn, espStore, showTab
local tabBtns = {}

local function build()
    local old = playerGui:FindFirstChild("StenyRedesigned")
    if old then old:Destroy() end

    gui = new("ScreenGui")
    gui.Name = "StenyRedesigned"
    gui.ResetOnSpawn = false
    gui.IgnoreGuiInset = true
    gui.DisplayOrder = MAX_DISPLAY
    gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

    local function enforceTopLayer()
        if gui and gui.Parent and gui.DisplayOrder ~= MAX_DISPLAY then
            pcall(function() gui.DisplayOrder = MAX_DISPLAY end)
        end
    end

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
    aimBtn.Position = UDim2.new(1, -86, 1, -190)
    aimBtn.BackgroundColor3 = CONFIG.Panel
    aimBtn.BackgroundTransparency = 0.15
    aimBtn.Text = "AIM"
    aimBtn.TextColor3 = CONFIG.Text
    aimBtn.TextSize = 13
    aimBtn.Font = Enum.Font.GothamBold
    aimBtn.AutoButtonColor = false
    aimBtn.ZIndex = 20
    aimBtn.Visible = state.toggles.aimButton
    corner(aimBtn, 34)
    stroke(aimBtn, CONFIG.Accent, 0.4)

    hitBtn = new("TextButton", gui)
    hitBtn.Size = UDim2.fromOffset(72, 72)
    hitBtn.Position = UDim2.new(1, -88, 1, -272)
    hitBtn.BackgroundColor3 = Color3.fromRGB(34, 44, 60)
    hitBtn.BackgroundTransparency = 0.12
    hitBtn.Text = "УДАР"
    hitBtn.TextColor3 = CONFIG.Ore
    hitBtn.TextSize = 13
    hitBtn.Font = Enum.Font.GothamBold
    hitBtn.AutoButtonColor = false
    hitBtn.ZIndex = 20
    hitBtn.Visible = state.toggles.hitButton
    corner(hitBtn, 36)
    stroke(hitBtn, CONFIG.Ore, 0.4)

    main = new("Frame", gui)
    main.AnchorPoint = Vector2.new(0.5, 0.5)
    main.Position = UDim2.fromScale(0.5, 0.5)
    main.Size = UDim2.fromOffset(480, 600)
    main.BackgroundColor3 = CONFIG.Bg
    main.BorderSizePixel = 0
    main.ZIndex = 10
    corner(main, 16)
    stroke(main, Color3.fromRGB(56, 83, 119), 0.2)

    local us = new("UIScale", main)
    local function rescale()
        local cam = workspace.CurrentCamera
        if not cam then return end
        local v = cam.ViewportSize
        us.Scale = math.clamp(math.min(v.X / 520, v.Y / 660), 0.62, 1)
    end
    rescale()
    if workspace.CurrentCamera then
        track(workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(rescale))
    end

    local header = new("Frame", main)
    header.Size = UDim2.new(1, 0, 0, 64)
    header.BackgroundColor3 = CONFIG.Panel
    header.BorderSizePixel = 0
    corner(header, 16)

    local acc = new("Frame", header)
    acc.Size = UDim2.new(1, 0, 0, 3)
    acc.BackgroundColor3 = CONFIG.Accent
    acc.BorderSizePixel = 0

    local brand = label(header, CONFIG.Title, 20, CONFIG.Text, Enum.Font.GothamBold)
    brand.Position = UDim2.fromOffset(18, 8)
    brand.Size = UDim2.new(1, -100, 0, 24)

    local subtitle = label(header, CONFIG.Subtitle, 9, CONFIG.Muted, Enum.Font.GothamMedium)
    subtitle.Position = UDim2.fromOffset(19, 34)
    subtitle.Size = UDim2.new(1, -100, 0, 14)

    local minimize = new("TextButton", header)
    minimize.Size = UDim2.fromOffset(36, 32)
    minimize.Position = UDim2.new(1, -48, 0, 14)
    minimize.BackgroundColor3 = CONFIG.Panel2
    minimize.Text = "—"
    minimize.TextColor3 = CONFIG.Text
    minimize.TextSize = 18
    minimize.Font = Enum.Font.GothamBold
    minimize.AutoButtonColor = false
    corner(minimize, 8)

    hud = new("Frame", main)
    hud.Size = UDim2.new(1, 0, 0, 22)
    hud.Position = UDim2.new(0, 0, 0, 68)
    hud.BackgroundTransparency = 1
    hudText = label(hud, "", 9, CONFIG.Muted, Enum.Font.GothamMedium)
    hudText.Size = UDim2.new(1, -24, 1, 0)
    hudText.Position = UDim2.fromOffset(12, 0)

    navScroll = new("ScrollingFrame", main)
    navScroll.Position = UDim2.fromOffset(10, 94)
    navScroll.Size = UDim2.new(1, -20, 0, 38)
    navScroll.BackgroundColor3 = CONFIG.Panel
    navScroll.BorderSizePixel = 0
    navScroll.ScrollBarThickness = 2
    navScroll.ScrollBarImageColor3 = CONFIG.Accent
    navScroll.ScrollingDirection = Enum.ScrollingDirection.X
    navScroll.AutomaticCanvasSize = Enum.AutomaticSize.X
    navScroll.CanvasSize = UDim2.fromOffset(700, 0)
    corner(navScroll, 10)

    local nl = new("UIListLayout", navScroll)
    nl.FillDirection = Enum.FillDirection.Horizontal
    nl.Padding = UDim.new(0, 6)
    nl.VerticalAlignment = Enum.VerticalAlignment.Center
    local npad = new("UIPadding", navScroll)
    npad.PaddingLeft = UDim.new(0, 6)
    npad.PaddingRight = UDim.new(0, 6)
    track(nl:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
        navScroll.CanvasSize = UDim2.fromOffset(nl.AbsoluteContentSize.X + 16, 0)
    end))

    body = new("ScrollingFrame", main)
    body.Position = UDim2.fromOffset(12, 138)
    body.Size = UDim2.new(1, -24, 1, -152)
    body.BackgroundTransparency = 1
    body.BorderSizePixel = 0
    body.ScrollBarThickness = 3
    body.ScrollBarImageColor3 = CONFIG.Accent
    body.AutomaticCanvasSize = Enum.AutomaticSize.Y
    body.CanvasSize = UDim2.fromOffset(0, 700)

    local bl = new("UIListLayout", body)
    bl.Padding = UDim.new(0, 6)
    track(bl:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
        body.CanvasSize = UDim2.fromOffset(0, bl.AbsoluteContentSize.Y + 16)
    end))

    local function clearBody()
        for _, c in ipairs(body:GetChildren()) do
            if c ~= bl then c:Destroy() end
        end
    end

    local toastFrame = new("Frame", main)
    toastFrame.Size = UDim2.new(1, -24, 0, 28)
    toastFrame.Position = UDim2.new(0, 12, 1, -36)
    toastFrame.BackgroundColor3 = CONFIG.Panel2
    toastFrame.BackgroundTransparency = 1
    corner(toastFrame, 8)
    local toastLabel = label(toastFrame, "", 10, CONFIG.Text, Enum.Font.GothamMedium)
    toastLabel.Size = UDim2.new(1, -16, 1, 0)
    toastLabel.Position = UDim2.fromOffset(8, 0)
    toastLabel.TextXAlignment = Enum.TextXAlignment.Center

    local toastToken = 0
    local function toast(text, col)
        toastToken += 1
        local my = toastToken
        toastFrame.BackgroundTransparency = 0.08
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
        local l = label(body, t, 10, CONFIG.Muted, Enum.Font.GothamBold)
        l.Size = UDim2.new(1, -4, 0, 20)
    end
    local function card(h)
        local f = new("Frame", body)
        f.Size = UDim2.new(1, -4, 0, h or 48)
        f.BackgroundColor3 = CONFIG.Panel
        f.BorderSizePixel = 0
        corner(f, 10)
        return f
    end
    local function info(title, detail, col)
        local f = card(58)
        local t = label(f, title, 12, col or CONFIG.Text, Enum.Font.GothamSemibold)
        t.Position = UDim2.fromOffset(12, 7)
        local d = label(f, detail, 9, CONFIG.Muted)
        d.Position = UDim2.fromOffset(12, 28)
        d.Size = UDim2.new(1, -24, 0, 18)
    end
    local function rowToggle(title, detail, get, set)
        local f = card(54)
        local t = label(f, title, 12, CONFIG.Text, Enum.Font.GothamSemibold)
        t.Position = UDim2.fromOffset(12, 6); t.Size = UDim2.new(1, -84, 0, 18)
        local d = label(f, detail or "", 8, CONFIG.Muted)
        d.Position = UDim2.fromOffset(12, 27); d.Size = UDim2.new(1, -84, 0, 16)
        local b = new("TextButton", f)
        b.Size = UDim2.fromOffset(52, 28)
        b.Position = UDim2.new(1, -64, 0.5, -14)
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
        b.Size = UDim2.new(1, -4, 0, 40)
        b.BackgroundColor3 = col or CONFIG.Panel2
        b.Text = text; b.TextColor3 = CONFIG.Text; b.TextSize = 11
        b.Font = Enum.Font.GothamSemibold; b.AutoButtonColor = false
        corner(b, 10); stroke(b, CONFIG.Panel3, 0.3)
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
        lay.Padding = UDim.new(0, 5)
        lay.VerticalAlignment = Enum.VerticalAlignment.Center
        local pad = new("UIPadding", f)
        pad.PaddingLeft = UDim.new(0, 8); pad.PaddingTop = UDim.new(0, 6)
        for _, v in ipairs(values) do
            local b = new("TextButton", f)
            b.Size = UDim2.fromOffset(54, 26)
            b.BackgroundColor3 = (get() == v) and CONFIG.Accent or CONFIG.Panel2
            b.Text = tostring(v); b.TextColor3 = CONFIG.Text; b.TextSize = 9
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

    -- КЛАССИФИКАЦИЯ
    local function chainName(o)
        local t = tostring(o.Name)
        local p = o.Parent
        local depth = 0
        while p and p ~= workspace and depth < 2 do
            t = t .. " " .. tostring(p.Name)
            p = p.Parent; depth += 1
        end
        return t
    end

    local function hasTagChain(o, tags)
        local node, depth = o, 0
        while node and node ~= workspace and depth < 3 do
            for _, tag in ipairs(tags) do
                if CollectionService:HasTag(node, tag) then return true end
            end
            node = node.Parent; depth += 1
        end
        return false
    end

    local function isChest(o)
        return kw(chainName(o), CHEST_KW) or hasTagChain(o, {"Chest","Container","Crate","LootChest"})
    end
    local function isSafe(o)
        return kw(chainName(o), SAFE_KW) or hasTagChain(o, {"Safe","Vault"})
    end
    local function isIronChest(o)
        local name = chainName(o)
        return kw(name, IRON_KW) and (kw(name, {"box","crate","ящик","короб"}) or isChest(o))
    end
    local function isOre(o)
        return kw(chainName(o), ORE_KW) or hasTagChain(o, {"Ore","Mineral","Rock"})
    end
    local function isTree(o)
        return kw(chainName(o), TREE_KW) or hasTagChain(o, {"Tree","Wood","ResourceTree"})
    end

    local function oreType(o)
        local name = chainName(o):lower()
        for _, ore in ipairs(ORE_TYPES) do
            for _, k in ipairs(ore.kw) do
                if name:find(k, 1, true) then return ore.id end
            end
        end
        return nil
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
        local n = chainName(o):lower()
        for _, r in ipairs(RARITY) do
            for _, kk in ipairs(r.kw) do if n:find(kk, 1, true) then return r.level end end
        end
        local m = n:match("lvl%s*(%d)") or n:match("level%s*(%d)") or n:match("tier%s*(%d)")
        return m and tonumber(m) or nil
    end

    local function chestClass(partOrModel)
        local size = Vector3.new(2, 2, 2)
        if partOrModel:IsA("Model") then
            local ok, _, sz = pcall(function() return partOrModel:GetBoundingBox() end)
            if ok and sz then size = sz end
        elseif partOrModel:IsA("BasePart") then
            local model = partOrModel:FindFirstAncestorOfClass("Model")
            local ok, _, sz = pcall(function() return (model or partOrModel):GetBoundingBox() end)
            if ok and sz then size = sz else size = partOrModel.Size end
        end
        return (math.max(size.X, size.Y, size.Z) >= CONFIG.LargeChestSize) and "large" or "small"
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

    -- ПОИСК ЦЕЛЕЙ
    local overlapParams = OverlapParams.new()
    overlapParams.FilterType = FILTER_EXCLUDE
    overlapParams.MaxParts = 600

    local function refreshTargets(force)
        local now = os.clock()
        if not force and now - state.lastScan < CONFIG.ScanInterval then return end
        state.lastScan = now
        local hrp, char = root()
        if not hrp then return end
        local origin, limit = hrp.Position, state.maxDistance

        local exclude = {}
        if char then
            for _, d in ipairs(char:GetDescendants()) do
                if d:IsA("BasePart") then exclude[d] = true end
            end
        end
        overlapParams.FilterDescendantsInstances = char and {char} or {}

        local ok, parts = pcall(function()
            return workspace:GetPartBoundsInRadius(origin, limit, overlapParams)
        end)
        if not ok or not parts then return end

        local seenGroup = {}
        local list = {}

        for _, part in ipairs(parts) do
            if part and part.Parent and not exclude[part] then
                local model = part:FindFirstAncestorOfClass("Model")
                if not (model and model:FindFirstChildOfClass("Humanoid")) then
                    local chest = isChest(part)
                    local safe = (not chest) and isSafe(part)
                    local iron = (not chest and not safe) and isIronChest(part)
                    local ore = (not chest and not safe and not iron) and isOre(part)
                    local tree = (not chest and not safe and not iron and not ore) and isTree(part)
                    local rar = (not chest and not safe and not iron and not ore and not tree) and rarityOf(part) or nil
                    local oid = ore and oreType(part) or nil

                    if chest or safe or iron or ore or tree or rar then
                        local groupKey = model and model or part
                        local validGroup = true
                        if model and model:IsA("Model") then
                            local okb, _, sz = pcall(function() return model:GetBoundingBox() end)
                            if okb and sz and math.max(sz.X, sz.Y, sz.Z) > 90 then
                                validGroup = false
                            end
                        end
                        local key = validGroup and groupKey or part
                        if not seenGroup[key] then
                            seenGroup[key] = true
                            local pos = part.Position
                            if model and model.PrimaryPart then
                                pos = model.PrimaryPart.Position
                            end
                            local d = dist(pos, origin)
                            if d <= limit then
                                table.insert(list, {
                                    part = part,
                                    model = validGroup and model or nil,
                                    adornee = validGroup and (model or part) or part,
                                    chest = chest, safe = safe, iron = iron,
                                    ore = ore, tree = tree,
                                    oreId = oid,
                                    rar = rar or 0,
                                    cls = chest and chestClass(validGroup and model or part) or nil,
                                    dist = d,
                                })
                            end
                        end
                    end
                end
            end
        end

        table.sort(list, function(a, b)
            if a.chest ~= b.chest then return a.chest end
            if a.chest and a.cls ~= b.cls then return a.cls == "large" end
            if a.safe ~= b.safe then return a.safe end
            if a.iron ~= b.iron then return a.iron end
            if a.ore ~= b.ore then return a.ore end
            if a.tree ~= b.tree then return a.tree end
            if a.rar ~= b.rar then return a.rar > b.rar end
            return a.dist < b.dist
        end)

        local out = {}
        for i = 1, math.min(#list, 90) do out[i] = list[i] end
        state.targets = out

        for part in pairs(state.blacklist) do if not part.Parent then state.blacklist[part] = nil end end
        for part in pairs(state.cooldowns) do if not part.Parent then state.cooldowns[part] = nil end end
    end

    -- ПОЛЁТ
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
        if flyConn then pcall(function() flyConn:Disconnect() end); flyConn = nil end
        restoreRig()
    end
    local function flyTo(targetPos, speed)
        local hrp, char = root()
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        if not hrp or not hum then return false end
        if flyConn then pcall(function() flyConn:Disconnect() end); flyConn = nil end
        flyToken += 1
        local token = flyToken
        flying = true
        local start = hrp.Position
        local d = dist(targetPos, start)
        if d < 2.2 then flying = false; return true end
        local lift = math.min(d * CONFIG.BezierLift, CONFIG.BezierMaxLift)
        local ctrl = start:Lerp(targetPos, 0.5) + Vector3.new(0, lift, 0)
        local dur = math.max(d / math.max(speed or state.flySpeed, 1), 0.1)
        hrp.Anchored = true; hrp.CanCollide = false
        hum.PlatformStand = true
        for _, p in ipairs(char:GetDescendants()) do
            if p:IsA("BasePart") and p.Name ~= "HumanoidRootPart" then p.CanCollide = false end
        end
        local t, prog, stuckAt, arrived = 0, 0, 0, false
        flyConn = RunService.Heartbeat:Connect(function(dt)
            if token ~= flyToken then
                pcall(function() flyConn:Disconnect() end); flyConn = nil
                return
            end
            local r = root()
            if not r then return end
            t += dt
            local a = math.clamp(t / dur, 0, 1)
            local e = a < 0.5 and (4 * a * a * a) or (1 - ((-2 * a + 2) ^ 3) / 2)
            local u = 1 - e
            r.CFrame = CFrame.new((u * u) * start + (2 * u * e) * ctrl + (e * e) * targetPos)
            if e > prog + 0.002 then prog = e; stuckAt = t
            elseif t - stuckAt > 0.6 and a < 1 then
                r.CFrame = CFrame.new(targetPos)
                arrived, flying = true, false
                if flyConn then pcall(function() flyConn:Disconnect() end); flyConn = nil end
                return
            end
            if a >= 1 then
                arrived, flying = true, false
                if flyConn then pcall(function() flyConn:Disconnect() end); flyConn = nil end
            end
        end)
        local timeout = os.clock() + dur + 1.5
        while flying and token == flyToken and os.clock() < timeout do task.wait() end
        if flying and token == flyToken then
            flying = false
            if flyConn then pcall(function() flyConn:Disconnect() end); flyConn = nil end
        end
        if token == flyToken then restoreRig() end
        return arrived
    end

    -- ВЗАИМОДЕЙСТВИЕ
    local function holdPrompt(p)
        if not p or not p.Enabled then return false end
        if has_fireprompt then
            local ok = pcall(fireproximityprompt, p)
            if ok then return true end
        end
        return (pcall(function()
            p:InputHoldBegin()
            task.wait(math.clamp(p.HoldDuration or 0.05, 0.05, 0.35))
            p:InputHoldEnd()
        end))
    end

    local function findTool()
        local char = player.Character
        local bp = player:FindFirstChild("Backpack")
        if char then
            for _, t in ipairs(char:GetChildren()) do
                if t:IsA("Tool") and kw(t.Name, TOOL_KW) then return t end
            end
        end
        if bp then
            for _, t in ipairs(bp:GetChildren()) do
                if t:IsA("Tool") and kw(t.Name, TOOL_KW) then return t end
            end
        end
        if char then
            for _, t in ipairs(char:GetChildren()) do
                if t:IsA("Tool") then return t end
            end
        end
        if bp then
            for _, t in ipairs(bp:GetChildren()) do
                if t:IsA("Tool") then return t end
            end
        end
        return nil
    end

    local nativeHitBtns = {}
    local lastBtnScan = 0
    local function scanNativeHitButtons()
        if os.clock() - lastBtnScan < 1.5 then return end
        lastBtnScan = os.clock()
        nativeHitBtns = {}
        for _, o in ipairs(playerGui:GetDescendants()) do
            if o:IsA("GuiButton") and o.Visible then
                local txt = tostring(o.Text or ""):lower()
                if txt:find("удар", 1, true) or txt:find("hit", 1, true)
                    or txt:find("атак", 1, true) or txt:find("attack", 1, true)
                    or txt:find("копать", 1, true) or txt:find("mine", 1, true)
                    or txt:find("руб", 1, true) or txt:find("chop", 1, true) then
                    table.insert(nativeHitBtns, o)
                end
            end
        end
    end

    local function fireNativeHit()
        scanNativeHitButtons()
        if not has_firesignal then return false end
        local fired = false
        for _, btn in ipairs(nativeHitBtns) do
            if btn and btn.Parent then
                pcall(firesignal, btn.Activated)
                pcall(firesignal, btn.MouseButton1Click)
                pcall(firesignal, btn.MouseButton1Down)
                pcall(firesignal, btn.MouseButton1Up)
                fired = true
            end
        end
        return fired
    end

    local function faceTarget(pos)
        local hrp, char = root()
        if not hrp then return end
        local cam = workspace.CurrentCamera
        if cam then
            local camPos = cam.CFrame.Position
            if (pos - camPos).Magnitude > 0.1 then
                cam.CFrame = CFrame.lookAt(camPos, pos)
            end
        end
        local flat = Vector3.new(pos.X, hrp.Position.Y, pos.Z)
        if (flat - hrp.Position).Magnitude > 0.1 then
            hrp.CFrame = CFrame.lookAt(hrp.Position, flat)
        end
    end

    local function toolHit(targetRec, holdDuration)
        if not targetRec or not targetRec.part or not targetRec.part.Parent then return false end
        local targetPos = targetRec.model and targetRec.model.PrimaryPart
            and targetRec.model.PrimaryPart.Position or targetRec.part.Position

        local hrp, char = root()
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        if not hrp or not hum then return false end

        local d = dist(targetPos, hrp.Position)
        if d > 6.5 then
            flyTo(targetPos + Vector3.new(0, CONFIG.MineArrival, 0), state.flySpeed)
            hrp, char = root()
            hum = char and char:FindFirstChildOfClass("Humanoid")
        end

        faceTarget(targetPos)
        task.wait(0.08)

        local didSomething = false

        local prompt = findPrompt(targetRec.part)
        if prompt and prompt.Enabled then
            if holdPrompt(prompt) then didSomething = true end
        end

        local cd = targetRec.part:FindFirstChildOfClass("ClickDetector")
        if cd and has_fireclick then
            pcall(fireclickdetector, cd)
            didSomething = true
        end

        local tool = findTool()
        if tool and hum then
            if tool.Parent ~= char then
                pcall(function() hum:EquipTool(tool) end)
                task.wait(0.14)
                faceTarget(targetPos)
            end
            for _ = 1, 4 do
                pcall(function() tool:Activate() end)
                task.wait(0.11)
            end
            didSomething = true
        end

        if fireNativeHit() then
            didSomething = true
        end

        return didSomething
    end

    local function doHit()
        if state.hitBusy then return end
        state.hitBusy = true
        local ok, err = pcall(function()
            local hrp = root()
            if not hrp then return end

            local rec = nil
            if state.hitTarget and state.hitTarget.Parent then
                local d = dist(state.hitTarget.Position, hrp.Position)
                if d < 45 then
                    local chest = isChest(state.hitTarget)
                    local safe = (not chest) and isSafe(state.hitTarget)
                    local iron = (not chest and not safe) and isIronChest(state.hitTarget)
                    local ore = (not chest and not safe and not iron) and isOre(state.hitTarget)
                    local tree = (not chest and not safe and not iron and not ore) and isTree(state.hitTarget)
                    local model = state.hitTarget:FindFirstAncestorOfClass("Model")
                    rec = {
                        part = state.hitTarget,
                        model = model,
                        adornee = model or state.hitTarget,
                        chest = chest, safe = safe, iron = iron,
                        ore = ore, tree = tree,
                        oreId = ore and oreType(state.hitTarget) or nil,
                        rar = rarityOf(state.hitTarget) or 0,
                        cls = chest and chestClass(model or state.hitTarget) or nil,
                        dist = d,
                    }
                end
            end

            if not rec then
                refreshTargets(true)
                local bestDist = math.huge
                for _, c in ipairs(state.targets) do
                    if not c.chest and not c.safe and not c.iron then
                        local d = c.dist
                        if d < bestDist then
                            bestDist = d
                            rec = c
                        end
                    end
                end
            end

            if not rec then
                toast("рядом нет руды/дерева", CONFIG.Warn)
                return
            end

            state.hitTarget = rec.part
            toolHit(rec, 0.35)
        end)
        if not ok then warn("[СТЕНЫ hit] " .. tostring(err)) end
        state.hitBusy = false
    end

    -- ESP
    espStore = { small = {}, large = {}, safe = {}, iron = {}, ore = {}, tree = {}, loot = {} }
    local playerESP = {}

    local function buildEsp(inst, col, text)
        local hl = new("Highlight", gui)
        hl.FillColor = col; hl.FillTransparency = 0.62
        hl.OutlineColor = col; hl.OutlineTransparency = 0.05
        hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
        hl.Adornee = inst

        local bb = new("BillboardGui", gui)
        bb.Size = UDim2.fromOffset(130, 30)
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

        return { hl = hl, bb = bb, text = tl, hp = hp, hpBg = hpBg, adornee = inst }
    end

    local function syncEsp(cat, wanted, col, showHp)
        local store = espStore[cat]
        for key, rec in pairs(store) do
            local data = wanted[key]
            if not data or not data.adornee or not data.adornee.Parent then
                rec.hl:Destroy(); rec.bb:Destroy()
                store[key] = nil
            else
                if rec.adornee ~= data.adornee then
                    rec.hl.Adornee = data.adornee
                    rec.bb.Adornee = data.adornee
                    rec.adornee = data.adornee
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
        for key, data in pairs(wanted) do
            if not store[key] and data.adornee and data.adornee.Parent then
                store[key] = buildEsp(data.adornee, col, data.text)
            end
        end
    end

    local function createPlayerESPObjects()
        local o = {}
        o.box = newDrawing("Square", { Thickness = 1, Filled = false, Visible = false, ZIndex = 2 })
        o.nameText = newDrawing("Text", { Size = 14, Center = true, Outline = true, Visible = false, ZIndex = 3 })
        o.distText = newDrawing("Text", { Size = 12, Center = true, Outline = true, Visible = false, ZIndex = 3 })
        o.tracer = newDrawing("Line", { Thickness = 1, Visible = false, ZIndex = 1 })
        o.hpBg = newDrawing("Square", { Filled = true, Color = Color3.fromRGB(20, 20, 20), Visible = false, ZIndex = 2 })
        o.hpFill = newDrawing("Square", { Filled = true, Visible = false, ZIndex = 3 })
        o.highlight = nil
        return o
    end

    local function hidePlayerESP(o)
        for _, key in ipairs({ "box", "nameText", "distText", "tracer", "hpBg", "hpFill" }) do
            if o[key] then o[key].Visible = false end
        end
        if o.highlight then o.highlight.Enabled = false end
    end

    local function destroyPlayerESP(o)
        for _, key in ipairs({ "box", "nameText", "distText", "tracer", "hpBg", "hpFill" }) do
            destroyDrawing(o[key])
        end
        if o.highlight then pcall(function() o.highlight:Destroy() end) end
    end

    local function ensurePlayerHighlight(o, char)
        if not char then return end
        if o.highlight and o.highlight.Parent == char then return end
        if o.highlight then pcall(function() o.highlight:Destroy() end) end
        o.highlight = new("Highlight", {
            Name = "STENY_CHAMS",
            FillTransparency = 0.62,
            OutlineTransparency = 0.05,
            DepthMode = Enum.HighlightDepthMode.AlwaysOnTop,
            Enabled = false,
        }, char)
    end

    local function getScreenBox(char, camera)
        local head = char:FindFirstChild("Head")
        local root_ = char:FindFirstChild("HumanoidRootPart")
        if not head or not root_ then return nil end
        local topPos = head.Position + Vector3.new(0, 0.5, 0)
        local bottomPos = root_.Position - Vector3.new(0, 3, 0)
        local topScreen = camera:WorldToViewportPoint(topPos)
        local bottomScreen = camera:WorldToViewportPoint(bottomPos)
        if topScreen.Z <= 0 or bottomScreen.Z <= 0 then return nil end
        local height = math.abs(bottomScreen.Y - topScreen.Y)
        if height < 4 then return nil end
        local width = height * 0.55
        local pos = Vector2.new(topScreen.X - width / 2, topScreen.Y)
        local size = Vector2.new(width, height)
        return pos, size
    end

    local function updatePlayerESP()
        local camera = workspace.CurrentCamera
        if not camera then return end
        local vp = camera.ViewportSize
        local screenCenter = Vector2.new(vp.X / 2, vp.Y)

        for _, plr in ipairs(Players:GetPlayers()) do
            if plr ~= player then
                local o = playerESP[plr]
                if not o then
                    o = createPlayerESPObjects()
                    playerESP[plr] = o
                end
                local char = plr.Character
                local hum = char and char:FindFirstChildOfClass("Humanoid")
                local hrp = char and char:FindFirstChild("HumanoidRootPart")
                if not (state.toggles.espPlayers and char and hum and hum.Health > 0 and hrp) then
                    hidePlayerESP(o)
                else
                    local friend = isFriend(plr)
                    local col = friend and CONFIG.Friend or CONFIG.Player
                    ensurePlayerHighlight(o, char)
                    if o.highlight then
                        o.highlight.Enabled = true
                        o.highlight.FillColor = col
                        o.highlight.OutlineColor = col
                    end

                    local pos, size = getScreenBox(char, camera)
                    if pos then
                        local hpPct = math.clamp(hum.Health / math.max(hum.MaxHealth, 1), 0, 1)

                        if state.toggles.espPlayerBox and o.box then
                            o.box.Visible = true
                            o.box.Color = col
                            o.box.Position = pos
                            o.box.Size = size
                        else
                            if o.box then o.box.Visible = false end
                        end

                        if state.toggles.espPlayerName and o.nameText then
                            o.nameText.Visible = true
                            o.nameText.Color = col
                            o.nameText.Position = Vector2.new(pos.X + size.X / 2, pos.Y - 16)
                            o.nameText.Text = plr.DisplayName
                        else
                            if o.nameText then o.nameText.Visible = false end
                        end

                        if state.toggles.espPlayerDist and o.distText then
                            o.distText.Visible = true
                            o.distText.Color = col
                            o.distText.Position = Vector2.new(pos.X + size.X / 2, pos.Y + size.Y + 10)
                            o.distText.Text = string.format("[%d]", math.floor(dist(hrp.Position, camera.CFrame.Position)))
                        else
                            if o.distText then o.distText.Visible = false end
                        end

                        if state.toggles.espPlayerHP and o.hpBg and o.hpFill then
                            o.hpBg.Visible = true
                            o.hpBg.Position = Vector2.new(pos.X - 6, pos.Y)
                            o.hpBg.Size = Vector2.new(3, size.Y)
                            o.hpFill.Visible = true
                            o.hpFill.Color = hpPct > 0.6 and Color3.fromRGB(60,235,100) or hpPct > 0.3 and Color3.fromRGB(255,220,40) or Color3.fromRGB(255,60,60)
                            local fillH = size.Y * hpPct
                            o.hpFill.Position = Vector2.new(pos.X - 6, pos.Y + (size.Y - fillH))
                            o.hpFill.Size = Vector2.new(3, fillH)
                        else
                            if o.hpBg then o.hpBg.Visible = false end
                            if o.hpFill then o.hpFill.Visible = false end
                        end

                        if state.toggles.espPlayerTracer and o.tracer then
                            o.tracer.Visible = true
                            o.tracer.Color = col
                            o.tracer.From = screenCenter
                            o.tracer.To = Vector2.new(pos.X + size.X / 2, pos.Y + size.Y)
                        else
                            if o.tracer then o.tracer.Visible = false end
                        end
                    else
                        hidePlayerESP(o)
                    end
                end
            end
        end
    end

    local function clearPlayerESP()
        for plr, o in pairs(playerESP) do
            destroyPlayerESP(o)
        end
        playerESP = {}
    end

    local function updateEsp()
        local hrp = root()
        if not hrp then return end
        local small, large, safeT, ironT, ore, tree, loot = {}, {}, {}, {}, {}, {}, {}

        for _, c in ipairs(state.targets) do
            local adornee = c.adornee or c.part
            if c.chest then
                if c.cls == "large" and state.toggles.espChestLarge then
                    large[adornee] = { adornee = adornee, text = string.format("БОЛЬШОЙ [%d]", math.floor(c.dist)) }
                elseif c.cls == "small" and state.toggles.espChestSmall then
                    small[adornee] = { adornee = adornee, text = string.format("сундук [%d]", math.floor(c.dist)) }
                end
            elseif c.safe then
                if state.toggles.espSafe then
                    safeT[adornee] = { adornee = adornee, text = string.format("сейф [%d]", math.floor(c.dist)) }
                end
            elseif c.iron then
                if state.toggles.espIronChest then
                    ironT[adornee] = { adornee = adornee, text = string.format("ящик [%d]", math.floor(c.dist)) }
                end
            elseif c.ore then
                if state.toggles.espOre and c.oreId and state.oreEnabled[c.oreId] then
                    local labelOre = "руда"
                    for _, ot in ipairs(ORE_TYPES) do
                        if ot.id == c.oreId then labelOre = ot.label; break end
                    end
                    ore[adornee] = { adornee = adornee, text = string.format("%s [%d]", labelOre, math.floor(c.dist)) }
                end
            elseif c.tree then
                if state.toggles.espTree then
                    tree[adornee] = { adornee = adornee, text = string.format("дерево [%d]", math.floor(c.dist)) }
                end
            elseif state.toggles.espLoot and state.rarity[c.rar] then
                loot[adornee] = { adornee = adornee, text = string.format("Ур.%d [%d]", c.rar, math.floor(c.dist)) }
            end
        end

        syncEsp("small", small, CONFIG.Small, false)
        syncEsp("large", large, CONFIG.Large, false)
        syncEsp("safe", safeT, CONFIG.Safe, false)
        syncEsp("iron", ironT, CONFIG.Iron, false)
        syncEsp("ore", ore, CONFIG.Ore, false)
        syncEsp("tree", tree, CONFIG.Tree, false)
        syncEsp("loot", loot, CONFIG.Accent, false)
        updatePlayerESP()
    end

    local function clearEsp()
        for cat in pairs(espStore) do
            for _, rec in pairs(espStore[cat]) do
                rec.hl:Destroy(); rec.bb:Destroy()
            end
            espStore[cat] = {}
        end
        clearPlayerESP()
    end

    -- АИМБОТ (без плавности)
    local rayParams = RaycastParams.new()
    rayParams.FilterType = FILTER_EXCLUDE
    rayParams.IgnoreWater = true

    local function isVisible(camera, part, char)
        local filter = {}
        local myChar = player.Character
        if myChar then
            for _, p in ipairs(myChar:GetDescendants()) do
                if p:IsA("BasePart") then table.insert(filter, p) end
            end
        end
        if char then
            for _, p in ipairs(char:GetDescendants()) do
                if p:IsA("BasePart") then table.insert(filter, p) end
            end
        end
        rayParams.FilterDescendantsInstances = filter
        local origin = camera.CFrame.Position
        return workspace:Raycast(origin, part.Position - origin, rayParams) == nil
    end

    local function findAimTarget()
        local camera = workspace.CurrentCamera
        if not camera then return nil end
        local vp = camera.ViewportSize
        local center = Vector2.new(vp.X / 2, vp.Y / 2)
        local best, bestScore = nil, math.huge
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= player then
                local skip = false
                if state.aim.teamCheck and p.Team and player.Team and p.Team == player.Team then skip = true end
                if state.aim.friendCheck and isFriend(p) then skip = true end
                if not skip and p.Character then
                    local h = p.Character:FindFirstChildOfClass("Humanoid")
                    local hr = p.Character:FindFirstChild("HumanoidRootPart")
                    local head = p.Character:FindFirstChild("Head")
                    if h and hr and head and h.Health > 0 then
                        local pos = (state.aim.part == "head") and head.Position or hr.Position
                        local sp, onScreen = camera:WorldToViewportPoint(pos)
                        if onScreen and sp.Z > 0 then
                            local d = (Vector2.new(sp.X, sp.Y) - center).Magnitude
                            if d <= state.aim.fov and d < bestScore then
                                if not state.aim.wallCheck or isVisible(camera, (state.aim.part == "head") and head or hr, p.Character) then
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

    local function aimTick(dt)
        if not state.aim.enabled then return end
        if state.aim.hold and not state.aim.holding then return end
        local camera = workspace.CurrentCamera
        if not camera then return end
        local tgt = findAimTarget()
        if not tgt or not tgt.Character then return end
        local hr = tgt.Character:FindFirstChild("HumanoidRootPart")
        local head = tgt.Character:FindFirstChild("Head")
        local part = (state.aim.part == "head") and head or hr
        if not part then return end
        local goalPos = part.Position
        if state.aim.predict and hr then goalPos = goalPos + hr.AssemblyLinearVelocity * 0.1 end
        local delta = goalPos - camera.CFrame.Position
        if delta.Magnitude < 0.05 then return end

        if has_mousemoverel then
            local sp, onScreen = camera:WorldToViewportPoint(goalPos)
            if onScreen and sp.Z > 0 then
                local vp = camera.ViewportSize
                local center = Vector2.new(vp.X / 2, vp.Y / 2)
                local sd = Vector2.new(sp.X, sp.Y) - center
                mousemoverel(sd.X, sd.Y)
            end
        else
            camera.CFrame = CFrame.new(camera.CFrame.Position, goalPos)
        end
    end

    local aimBound = false
    local function ensureAimBound()
        if aimBound then return end
        aimBound = true
        RunService:BindToRenderStep("StenyAimCam", Enum.RenderPriority.Camera.Value + 1, function(dt)
            safe(aimTick, dt)
        end)
    end

    -- LOOPS
    task.spawn(function()
        while gui and gui.Parent do
            task.wait(0.25)
            if state.toggles.espChestSmall or state.toggles.espChestLarge
               or state.toggles.espSafe or state.toggles.espIronChest
               or state.toggles.espOre or state.toggles.espTree or state.toggles.espLoot
               or state.toggles.espPlayers then
                safe(refreshTargets)
            end
            safe(updateEsp)
        end
    end)

    task.spawn(function()
        while gui and gui.Parent do
            task.wait(1)
            hudText.Text = string.format("цели %d · сундуки %d · руда %d · дерев %d",
                #state.targets, state.stats.chests, state.stats.ores, state.stats.trees)
            hudText.TextColor3 = CONFIG.Muted
        end
    end)

    local vu
    pcall(function() vu = game:GetService("VirtualUser") end)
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

    local currentTab = "overview"

    showTab = function(id)
        currentTab = id
        for tid, b in pairs(tabBtns) do
            local active = (tid == currentTab)
            b.BackgroundColor3 = active and CONFIG.Accent or CONFIG.Panel2
            b.TextColor3 = active and Color3.fromRGB(255,255,255) or CONFIG.Text
        end
        clearBody()

        if id == "overview" then
            section("СОСТОЯНИЕ")
            info("Аимбот", state.aim.enabled and "АКТИВЕН" or "выключен", state.aim.enabled and CONFIG.Accent or CONFIG.Muted)
            info("Собрано", string.format("сундуки %d · руда %d · дерев %d",
                state.stats.chests, state.stats.ores, state.stats.trees))
            info("Профиль", string.format("скорость %d · радиус %d · fov %d",
                math.floor(state.flySpeed), math.floor(state.maxDistance), state.aim.fov))
            section("СОЦИАЛ")
            info("Telegram", "@" .. CONFIG.TG, CONFIG.Accent)
            button("Копировать TG", function()
                if has_setclipboard then
                    setclipboard("https://t.me/" .. CONFIG.TG)
                    toast("скопировано", CONFIG.Good)
                elseif has_openurl then
                    openurl("https://t.me/" .. CONFIG.TG)
                else
                    toast("@" .. CONFIG.TG, CONFIG.Accent)
                end
            end, CONFIG.Accent)

        elseif id == "esp" then
            section("СУНДУКИ")
            rowToggle("Маленькие сундуки", "жёлтая подсветка", function() return state.toggles.espChestSmall end,
                function(v) state.toggles.espChestSmall = v end)
            rowToggle("Большие сундуки", "оранжевая подсветка", function() return state.toggles.espChestLarge end,
                function(v) state.toggles.espChestLarge = v end)
            rowToggle("Сейфы", "фиолетовая подсветка", function() return state.toggles.espSafe end,
                function(v) state.toggles.espSafe = v end)
            rowToggle("Железные ящики", "серая подсветка", function() return state.toggles.espIronChest end,
                function(v) state.toggles.espIronChest = v end)
            section("РЕСУРСЫ")
            rowToggle("Руда (все)", "зелёная подсветка", function() return state.toggles.espOre end,
                function(v) state.toggles.espOre = v end)
            rowToggle("Деревья", "подсветка деревьев", function() return state.toggles.espTree end,
                function(v) state.toggles.espTree = v end)
            rowToggle("Лут по редкости", "подсветка по уровню", function() return state.toggles.espLoot end,
                function(v) state.toggles.espLoot = v end)
            section("ИГРОКИ")
            rowToggle("ESP игроков", "основной переключатель", function() return state.toggles.espPlayers end,
                function(v) state.toggles.espPlayers = v end)
            rowToggle("Бокс", "рамка вокруг игрока", function() return state.toggles.espPlayerBox end,
                function(v) state.toggles.espPlayerBox = v end)
            rowToggle("HP", "полоса здоровья", function() return state.toggles.espPlayerHP end,
                function(v) state.toggles.espPlayerHP = v end)
            rowToggle("Ник", "имя над головой", function() return state.toggles.espPlayerName end,
                function(v) state.toggles.espPlayerName = v end)
            rowToggle("Дистанция", "расстояние до игрока", function() return state.toggles.espPlayerDist end,
                function(v) state.toggles.espPlayerDist = v end)
            rowToggle("Трейсер", "линия от низа экрана", function() return state.toggles.espPlayerTracer end,
                function(v) state.toggles.espPlayerTracer = v end)
            section("ПРОЧЕЕ")
            rowToggle("HUD", "строка статистики", function() return state.toggles.hud end,
                function(v) state.toggles.hud = v; hud.Visible = v end)

        elseif id == "ore" then
            section("РУДЫ В ESP")
            for _, ore in ipairs(ORE_TYPES) do
                local f = card(44)
                local t = label(f, ore.label, 11, CONFIG.Text, Enum.Font.GothamMedium)
                t.Position = UDim2.fromOffset(12, 0); t.Size = UDim2.new(1, -80, 1, 0)
                local b = new("TextButton", f)
                b.Size = UDim2.fromOffset(52, 28)
                b.Position = UDim2.new(1, -64, 0.5, -14)
                b.BackgroundColor3 = state.oreEnabled[ore.id] and CONFIG.Good or CONFIG.Panel2
                b.Text = state.oreEnabled[ore.id] and "ВКЛ" or "ВЫКЛ"
                b.TextColor3 = CONFIG.Text; b.TextSize = 9; b.Font = Enum.Font.GothamBold
                b.AutoButtonColor = false
                corner(b, 8)
                b.Activated:Connect(function()
                    state.oreEnabled[ore.id] = not state.oreEnabled[ore.id]
                    b.Text = state.oreEnabled[ore.id] and "ВКЛ" or "ВЫКЛ"
                    b.BackgroundColor3 = state.oreEnabled[ore.id] and CONFIG.Good or CONFIG.Panel2
                    saveConfig()
                end)
            end

        elseif id == "aim" then
            section("АИМБОТ")
            rowToggle("Включить", "наведение на игрока", function() return state.aim.enabled end,
                function(v)
                    state.aim.enabled = v
                    fovCircle.Size = UDim2.fromOffset(state.aim.fov * 2, state.aim.fov * 2)
                    fovCircle.Visible = v
                end)
            section("ТОЧКА")
            button((state.aim.part == "head" and "✓ " or "") .. "Голова", function()
                state.aim.part = "head"; saveConfig(); showTab("aim")
            end)
            button((state.aim.part == "body" and "✓ " or "") .. "Корпус", function()
                state.aim.part = "body"; saveConfig(); showTab("aim")
            end)
            choice("FOV", {80, 150, 250, 400}, function() return state.aim.fov end, function(v)
                state.aim.fov = v
                fovCircle.Size = UDim2.fromOffset(v * 2, v * 2)
            end)
            section("ПОВЕДЕНИЕ")
            rowToggle("Проверка стен", "не брать за укрытием", function() return state.aim.wallCheck end,
                function(v) state.aim.wallCheck = v end)
            rowToggle("Игнор тимейтов", "не брать союзников", function() return state.aim.teamCheck end,
                function(v) state.aim.teamCheck = v end)
            rowToggle("Игнор друзей", "не целиться в друзей", function() return state.aim.friendCheck end,
                function(v) state.aim.friendCheck = v end)
            rowToggle("Предикт", "упреждение по скорости", function() return state.aim.predict end,
                function(v) state.aim.predict = v end)
            rowToggle("Режим удержания", "аим только при Q / кнопке", function() return state.aim.hold end,
                function(v) state.aim.hold = v end)
            rowToggle("Кнопка AIM", "мобильное управление", function() return state.toggles.aimButton end,
                function(v) state.toggles.aimButton = v; aimBtn.Visible = v end)

        elseif id == "walls" then
            section("СТЕНЫ")
            info("Выбрано", CONFIG.Walls[state.wall] or "—")
            button("Телепорт к стене", function()
                local s = CONFIG.Walls[state.wall]
                local hrp = root()
                if not s or not hrp then return end
                local best, bd = nil, math.huge
                local ok, parts = pcall(function()
                    return workspace:GetPartBoundsInRadius(hrp.Position, 400, overlapParams)
                end)
                if ok and parts then
                    for _, o in ipairs(parts) do
                        if o.Parent and kw(chainName(o), WALL_KW) and kw(chainName(o), {s}) then
                            local d = dist(o.Position, hrp.Position)
                            if d < bd then best, bd = o, d end
                        end
                    end
                end
                if best then flyTo(best.Position + Vector3.new(0, CONFIG.ArrivalOffset, 0), state.flySpeed)
                else toast("стена не найдена рядом", CONFIG.Warn) end
            end)
            button("Следующая", function()
                state.wall = (state.wall % #CONFIG.Walls) + 1
                saveConfig(); showTab("walls")
            end)
            for i, s in ipairs(CONFIG.Walls) do
                button((i == state.wall and "✓ " or "○ ") .. s, function()
                    state.wall = i; saveConfig(); showTab("walls")
                end)
            end

        elseif id == "friends" then
            section("ДРУЗЬЯ")
            info("Авто-добавление", "реальные друзья Roblox добавляются автоматически", CONFIG.Muted)
            button("Очистить список друзей", function()
                clearFriends()
                showTab("friends")
            end, CONFIG.Bad)
            section("ИГРОКИ НА СЕРВЕРЕ")
            for _, p in ipairs(Players:GetPlayers()) do
                if p ~= player then
                    local f = card(48)
                    local t = label(f, p.DisplayName, 11, CONFIG.Text, Enum.Font.GothamMedium)
                    t.Position = UDim2.fromOffset(12, 0); t.Size = UDim2.new(1, -160, 1, 0)
                    local st = label(f, isFriend(p) and "ДРУГ" or "—", 9, isFriend(p) and CONFIG.Friend or CONFIG.Muted)
                    st.Position = UDim2.new(1, -110, 0.5, -8)
                    local b = new("TextButton", f)
                    b.Size = UDim2.fromOffset(70, 28)
                    b.Position = UDim2.new(1, -80, 0.5, -14)
                    b.BackgroundColor3 = isFriend(p) and CONFIG.Bad or CONFIG.Good
                    b.Text = isFriend(p) and "УДАЛИТЬ" or "ДОБАВИТЬ"
                    b.TextColor3 = CONFIG.Text; b.TextSize = 8; b.Font = Enum.Font.GothamBold
                    b.AutoButtonColor = false
                    corner(b, 8)
                    b.Activated:Connect(function()
                        if isFriend(p) then
                            removeFriend(p)
                        else
                            addFriend(p)
                        end
                        showTab("friends")
                    end)
                end
            end

        elseif id == "player" then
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
                    local ok, parts = pcall(function()
                        return workspace:GetPartBoundsInRadius(hrp.Position, state.maxDistance, overlapParams)
                    end)
                    if ok and parts then
                        for _, o in ipairs(parts) do
                            if o.Parent and kw(chainName(o), list) then
                                local d = dist(o.Position, hrp.Position)
                                if d < bd then best, bd = o, d end
                            end
                        end
                    end
                    if best then
                        state.hitTarget = best
                        toast(string.format("%s · %.0f", nm, bd), CONFIG.Accent)
                        flyTo(best.Position + Vector3.new(0, CONFIG.MineArrival, 0), state.flySpeed)
                    else toast(nm .. ": не найдено рядом", CONFIG.Warn) end
                end
            end
            button("Магазин / Верстак", tp(SELL_KW, "Магазин"))
            button("Ближайший сундук", tp(CHEST_KW, "Сундук"))
            button("Ближайшая руда", tp(ORE_KW, "Руда"))
            button("Ближайшее дерево", tp(TREE_KW, "Дерево"))
            section("ИГРОКИ")
            for _, p in ipairs(Players:GetPlayers()) do
                if p ~= player then
                    button(p.DisplayName, function()
                        local hr = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
                        if hr then flyTo(hr.Position + Vector3.new(0, 5, 0), state.flySpeed) end
                    end)
                end
            end

        elseif id == "settings" then
            choice("СКОРОСТЬ", {14, 26, 45, 80, 140}, function() return math.floor(state.flySpeed) end,
                function(v) state.flySpeed = v end)
            choice("РАДИУС", {150, 300, 400, 700, 1000}, function() return state.maxDistance end,
                function(v) state.maxDistance = v; state.lastScan = 0 end)
            section("ПРОЧЕЕ")
            rowToggle("Анти-AFK", "не кикает за простой", function() return state.toggles.antiAfk end,
                function(v) state.toggles.antiAfk = v end)
            rowToggle("Кнопка УДАР", "мобильный удар", function() return state.toggles.hitButton end,
                function(v) state.toggles.hitButton = v; hitBtn.Visible = v end)
            info("Клавиши", "RShift меню · E esp · Q аим · R удар")
            info("Канал TG", "@" .. CONFIG.TG, CONFIG.Accent)
            info("Версия", "v12.1 · СТЕНЫ · anti-layer")
            button("Telegram", function()
                if has_openurl then
                    openurl("https://t.me/" .. CONFIG.TG)
                elseif has_setclipboard then
                    setclipboard("https://t.me/" .. CONFIG.TG)
                    toast("ссылка скопирована", CONFIG.Good)
                else
                    toast("@" .. CONFIG.TG, CONFIG.Accent)
                end
            end, CONFIG.Accent)
            button("Выгрузить", function() genv.StenyUnload() end)
        end

        body.CanvasSize = UDim2.fromOffset(0, bl.AbsoluteContentSize.Y + 20)
    end

    local tabs = {
        { id = "overview", label = "Обзор" },
        { id = "esp",      label = "ESP" },
        { id = "ore",      label = "Руды" },
        { id = "aim",      label = "Аим" },
        { id = "walls",    label = "Стены" },
        { id = "friends",  label = "Друзья" },
        { id = "player",   label = "Игрок" },
        { id = "settings", label = "Настройки" },
    }
    for i, t in ipairs(tabs) do
        local b = new("TextButton", navScroll)
        b.Size = UDim2.fromOffset(86, 30)
        b.BackgroundColor3 = CONFIG.Panel2
        b.Text = t.label; b.TextColor3 = CONFIG.Text; b.TextSize = 10
        b.Font = Enum.Font.GothamBold; b.AutoButtonColor = false
        b.LayoutOrder = i
        corner(b, 8)
        b.Activated:Connect(function() showTab(t.id) end)
        tabBtns[t.id] = b
    end
    navScroll.CanvasSize = UDim2.fromOffset(#tabs * 92 + 16, 0)

    local function setMin(v)
        state.minimized = v
        body.Visible = not v
        navScroll.Visible = not v
        hud.Visible = (not v) and state.toggles.hud
        toastFrame.Visible = not v
        main.Size = UDim2.fromOffset(480, v and 64 or 600)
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

    hitBtn.InputBegan:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
            if state.hitBusy then return end
            hitBtn.BackgroundColor3 = CONFIG.Ore
            task.spawn(function()
                safe(doHit)
                task.wait(0.12)
                hitBtn.BackgroundColor3 = Color3.fromRGB(34, 44, 60)
            end)
        end
    end)

    track(UserInputService.InputBegan:Connect(function(i, proc)
        if proc then return end
        if i.KeyCode == CONFIG.KeyMenu then
            gui.Enabled = not gui.Enabled
            if gui.Enabled then enforceTopLayer() end
        elseif i.KeyCode == CONFIG.KeyEsp then
            local on = not (state.toggles.espChestSmall or state.toggles.espChestLarge)
            state.toggles.espChestSmall, state.toggles.espChestLarge = on, on
            toast(on and "esp ВКЛ" or "esp ВЫКЛ", on and CONFIG.Good or CONFIG.Warn)
        elseif i.KeyCode == CONFIG.KeyAim then
            state.aim.holding = true
        elseif i.KeyCode == CONFIG.KeyHit then
            task.spawn(function() safe(doHit) end)
        end
    end))
    track(UserInputService.InputEnded:Connect(function(i)
        if i.KeyCode == CONFIG.KeyAim then state.aim.holding = false end
    end))

    genv.StenyUnload = function()
        cancelFlight()
        clearEsp()
        clearPlayerESP()
        saveConfig()
        if aimBound then
            pcall(function() RunService:UnbindFromRenderStep("StenyAimCam") end)
            aimBound = false
        end
        for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
        conns = {}
        if gui then gui:Destroy() end
        genv.StenyUnload = nil
        print("[СТЕНЫ] выгружен")
    end

    ensureAimBound()
    hud.Visible = state.toggles.hud
    fovCircle.Size = UDim2.fromOffset(state.aim.fov * 2, state.aim.fov * 2)
    gui.Parent = playerGui
    showTab("overview")

    -- ===== ЗАЩИТА ОТ СЛОЁВ: WATCHDOG =====
    task.spawn(function()
        while gui and gui.Parent do
            if gui.DisplayOrder ~= MAX_DISPLAY then
                pcall(function() gui.DisplayOrder = MAX_DISPLAY end)
            end
            RunService.Heartbeat:Wait()
        end
    end)

    track(playerGui.ChildAdded:Connect(function(child)
        if child ~= gui and child:IsA("ScreenGui") then
            task.defer(function()
                if gui and gui.Parent and gui.DisplayOrder ~= MAX_DISPLAY then
                    pcall(function() gui.DisplayOrder = MAX_DISPLAY end)
                end
            end)
        end
    end))

    track(playerGui.ChildAdded:Connect(function(child)
        if child ~= gui and child:IsA("ScreenGui") then
            track(child:GetPropertyChangedSignal("DisplayOrder"):Connect(function()
                if gui and gui.Parent and gui.DisplayOrder ~= MAX_DISPLAY then
                    pcall(function() gui.DisplayOrder = MAX_DISPLAY end)
                end
            end))
        end
    end))
    for _, child in ipairs(playerGui:GetChildren()) do
        if child ~= gui and child:IsA("ScreenGui") then
            track(child:GetPropertyChangedSignal("DisplayOrder"):Connect(function()
                if gui and gui.Parent and gui.DisplayOrder ~= MAX_DISPLAY then
                    pcall(function() gui.DisplayOrder = MAX_DISPLAY end)
                end
            end))
        end
    end

    print("[СТЕНЫ v12.1] TG: @" .. CONFIG.TG)
end

local ok, err = xpcall(build, function(e) return tostring(e) .. "\n" .. debug.traceback() end)

if ok then
    print("[СТЕНЫ] v12.1 запущен · RShift меню · E esp · Q аим · R удар · anti-layer ON")
else
    warn("[СТЕНЫ] ОШИБКА: " .. err)
    local fg = new("ScreenGui", playerGui)
    fg.Name = "StenyError"
    fg.ResetOnSpawn = false
    fg.DisplayOrder = MAX_DISPLAY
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
    l.Text = "СТЕНЫ CRASH\n\n" .. err
end
