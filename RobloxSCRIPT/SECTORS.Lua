--[[ SEKTORA v10.2 — VNMA_OFFICIAL (Walls / Стены) ]]
-- https://t.me/VNMA_OFFICIAL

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
local isMobile = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled

local function new(class, parent)
    local ok, inst = pcall(Instance.new, class)
    if not ok or not inst then error("Instance.new failed: " .. tostring(class)) end
    if parent then inst.Parent = parent end
    return inst
end

task.wait(0.3)

local CONFIG = {
    Title = "SEKTORA", Subtitle = "v10.2 · WALLS · VNMA",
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
    Small = Color3.fromRGB(255, 214, 90),
    Large = Color3.fromRGB(255, 118, 60),
    Ore = Color3.fromRGB(140, 255, 190),
    Tree = Color3.fromRGB(120, 210, 130),
    FlySpeed = 26, MaxDistance = 400, ScanInterval = 0.45,
    ChestCooldown = 4, LootCooldown = 1.2, ResourceCooldown = 1.2,
    ArrivalOffset = 2.2, MineArrival = 1.6,
    LargeChestSize = 7, BezierLift = 0.3, BezierMaxLift = 35,
    KeyMenu = Enum.KeyCode.RightShift, KeyFarm = Enum.KeyCode.F,
    KeyEsp = Enum.KeyCode.E, KeyAim = Enum.KeyCode.Q, KeyHit = Enum.KeyCode.R,
    Sectors = {"N", "S", "E", "W"}, File = "sektora_v10.json",
    TG = "VNMA_OFFICIAL",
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

local CHEST_KW = {"chest","сундук","barrel","бочка","crate","ящик","case","locker","supply","drop","box","короб"}
local ORE_KW   = {"ore","руд","mineral","минерал","crystal","кристалл","gem","самоцвет","vein","жила",
                  "titanium","титан","iron","желез","gold","золот","diamond","алмаз","coal","уголь","stone","камень","rock","скала"}
local TREE_KW  = {"tree","дерев","wood","log","trunk","ствол","branch","ветк","pine","oak","birch","сосн","дуб","берёз",
                  "timber","heartwood","deadwood","great wood","лес"}
local LOOT_KW  = {"loot","лут","drop","дроп","pickup","bag","мешок"}
local SELL_KW  = {"sell","прода","shop","магазин","trader","торгов","market","workbench","верстак"}
local TOOL_KW  = {"pick","axe","кирк","топор","молот","hammer","drill","бур","saw","пила",
                  "pickaxe","shovel","лопат","knife","sword","sniper","gun","weapon"}

local state = {
    toggles = {
        farm = false, farmOre = true, farmTree = true,
        espChestSmall = true, espChestLarge = true, espOre = true, espTree = true,
        espLoot = false, espPlayers = false, tracers = true,
        hud = true, antiAfk = true, autoSell = false,
        aimButton = true, hitButton = true,
    },
    rarity = {}, flySpeed = CONFIG.FlySpeed, maxDistance = CONFIG.MaxDistance,
    sector = 1, minimized = false, farmActive = false,
    targets = {}, cooldowns = {}, blacklist = {}, lastScan = 0,
    stats = { chests = 0, loot = 0, ores = 0, trees = 0, fails = 0, startedAt = os.clock() },
    chestsSinceSell = 0, hitTarget = nil, hitBusy = false,
    aim = { enabled = false, fov = 150, smooth = 0.22, part = "head",
            wallCheck = true, teamCheck = false, predict = true, hold = false, holding = false },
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

-- ==================== BUILD ====================
local gui, main, body, nav, navScroll, hud, hudText, fovCircle, aimBtn, hitBtn, espStore, showTab
local tabBtns = {}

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
    main.Size = UDim2.fromOffset(420, 580)
    main.BackgroundColor3 = CONFIG.Bg
    main.BorderSizePixel = 0
    main.ZIndex = 10
    corner(main, 18)
    stroke(main, Color3.fromRGB(56, 83, 119), 0.2)

    local us = new("UIScale", main)
    local function rescale()
        local cam = workspace.CurrentCamera
        if not cam then return end
        local v = cam.ViewportSize
        us.Scale = math.clamp(math.min(v.X / 470, v.Y / 650), 0.62, 1)
    end
    rescale()
    if workspace.CurrentCamera then
        track(workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(rescale))
    end

    local header = new("Frame", main)
    header.Size = UDim2.new(1, 0, 0, 70)
    header.BackgroundColor3 = CONFIG.Panel
    header.BorderSizePixel = 0
    corner(header, 18)

    local acc = new("Frame", header)
    acc.Size = UDim2.new(1, 0, 0, 3)
    acc.BackgroundColor3 = CONFIG.Accent
    acc.BorderSizePixel = 0

    local brand = label(header, CONFIG.Title, 20, CONFIG.Text, Enum.Font.GothamBold)
    brand.Position = UDim2.fromOffset(18, 8)
    brand.Size = UDim2.new(1, -110, 0, 26)

    local subtitle = label(header, CONFIG.Subtitle, 10, CONFIG.Muted, Enum.Font.GothamMedium)
    subtitle.Position = UDim2.fromOffset(19, 36)
    subtitle.Size = UDim2.new(1, -110, 0, 16)

    local tgLink = label(header, "TG: @" .. CONFIG.TG, 9, CONFIG.Accent, Enum.Font.GothamMedium)
    tgLink.Position = UDim2.fromOffset(19, 52)
    tgLink.Size = UDim2.new(1, -110, 0, 14)
    tgLink.TextTransparency = 0.15

    local minimize = new("TextButton", header)
    minimize.Size = UDim2.fromOffset(40, 36)
    minimize.Position = UDim2.new(1, -52, 0, 16)
    minimize.BackgroundColor3 = CONFIG.Panel2
    minimize.Text = "—"
    minimize.TextColor3 = CONFIG.Text
    minimize.TextSize = 20
    minimize.Font = Enum.Font.GothamBold
    minimize.AutoButtonColor = false
    corner(minimize, 9)

    hud = new("Frame", main)
    hud.Size = UDim2.new(1, 0, 0, 26)
    hud.Position = UDim2.new(0, 0, 0, 74)
    hud.BackgroundTransparency = 1

    hudText = label(hud, "", 10, CONFIG.Muted, Enum.Font.GothamMedium)
    hudText.Size = UDim2.new(1, -24, 1, 0)
    hudText.Position = UDim2.fromOffset(12, 0)

    nav = new("Frame", main)
    nav.Position = UDim2.fromOffset(10, 102)
    nav.Size = UDim2.new(1, -20, 0, 46)
    nav.BackgroundColor3 = CONFIG.Panel
    nav.BorderSizePixel = 0
    corner(nav, 12)

    navScroll = new("ScrollingFrame", nav)
    navScroll.Size = UDim2.new(1, -12, 1, 0)
    navScroll.Position = UDim2.fromOffset(6, 0)
    navScroll.BackgroundTransparency = 1
    navScroll.BorderSizePixel = 0
    navScroll.ScrollBarThickness = 2
    navScroll.ScrollBarImageColor3 = CONFIG.Accent
    navScroll.ScrollingDirection = Enum.ScrollingDirection.X
    navScroll.AutomaticCanvasSize = Enum.AutomaticSize.X
    navScroll.CanvasSize = UDim2.fromOffset(760, 0)

    local nl = new("UIListLayout", navScroll)
    nl.FillDirection = Enum.FillDirection.Horizontal
    nl.Padding = UDim.new(0, 6)
    nl.VerticalAlignment = Enum.VerticalAlignment.Center
    track(nl:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
        navScroll.CanvasSize = UDim2.fromOffset(nl.AbsoluteContentSize.X + 16, 0)
    end))

    body = new("ScrollingFrame", main)
    body.Position = UDim2.fromOffset(12, 158)
    body.Size = UDim2.new(1, -24, 1, -172)
    body.BackgroundTransparency = 1
    body.BorderSizePixel = 0
    body.ScrollBarThickness = 3
    body.ScrollBarImageColor3 = CONFIG.Accent
    body.AutomaticCanvasSize = Enum.AutomaticSize.Y
    body.CanvasSize = UDim2.fromOffset(0, 600)

    local bl = new("UIListLayout", body)
    bl.Padding = UDim.new(0, 8)
    track(bl:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
        body.CanvasSize = UDim2.fromOffset(0, bl.AbsoluteContentSize.Y + 16)
    end))

    local function clearBody()
        for _, c in ipairs(body:GetChildren()) do
            if c ~= bl then c:Destroy() end
        end
    end

    local toastFrame = new("Frame", main)
    toastFrame.Size = UDim2.new(1, -24, 0, 30)
    toastFrame.Position = UDim2.new(0, 12, 1, -40)
    toastFrame.BackgroundColor3 = CONFIG.Panel2
    toastFrame.BackgroundTransparency = 1
    corner(toastFrame, 9)

    local toastLabel = label(toastFrame, "", 11, CONFIG.Text, Enum.Font.GothamMedium)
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
        local l = label(body, t, 11, CONFIG.Muted, Enum.Font.GothamBold)
        l.Size = UDim2.new(1, -4, 0, 22)
    end
    local function card(h)
        local f = new("Frame", body)
        f.Size = UDim2.new(1, -4, 0, h or 54)
        f.BackgroundColor3 = CONFIG.Panel
        f.BorderSizePixel = 0
        corner(f, 12)
        return f
    end
    local function info(title, detail, col)
        local f = card(66)
        local t = label(f, title, 13, col or CONFIG.Text, Enum.Font.GothamSemibold)
        t.Position = UDim2.fromOffset(14, 8)
        local d = label(f, detail, 10, CONFIG.Muted)
        d.Position = UDim2.fromOffset(14, 32)
        d.Size = UDim2.new(1, -28, 0, 20)
    end
    local function rowToggle(title, detail, get, set)
        local f = card(62)
        local t = label(f, title, 13, CONFIG.Text, Enum.Font.GothamSemibold)
        t.Position = UDim2.fromOffset(14, 7); t.Size = UDim2.new(1, -90, 0, 20)
        local d = label(f, detail or "", 9, CONFIG.Muted)
        d.Position = UDim2.fromOffset(14, 31); d.Size = UDim2.new(1, -90, 0, 18)
        local b = new("TextButton", f)
        b.Size = UDim2.fromOffset(56, 32)
        b.Position = UDim2.new(1, -68, 0.5, -16)
        b.BackgroundColor3 = get() and CONFIG.Good or CONFIG.Panel2
        b.Text = get() and "ВКЛ" or "ВЫКЛ"
        b.TextColor3 = CONFIG.Text; b.TextSize = 10; b.Font = Enum.Font.GothamBold
        b.AutoButtonColor = false
        corner(b, 9)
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
        b.Size = UDim2.new(1, -4, 0, 44)
        b.BackgroundColor3 = col or CONFIG.Panel2
        b.Text = text; b.TextColor3 = CONFIG.Text; b.TextSize = 12
        b.Font = Enum.Font.GothamSemibold; b.AutoButtonColor = false
        corner(b, 11); stroke(b, CONFIG.Panel3, 0.3)
        b.Activated:Connect(function()
            local ok, err = pcall(cb)
            if not ok then toast("Ошибка: " .. tostring(err), CONFIG.Bad) end
        end)
        return b
    end
    local function choice(title, values, get, set)
        section(title)
        local f = card(44)
        local lay = new("UIListLayout", f)
        lay.FillDirection = Enum.FillDirection.Horizontal
        lay.Padding = UDim.new(0, 6)
        lay.VerticalAlignment = Enum.VerticalAlignment.Center
        local pad = new("UIPadding", f)
        pad.PaddingLeft = UDim.new(0, 8); pad.PaddingTop = UDim.new(0, 8)
        for _, v in ipairs(values) do
            local b = new("TextButton", f)
            b.Size = UDim2.fromOffset(58, 28)
            b.BackgroundColor3 = (get() == v) and CONFIG.Accent or CONFIG.Panel2
            b.Text = tostring(v); b.TextColor3 = CONFIG.Text; b.TextSize = 10
            b.Font = Enum.Font.GothamBold; b.AutoButtonColor = false
            corner(b, 8)
            b.Activated:Connect(function()
                safe(set, v); saveConfig()
                for _, o in ipairs(f:GetChildren()) do
                    if o:IsA("TextButton") then o.BackgroundColor3 = CONFIG.Panel2 end
                end
                b.BackgroundColor3 = CONFIG.Accent
            end)
        end
    end

    -- ===== TARGET CLASSIFICATION (по имени части + модели + тегам) =====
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
    local function isOre(o)
        return kw(chainName(o), ORE_KW) or hasTagChain(o, {"Ore","Mineral","Rock"})
    end
    local function isTree(o)
        return kw(chainName(o), TREE_KW) or hasTagChain(o, {"Tree","Wood","ResourceTree"})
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

    -- ===== БЫСТРЫЙ ПОИСК ЧЕРЕЗ GetPartBoundsInRadius =====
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
                    local ore = (not chest) and isOre(part)
                    local tree = (not chest and not ore) and isTree(part)
                    local rar = (not chest and not ore and not tree) and rarityOf(part) or nil

                    if chest or ore or tree or rar then
                        local groupKey = model and model or part
                        -- игнорируем слишком огромные модели (карта/сектор)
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
                                    chest = chest, ore = ore, tree = tree,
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

    -- ===== FLIGHT =====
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

    -- ===== INTERACTION / HIT =====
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

    -- Поиск нативной кнопки "Удар" / "Hit" в интерфейсе игры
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

        -- 1) если есть ProximityPrompt
        local prompt = findPrompt(targetRec.part)
        if prompt and prompt.Enabled then
            if holdPrompt(prompt) then didSomething = true end
        end

        -- 2) ClickDetector
        local cd = targetRec.part:FindFirstChildOfClass("ClickDetector")
        if cd and has_fireclick then
            pcall(fireclickdetector, cd)
            didSomething = true
        end

        -- 3) инструмент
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

        -- 4) нативная кнопка удара игры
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

            -- берём сохранённую цель или ищем ближайшую без полного скана
            local rec = nil
            if state.hitTarget and state.hitTarget.Parent then
                local d = dist(state.hitTarget.Position, hrp.Position)
                if d < 45 then
                    local chest = isChest(state.hitTarget)
                    local ore = (not chest) and isOre(state.hitTarget)
                    local tree = (not chest and not ore) and isTree(state.hitTarget)
                    local model = state.hitTarget:FindFirstAncestorOfClass("Model")
                    rec = {
                        part = state.hitTarget,
                        model = model,
                        adornee = model or state.hitTarget,
                        chest = chest, ore = ore, tree = tree,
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
                    if not c.chest then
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
        if not ok then warn("[SEKTORA hit] " .. tostring(err)) end
        state.hitBusy = false
    end

    -- ===== ESP =====
    espStore = { small = {}, large = {}, ore = {}, tree = {}, loot = {}, players = {} }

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
        return { hl = hl, bb = bb, text = tl, hp = hp, hpBg = hpBg, tr = tr, adornee = inst }
    end

    local function syncEsp(cat, wanted, col, showHp, tracers)
        local store = espStore[cat]
        for key, rec in pairs(store) do
            local data = wanted[key]
            if not data or not data.adornee or not data.adornee.Parent then
                rec.hl:Destroy(); rec.bb:Destroy()
                if rec.tr then rec.tr:Destroy() end
                store[key] = nil
            else
                if rec.adornee ~= data.adornee then
                    rec.hl.Adornee = data.adornee
                    rec.bb.Adornee = data.adornee
                    rec.adornee = data.adornee
                end
                rec.text.Text = data.text
                if tracers and not rec.tr then
                    rec.tr = new("Frame", tracerLayer)
                    rec.tr.AnchorPoint = Vector2.new(0.5, 0)
                    rec.tr.BackgroundColor3 = col
                    rec.tr.BorderSizePixel = 0; rec.tr.ZIndex = 1
                elseif not tracers and rec.tr then
                    rec.tr:Destroy(); rec.tr = nil
                end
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
                store[key] = buildEsp(data.adornee, col, data.text, tracers)
            end
        end
    end

    local function updateEsp()
        local hrp = root()
        if not hrp then return end
        local origin = hrp.Position
        local small, large, ore, tree, loot, players = {}, {}, {}, {}, {}, {}

        for _, c in ipairs(state.targets) do
            local adornee = c.adornee or c.part
            local part = c.part
            if c.chest then
                if c.cls == "large" and state.toggles.espChestLarge then
                    large[adornee] = { adornee = adornee, text = string.format("БОЛЬШОЙ [%d]", math.floor(c.dist)) }
                elseif c.cls == "small" and state.toggles.espChestSmall then
                    small[adornee] = { adornee = adornee, text = string.format("сундук [%d]", math.floor(c.dist)) }
                end
            elseif c.ore then
                if state.toggles.espOre then
                    ore[adornee] = { adornee = adornee, text = string.format("руда [%d]", math.floor(c.dist)) }
                end
            elseif c.tree then
                if state.toggles.espTree then
                    tree[adornee] = { adornee = adornee, text = string.format("дерево [%d]", math.floor(c.dist)) }
                end
            elseif state.toggles.espLoot and state.rarity[c.rar] then
                loot[adornee] = { adornee = adornee, text = string.format("Ур.%d [%d]", c.rar, math.floor(c.dist)) }
            end
        end

        if state.toggles.espPlayers then
            for _, p in ipairs(Players:GetPlayers()) do
                if p ~= player and p.Character then
                    local h = p.Character:FindFirstChildOfClass("Humanoid")
                    local hr = p.Character:FindFirstChild("HumanoidRootPart")
                    if h and hr and h.Health > 0 then
                        players[hr] = {
                            adornee = hr,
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
        syncEsp("tree", tree, CONFIG.Tree, false)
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

    -- ===== AIM =====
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

    local function aimTick(dt)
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
        if state.aim.predict and hr then goalPos = goalPos + hr.AssemblyLinearVelocity * 0.1 end
        local delta = goalPos - cam.CFrame.Position
        if delta.Magnitude < 0.05 then return end

        if has_mousemoverel then
            local sp, onScreen = cam:WorldToViewportPoint(goalPos)
            if onScreen and sp.Z > 0 then
                local vp = cam.ViewportSize
                local center = Vector2.new(vp.X / 2, vp.Y / 2)
                local sd = Vector2.new(sp.X, sp.Y) - center
                local k = math.clamp(state.aim.smooth, 0.05, 1) * 0.55
                local rnd = 1 + (math.random() - 0.5) * 0.08
                mousemoverel(sd.X * k * rnd, sd.Y * k * rnd)
            end
        else
            local goal = CFrame.new(cam.CFrame.Position, goalPos)
            local k = math.clamp(state.aim.smooth * dt * 60, 0, 1)
            cam.CFrame = cam.CFrame:Lerp(goal, k)
        end
        aimTargetRoot = hr
    end

    local aimBound = false
    local function ensureAimBound()
        if aimBound then return end
        aimBound = true
        RunService:BindToRenderStep("SektoraAimCam", Enum.RenderPriority.Camera.Value + 1, function(dt)
            safe(aimTick, dt)
        end)
    end

    -- ===== FARM =====
    local function handle(c)
        local hrp = root()
        if not hrp then return false end
        if c.dist > state.maxDistance * 1.35 then return false end
        local targetPos = c.model and c.model.PrimaryPart
            and c.model.PrimaryPart.Position or c.part.Position
        local offset = c.chest and CONFIG.ArrivalOffset or CONFIG.MineArrival
        local ok = flyTo(targetPos + Vector3.new(0, offset, 0), state.flySpeed)
        if not ok then
            state.stats.fails += 1
            local bl = (state.blacklist[c.part] or 0) + 1
            state.blacklist[c.part] = bl
            if bl >= 3 then state.cooldowns[c.part] = os.clock() + 6 end
            return false
        end
        state.hitTarget = c.part
        task.wait(0.12)

        if c.chest then
            local prompt = findPrompt(c.part)
            if prompt and prompt.Enabled then holdPrompt(prompt)
            else
                local cd = c.part:FindFirstChildOfClass("ClickDetector")
                if cd and has_fireclick then pcall(fireclickdetector, cd) end
            end
            state.stats.chests += 1; state.chestsSinceSell += 1
            task.wait(0.35)
            state.lastScan = 0
        elseif c.ore then
            toolHit(c, 0.3)
            state.stats.ores += 1
            task.wait(0.2)
        elseif c.tree then
            toolHit(c, 0.3)
            state.stats.trees += 1
            task.wait(0.2)
        else
            local prompt = findPrompt(c.part)
            if prompt and prompt.Enabled then holdPrompt(prompt) end
            state.stats.loot += 1
            task.wait(0.15)
        end
        state.cooldowns[c.part] = os.clock()
        return true
    end

    local function pick()
        local now = os.clock()
        for _, c in ipairs(state.targets) do
            local cd = state.cooldowns[c.part]
            local cooldown = c.chest and CONFIG.ChestCooldown or CONFIG.ResourceCooldown
            local ready = not cd or now - cd > cooldown
            if ready and not state.blacklist[c.part] then
                if c.chest then return c end
                if c.ore and state.toggles.farmOre then return c end
                if c.tree and state.toggles.farmTree then return c end
                if not c.ore and not c.tree and state.rarity[c.rar] then return c end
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
        local ok, parts = pcall(function()
            return workspace:GetPartBoundsInRadius(hrp.Position, 200, overlapParams)
        end)
        if ok and parts then
            for _, o in ipairs(parts) do
                if o.Parent and kw(chainName(o), SELL_KW) then
                    local d = dist(o.Position, hrp.Position)
                    if d < bd then best, bd = o, d end
                end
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
                if not hrp or (hum and hum.Health <= 0) then task.wait(0.35); continue end
                if state.toggles.autoSell and state.chestsSinceSell >= 15 then
                    state.chestsSinceSell = 0
                    if sellTrip() then task.wait(0.25) end
                end
                refreshTargets()
                local target = pick()
                if target then handle(target) else task.wait(0.2) end
            end
        end)
    end

    -- ===== LOOPS =====
    task.spawn(function()
        while gui.Parent do
            task.wait(0.25)
            if state.toggles.espChestSmall or state.toggles.espChestLarge
               or state.toggles.espOre or state.toggles.espTree or state.toggles.espLoot then
                safe(refreshTargets)
            end
            safe(updateEsp)
        end
    end)

    task.spawn(function()
        while gui.Parent do
            task.wait(1)
            hudText.Text = string.format("цели %d · сундуки %d · руда %d · дерев %d",
                #state.targets, state.stats.chests, state.stats.ores, state.stats.trees)
            hudText.TextColor3 = state.farmActive and CONFIG.Good or CONFIG.Muted
        end
    end)

    track(RunService.RenderStepped:Connect(function()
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
    end))

    -- ===== ANTI-AFK =====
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

    -- ===== TABS (используем ID без эмодзи — больше не путаются) =====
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
            info("Фарм", state.farmActive and "АКТИВЕН" or "выключен", state.farmActive and CONFIG.Good or CONFIG.Muted)
            info("Аимбот", state.aim.enabled and "включён" or "выключен", state.aim.enabled and CONFIG.Accent or CONFIG.Muted)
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

        elseif id == "farm" then
            section("АВТОФАРМ")
            rowToggle("Фарм", "полёт → взаимодействие", function() return state.toggles.farm end,
                function(v)
                    state.toggles.farm = v
                    if v then startFarm() else stopFarm() end
                end)
            rowToggle("Копать руду", "руда в целях фарма", function() return state.toggles.farmOre end,
                function(v) state.toggles.farmOre = v end)
            rowToggle("Рубить деревья", "деревья в целях фарма", function() return state.toggles.farmTree end,
                function(v) state.toggles.farmTree = v end)
            rowToggle("Авто-продажа", "магазин каждые 15 сундуков", function() return state.toggles.autoSell end,
                function(v) state.toggles.autoSell = v end)
            section("ФИЛЬТР ЛУТА")
            for _, r in ipairs(RARITY) do
                local f = card(44)
                local dot = new("Frame", f)
                dot.Size = UDim2.fromOffset(10, 10)
                dot.Position = UDim2.new(0, 14, 0.5, -5)
                dot.BackgroundColor3 = RCOLOR[r.level]
                dot.BorderSizePixel = 0
                corner(dot, 5)
                local t = label(f, r.label, 11, CONFIG.Text, Enum.Font.GothamMedium)
                t.Position = UDim2.fromOffset(32, 0); t.Size = UDim2.new(1, -100, 1, 0)
                local b = new("TextButton", f)
                b.Size = UDim2.fromOffset(52, 30)
                b.Position = UDim2.new(1, -64, 0.5, -15)
                b.BackgroundColor3 = state.rarity[r.level] and CONFIG.Good or CONFIG.Panel2
                b.Text = state.rarity[r.level] and "ВКЛ" or "ВЫКЛ"
                b.TextColor3 = CONFIG.Text; b.TextSize = 9; b.Font = Enum.Font.GothamBold
                b.AutoButtonColor = false
                corner(b, 8)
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
                local ok, parts = pcall(function()
                    return workspace:GetPartBoundsInRadius(hrp.Position, 60, overlapParams)
                end)
                if not ok or not parts then return end
                local seen, n = {}, 0
                for _, o in ipairs(parts) do
                    if o.Parent and not seen[o] then
                        seen[o] = true
                        print(string.format("%s | chain=%s | chest=%s | ore=%s | tree=%s | prompt=%s",
                            o.Name, chainName(o), tostring(isChest(o)), tostring(isOre(o)),
                            tostring(isTree(o)), tostring(findPrompt(o) ~= nil)))
                        n += 1
                        if n >= 40 then break end
                    end
                end
            end)
            button("Стоп + сброс", function()
                state.toggles.farm = false
                stopFarm()
                state.cooldowns = {}; state.blacklist = {}
                showTab("farm")
            end)

        elseif id == "esp" then
            section("ОБЪЕКТЫ")
            rowToggle("Маленькие сундуки", "жёлтая подсветка", function() return state.toggles.espChestSmall end,
                function(v) state.toggles.espChestSmall = v end)
            rowToggle("Большие сундуки", "оранжевая подсветка", function() return state.toggles.espChestLarge end,
                function(v) state.toggles.espChestLarge = v end)
            rowToggle("Руда", "зелёная подсветка", function() return state.toggles.espOre end,
                function(v) state.toggles.espOre = v end)
            rowToggle("Деревья", "подсветка деревьев", function() return state.toggles.espTree end,
                function(v) state.toggles.espTree = v end)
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
            choice("ПЛАВНОСТЬ", {0.08, 0.22, 0.45, 1}, function() return state.aim.smooth end,
                function(v) state.aim.smooth = v end)
            section("ПОВЕДЕНИЕ")
            rowToggle("Проверка стен", "не брать за укрытием", function() return state.aim.wallCheck end,
                function(v) state.aim.wallCheck = v end)
            rowToggle("Игнор тимейтов", "не брать союзников", function() return state.aim.teamCheck end,
                function(v) state.aim.teamCheck = v end)
            rowToggle("Предикт", "упреждение по скорости", function() return state.aim.predict end,
                function(v) state.aim.predict = v end)
            rowToggle("Режим удержания", "аим только при Q / кнопке", function() return state.aim.hold end,
                function(v) state.aim.hold = v end)
            rowToggle("Кнопка AIM", "мобильное управление", function() return state.toggles.aimButton end,
                function(v) state.toggles.aimButton = v; aimBtn.Visible = v end)

        elseif id == "sectors" then
            section("СЕКТОРА")
            info("Выбран", CONFIG.Sectors[state.sector] or "—")
            button("Телепорт в сектор", function()
                local s = CONFIG.Sectors[state.sector]
                local hrp = root()
                if not s or not hrp then return end
                local best, bd = nil, math.huge
                local ok, parts = pcall(function()
                    return workspace:GetPartBoundsInRadius(hrp.Position, 400, overlapParams)
                end)
                if ok and parts then
                    for _, o in ipairs(parts) do
                        if o.Parent and (kw(chainName(o), {s}) or kw(chainName(o), {"sector", "сектор"})) then
                            local d = dist(o.Position, hrp.Position)
                            if d < bd then best, bd = o, d end
                        end
                    end
                end
                if best then flyTo(best.Position + Vector3.new(0, CONFIG.ArrivalOffset, 0), state.flySpeed)
                else toast("сектор не найден рядом", CONFIG.Warn) end
            end)
            button("Следующий", function()
                state.sector = (state.sector % #CONFIG.Sectors) + 1
                saveConfig(); showTab("sectors")
            end)
            for i, s in ipairs(CONFIG.Sectors) do
                button((i == state.sector and "✓ " or "○ ") .. s, function()
                    state.sector = i; saveConfig(); showTab("sectors")
                end)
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
            info("Клавиши", "RShift меню · F фарм · E esp · Q аим · R удар")
            info("Канал TG", "@" .. CONFIG.TG, CONFIG.Accent)
            info("Версия", "v10.2 · Walls")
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
            button("Выгрузить", function() genv.SektoraUnload() end)
        end

        body.CanvasSize = UDim2.fromOffset(0, bl.AbsoluteContentSize.Y + 20)
    end

    local tabs = {
        { id = "overview", label = "Обзор" },
        { id = "farm",     label = "Фарм" },
        { id = "esp",      label = "ESP" },
        { id = "aim",      label = "Аим" },
        { id = "sectors",  label = "Сектора" },
        { id = "player",   label = "Игрок" },
        { id = "settings", label = "Настройки" },
    }
    for i, t in ipairs(tabs) do
        local b = new("TextButton", navScroll)
        b.Size = UDim2.fromOffset(92, 34)
        b.BackgroundColor3 = CONFIG.Panel2
        b.Text = t.label; b.TextColor3 = CONFIG.Text; b.TextSize = 11
        b.Font = Enum.Font.GothamBold; b.AutoButtonColor = false
        b.LayoutOrder = i
        corner(b, 9)
        b.Activated:Connect(function() showTab(t.id) end)
        tabBtns[t.id] = b
    end
    navScroll.CanvasSize = UDim2.fromOffset(#tabs * 98 + 16, 0)

    local function setMin(v)
        state.minimized = v
        body.Visible = not v
        nav.Visible = not v
        hud.Visible = (not v) and state.toggles.hud
        toastFrame.Visible = not v
        main.Size = UDim2.fromOffset(420, v and 70 or 580)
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
        elseif i.KeyCode == CONFIG.KeyHit then
            task.spawn(function() safe(doHit) end)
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
        if aimBound then
            pcall(function() RunService:UnbindFromRenderStep("SektoraAimCam") end)
            aimBound = false
        end
        for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
        conns = {}
        if gui then gui:Destroy() end
        genv.SektoraUnload = nil
        print("[SEKTORA] выгружен")
    end

    ensureAimBound()
    hud.Visible = state.toggles.hud
    fovCircle.Size = UDim2.fromOffset(state.aim.fov * 2, state.aim.fov * 2)
    gui.Parent = playerGui
    showTab("overview")

    print("[SEKTORA v10.2] TG: @" .. CONFIG.TG)
end

local ok, err = xpcall(build, function(e) return tostring(e) .. "\n" .. debug.traceback() end)

if ok then
    print("[SEKTORA] v10.2 запущен · RShift меню · F фарм · E esp · Q аим · R удар")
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
