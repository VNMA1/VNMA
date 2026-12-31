--[[ СТЕНЫ v14.1 — VNMA_OFFICIAL
  Аим: ПКМ (удержание). Меню: RightShift.
  Настройки сохраняются на устройстве отдельно для каждого аккаунта (файл steny_v14_<UserId>.json).
  По умолчанию всё выключено.
]]

local genv = (typeof(getgenv) == "function" and getgenv()) or _G
if genv.StenyUnload then pcall(genv.StenyUnload) end

local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local CollectionService = game:GetService("CollectionService")
local HttpService = game:GetService("HttpService")
local Lighting = game:GetService("Lighting")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local VERSION = "v14.1"
local TG = "VNMA_OFFICIAL"
local FILE = "steny_v14_" .. tostring(player.UserId) .. ".json"
local CFG_VER = 2
local MENU_KEY = Enum.KeyCode.RightShift
local MAX_DISPLAY = 2147483647

local okFT, ft = pcall(function() return Enum.RaycastFilterType.Exclude end)
local FILTER_EXCLUDE = okFT and ft or Enum.RaycastFilterType.Blacklist

-- ==================== ЦВЕТА ====================
local C = {
    Accent = Color3.fromRGB(255, 140, 26),
    AccentDark = Color3.fromRGB(184, 84, 10),
    Bg = Color3.fromRGB(15, 11, 9),
    Panel = Color3.fromRGB(30, 22, 17),
    Panel2 = Color3.fromRGB(44, 32, 24),
    Panel3 = Color3.fromRGB(66, 50, 38),
    Text = Color3.fromRGB(247, 240, 232),
    Muted = Color3.fromRGB(165, 144, 124),
    Bad = Color3.fromRGB(226, 84, 64),
    Enemy = Color3.fromRGB(255, 170, 60),
    Friend = Color3.fromRGB(60, 255, 100),
    Zombie = Color3.fromRGB(255, 70, 70),
}

-- ==================== КЛЮЧЕВЫЕ СЛОВА ====================
local ORE_TYPES = {
    { id = "iron", label = "Железо", kw = {"iron", "желез"} },
    { id = "gold", label = "Золото", kw = {"gold", "золот"} },
    { id = "diamond", label = "Алмаз", kw = {"diamond", "алмаз"} },
    { id = "titanium", label = "Титан", kw = {"titanium", "титан"} },
    { id = "coal", label = "Уголь", kw = {"coal", "уголь"} },
    { id = "copper", label = "Медь", kw = {"copper", "медь"} },
    { id = "sulfur", label = "Сера", kw = {"sulfur", "sulphur", "сера"} },
    { id = "crystal", label = "Кристалл", kw = {"crystal", "кристалл"} },
    { id = "gem", label = "Самоцвет", kw = {"gem", "самоцвет"} },
    { id = "stone", label = "Камень", kw = {"stone", "камень", "rock", "скала"} },
}
local ORE_LABEL = {}
for _, o in ipairs(ORE_TYPES) do ORE_LABEL[o.id] = o.label end
-- у каждой руды свой цвет; сера и золото — золотые
local ORE_COL = {
    iron = Color3.fromRGB(215, 150, 120),
    gold = Color3.fromRGB(255, 205, 30),
    sulfur = Color3.fromRGB(255, 205, 30),
    diamond = Color3.fromRGB(90, 225, 255),
    titanium = Color3.fromRGB(150, 185, 235),
    coal = Color3.fromRGB(125, 125, 138),
    copper = Color3.fromRGB(230, 120, 50),
    crystal = Color3.fromRGB(200, 120, 255),
    gem = Color3.fromRGB(255, 95, 170),
    stone = Color3.fromRGB(170, 170, 150),
}
local ORE_COL_DEFAULT = Color3.fromRGB(140, 255, 190)

local CHEST_KW = {"chest", "сундук", "crate", "ящик", "locker", "supply", "airdrop", "короб"}
local CHEST_TAGS = {"Chest", "Container", "Crate", "LootChest"}
local SAFE_KW = {"safe", "сейф", "vault", "хранилище"}
local SAFE_TAGS = {"Safe", "Vault"}
local IRON_KW = {"iron", "желез", "metal", "сталь", "steel"}
local IRON_BOX_KW = {"box", "crate", "ящик", "короб"}
local BARREL_KW = {"barrel", "бочка", "бочонок", "keg"}
local BARREL_TAGS = {"Barrel", "Keg"}
local ORE_KW = {"ore", "руд", "mineral", "минерал", "crystal", "кристалл", "gem", "самоцвет", "vein", "жила",
    "titanium", "титан", "iron", "желез", "gold", "золот", "diamond", "алмаз", "coal", "уголь",
    "stone", "камень", "rock", "скала"}
local ORE_TAGS = {"Ore", "Mineral", "Rock"}
local TREE_KW = {"tree", "дерев", "trunk", "ствол", "pine", "oak", "birch", "сосн", "дуб", "берёз", "heartwood", "deadwood"}
local TREE_TAGS = {"Tree", "Wood", "ResourceTree"}
local SELL_KW = {"sell", "прода", "shop", "магазин", "trader", "торгов", "market", "workbench", "верстак"}
local TOOL_KW = {"pick", "axe", "кирк", "топор", "молот", "hammer", "drill", "бур", "saw", "пила",
    "pickaxe", "shovel", "лопат", "knife", "sword", "sniper", "gun", "weapon"}
local WALL_KW = {"wall", "стена", "стены", "barrier", "преграда"}
local WALL_DIRS = {
    N = {"n", "north", "север"}, S = {"s", "south", "юг"},
    E = {"e", "east", "восток"}, W = {"w", "west", "запад"},
}

-- ==================== НАСТРОЙКИ (всё выключено по умолчанию) ====================
local DEFAULTS = {
    esp = { chest = false, safe = false, barrel = false, ore = false, tree = false, maxDistance = 2000 },
    ores = {},
    players = { enabled = false, box = true, name = true, dist = true, hp = true,
                tracer = false, maxDistance = 1500 },
    zombies = { enabled = false, box = true, name = true, dist = true, hp = true,
                tracer = false, maxDistance = 2000 },
    aim = { enabled = false, showFov = true, fov = 80, part = "head", smooth = 1, method = "camera",
            wallCheck = true, friendCheck = true, predict = true, autoHit = true },
    visual = { fovEnabled = false, fov = 100, noFog = false, noDark = false },
    misc = { antiAfk = false, flySpeed = 26, wall = "N" },
    friends = {},
}
for _, o in ipairs(ORE_TYPES) do DEFAULTS.ores[o.id] = (o.id ~= "stone") end

local function deepCopy(t)
    local r = {}
    for k, v in pairs(t) do r[k] = (type(v) == "table") and deepCopy(v) or v end
    return r
end

local function merge(dst, src)
    if type(src) ~= "table" then return end
    for k, v in pairs(dst) do
        local sv = src[k]
        if type(v) == "table" then merge(v, sv)
        elseif sv ~= nil and type(sv) == type(v) then dst[k] = sv end
    end
end

local S = deepCopy(DEFAULTS)
S.cfgVer = CFG_VER
local Friends = {}
local HAS_FS = type(writefile) == "function" and type(readfile) == "function" and type(isfile) == "function"

local function loadConfig()
    if not HAS_FS then return end
    local ok, data = pcall(function()
        if not isfile(FILE) then return nil end
        return HttpService:JSONDecode(readfile(FILE))
    end)
    if ok and type(data) == "table" then
        merge(S, data)
        if data.cfgVer ~= CFG_VER then S.esp.maxDistance = DEFAULTS.esp.maxDistance end
        S.cfgVer = CFG_VER
        if type(data.friends) == "table" then
            for _, id in ipairs(data.friends) do if type(id) == "number" then Friends[id] = true end end
        end
    end
end
loadConfig()

local function saveNow()
    if not HAS_FS then return end
    local ids = {}
    for id in pairs(Friends) do table.insert(ids, id) end
    S.friends = ids
    local ok, err = pcall(function() writefile(FILE, HttpService:JSONEncode(S)) end)
    if not ok then warn("[СТЕНЫ] не удалось сохранить: " .. tostring(err)) end
end

local saveQueued = false
local function save()
    if saveQueued then return end
    saveQueued = true
    task.delay(0.6, function() saveQueued = false; saveNow() end)
end

-- ==================== УТИЛИТЫ ====================
local conns = {}
local function track(c) table.insert(conns, c); return c end
local alive = true
local forceScan = false

local warned = {}
local function guard(name, fn, ...)
    local ok, err = pcall(fn, ...)
    if not ok and not warned[name] then warned[name] = true; warn("[СТЕНЫ] " .. name .. ": " .. tostring(err)) end
end

local function mk(class, props, parent)
    local o = Instance.new(class)
    if props then for k, v in pairs(props) do o[k] = v end end
    if parent then o.Parent = parent end
    return o
end
local function round(o, r) return mk("UICorner", { CornerRadius = UDim.new(0, r) }, o) end
local function gradient(o, rot)
    return mk("UIGradient", { Color = ColorSequence.new(C.Accent, C.AccentDark), Rotation = rot or 0 }, o)
end

local function normalize(s)
    s = tostring(s):gsub("(%l)(%u)", "%1 %2")
    s = s:lower():gsub("[%s_%-%.%d]+", " ")
    return " " .. s .. " "
end
local function matchNorm(n, list)
    for _, k in ipairs(list) do
        if #k <= 4 and not k:find("[\128-\255]") then
            if n:find(" " .. k, 1, true) then return true end
        elseif n:find(k, 1, true) then return true end
    end
    return false
end
local function kw(text, list) return matchNorm(normalize(text), list) end
local function hasToken(text, tokens)
    local n = normalize(text)
    for _, t in ipairs(tokens) do if n:find(" " .. t .. " ", 1, true) then return true end end
    return false
end

local function chainName(o)
    local t = tostring(o.Name)
    local p, depth = o.Parent, 0
    while p and p ~= workspace and depth < 2 do t = t .. " " .. tostring(p.Name); p = p.Parent; depth = depth + 1 end
    return t
end
local function hasTagChain(o, tags)
    local node, depth = o, 0
    while node and node ~= workspace and depth < 3 do
        for _, tag in ipairs(tags) do if CollectionService:HasTag(node, tag) then return true end end
        node = node.Parent; depth = depth + 1
    end
    return false
end

local function getRoot()
    local c = player.Character
    return c and c:FindFirstChild("HumanoidRootPart"), c
end

local overlapParams = OverlapParams.new()
overlapParams.FilterType = FILTER_EXCLUDE
overlapParams.MaxParts = 2500
local function nearbyParts(radius)
    local hrp, char = getRoot()
    if not hrp then return nil end
    overlapParams.FilterDescendantsInstances = char and { char } or {}
    local ok, parts = pcall(function() return workspace:GetPartBoundsInRadius(hrp.Position, radius, overlapParams) end)
    if ok and parts then return parts, hrp end
    return nil
end

local hasMouseMove = type(mousemoverel) == "function"

-- ==================== GUI-КОНТЕЙНЕРЫ ====================
local function guiRoot()
    if typeof(gethui) == "function" then
        local ok, h = pcall(gethui)
        if ok and h then return h end
    end
    return playerGui
end
local root = guiRoot()
for _, n in ipairs({ "StenyESP", "StenyMenu", "StenyRedesigned" }) do
    local a = root:FindFirstChild(n); if a then a:Destroy() end
    local b = playerGui:FindFirstChild(n); if b then b:Destroy() end
end
-- ESP живёт в отдельном GUI: прячешь меню — ESP остаётся
local espGui = mk("ScreenGui", { Name = "StenyESP", ResetOnSpawn = false, IgnoreGuiInset = true,
    DisplayOrder = MAX_DISPLAY - 1, ZIndexBehavior = Enum.ZIndexBehavior.Sibling })
local menuGui = mk("ScreenGui", { Name = "StenyMenu", ResetOnSpawn = false, IgnoreGuiInset = true,
    DisplayOrder = MAX_DISPLAY, ZIndexBehavior = Enum.ZIndexBehavior.Sibling })
espGui.Parent = root

local fovCircle = mk("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1,
    BorderSizePixel = 0, Visible = false, ZIndex = 2 }, espGui)
mk("UICorner", { CornerRadius = UDim.new(1, 0) }, fovCircle)
mk("UIStroke", { Color = C.Accent, Thickness = 1.5, Transparency = 0.25 }, fovCircle)

-- ==================== ДРУЗЬЯ ====================
local function isFriend(plr) return plr and Friends[plr.UserId] == true end
local function addFriend(plr) if plr and not Friends[plr.UserId] then Friends[plr.UserId] = true; save() end end
local function removeFriend(plr) if plr and Friends[plr.UserId] then Friends[plr.UserId] = nil; save() end end
local function clearFriends() Friends = {}; save() end
local function tryAutoAddFriend(plr)
    if plr == player then return end
    task.spawn(function()
        local ok, isFr = pcall(function() return player:IsFriendsWith(plr.UserId) end)
        if ok and isFr then Friends[plr.UserId] = true end
    end)
end
for _, plr in ipairs(Players:GetPlayers()) do tryAutoAddFriend(plr) end
track(Players.PlayerAdded:Connect(tryAutoAddFriend))

-- ==================== ВИЗУАЛ ====================
local defaultLighting = {
    FogEnd = Lighting.FogEnd, FogStart = Lighting.FogStart, Ambient = Lighting.Ambient,
    OutdoorAmbient = Lighting.OutdoorAmbient, Brightness = Lighting.Brightness,
}
local cam0 = workspace.CurrentCamera
local defaultFov = cam0 and cam0.FieldOfView or 70
local applied = { fog = false, dark = false, fov = false }
local atmoOrig = {}

local function restoreFog()
    Lighting.FogEnd = defaultLighting.FogEnd; Lighting.FogStart = defaultLighting.FogStart
    for a, o in pairs(atmoOrig) do if a.Parent then a.Density = o.Density; a.Haze = o.Haze end end
    table.clear(atmoOrig)
end
local function restoreDark()
    Lighting.Ambient = defaultLighting.Ambient; Lighting.OutdoorAmbient = defaultLighting.OutdoorAmbient
    Lighting.Brightness = defaultLighting.Brightness
end
local function restoreVisuals()
    if applied.fog then restoreFog(); applied.fog = false end
    if applied.dark then restoreDark(); applied.dark = false end
    if applied.fov then
        local cam = workspace.CurrentCamera
        if cam then cam.FieldOfView = defaultFov end
        applied.fov = false
    end
end

local function visualTick()
    local V = S.visual
    if V.noFog then
        Lighting.FogEnd = 1e9; Lighting.FogStart = 1e9
        local a = Lighting:FindFirstChildOfClass("Atmosphere")
        if a then
            if not atmoOrig[a] then atmoOrig[a] = { Density = a.Density, Haze = a.Haze } end
            a.Density = 0; a.Haze = 0
        end
        applied.fog = true
    elseif applied.fog then restoreFog(); applied.fog = false end

    if V.noDark then
        Lighting.Ambient = Color3.new(1, 1, 1); Lighting.OutdoorAmbient = Color3.new(1, 1, 1); Lighting.Brightness = 2
        applied.dark = true
    elseif applied.dark then restoreDark(); applied.dark = false end

    local cam = workspace.CurrentCamera
    if V.fovEnabled then
        if cam and cam.FieldOfView ~= V.fov then cam.FieldOfView = V.fov end
        applied.fov = true
    elseif applied.fov then
        if cam then cam.FieldOfView = defaultFov end
        applied.fov = false
    end
end

-- ==================== ПОЛЁТ / ТЕЛЕПОРТ ====================
local flyToken = 0
local savedCollide = {}
local function restoreRig()
    local hrp, char = getRoot()
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if hrp then hrp.Anchored = false end
    for p, v in pairs(savedCollide) do if p.Parent then p.CanCollide = v end end
    savedCollide = {}
    if hum then
        hum.PlatformStand = false
        pcall(function() hum:ChangeState(Enum.HumanoidStateType.Freefall) end)
    end
end
local function cancelFlight() flyToken = flyToken + 1; restoreRig() end

local function flyTo(targetPos, speed)
    local hrp, char = getRoot()
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if not hrp or not hum then return false end
    flyToken = flyToken + 1
    local token = flyToken
    local start = hrp.Position
    local d = (targetPos - start).Magnitude
    if d < 2.2 then return true end
    local rot = hrp.CFrame - hrp.CFrame.Position
    local lift = math.min(d * 0.3, 35)
    local ctrl = start:Lerp(targetPos, 0.5) + Vector3.new(0, lift, 0)
    local dur = math.max(d / math.max(speed, 1), 0.1)
    savedCollide = {}
    for _, p in ipairs(char:GetDescendants()) do
        if p:IsA("BasePart") then savedCollide[p] = p.CanCollide; p.CanCollide = false end
    end
    hrp.Anchored = true; hum.PlatformStand = true
    local t = 0
    while token == flyToken and alive do
        t = t + RunService.Heartbeat:Wait()
        local a = math.clamp(t / dur, 0, 1)
        local e = a < 0.5 and (4 * a * a * a) or (1 - ((-2 * a + 2) ^ 3) / 2)
        local u = 1 - e
        local r = getRoot()
        if not r then break end
        r.CFrame = CFrame.new(u * u * start + 2 * u * e * ctrl + e * e * targetPos) * rot
        if a >= 1 then break end
    end
    if token == flyToken then restoreRig() end
    return true
end

local function nearestByKeywords(list, radius)
    local parts, hrp = nearbyParts(radius)
    if not parts then return nil end
    local best, bd
    for _, o in ipairs(parts) do
        if o.Parent and kw(chainName(o), list) then
            local d = (o.Position - hrp.Position).Magnitude
            if not bd or d < bd then best, bd = o, d end
        end
    end
    return best, bd
end

-- ==================== РЕЕСТР ОБЪЕКТОВ (сундуки, руда, зомби — на любой дистанции) ====================
local objCache = setmetatable({}, { __mode = "k" })
local groupCache = setmetatable({}, { __mode = "k" })
local registry = {}      -- group -> info
local zombies = {}       -- model -> humanoid
local registryState = 0  -- 0 не запущен, 1 индексация, 2 готово

local function groupSize(model)
    local g = groupCache[model]
    if g == nil then
        local ok, cf, sz = pcall(function() return model:GetBoundingBox() end)
        if ok and cf and sz and math.max(sz.X, sz.Y, sz.Z) <= 90 then
            g = { size = sz, off = model:GetPivot():ToObjectSpace(cf) }
        else g = false end
        groupCache[model] = g
    end
    return g
end

local function oreType(norm)
    for _, ore in ipairs(ORE_TYPES) do
        if matchNorm(norm, ore.kw) then return ore.id end
    end
    return nil
end

local function describe(info)
    local c = info.cat
    if c == "chest" then return "сундук", Color3.fromRGB(255, 214, 90)
    elseif c == "safe" then return "сейф", Color3.fromRGB(180, 120, 255)
    elseif c == "iron" then return "жел. ящик", Color3.fromRGB(170, 180, 195)
    elseif c == "barrel" then return "бочка", Color3.fromRGB(190, 150, 100)
    elseif c == "ore" then
        return (info.oreId and ORE_LABEL[info.oreId]) or "руда", (info.oreId and ORE_COL[info.oreId]) or ORE_COL_DEFAULT
    end
    return "дерево", Color3.fromRGB(120, 210, 130)
end

-- часть внутри модели с Humanoid (зомби, игроки, NPC) — не объект
local function inHumanoidModel(part)
    local p = part.Parent
    while p and p ~= workspace do
        if p:IsA("Model") and p:FindFirstChildOfClass("Humanoid") then return true end
        p = p.Parent
    end
    return false
end

local function classifyPart(part)
    local info = objCache[part]
    if info ~= nil then return info end
    info = false
    if not inHumanoidModel(part) then
        local norm = normalize(chainName(part))
        local cat
        if matchNorm(norm, CHEST_KW) or hasTagChain(part, CHEST_TAGS) then cat = "chest"
        elseif matchNorm(norm, SAFE_KW) or hasTagChain(part, SAFE_TAGS) then cat = "safe"
        elseif matchNorm(norm, IRON_KW) and matchNorm(norm, IRON_BOX_KW) then cat = "iron"
        elseif matchNorm(norm, BARREL_KW) or hasTagChain(part, BARREL_TAGS) then cat = "barrel"
        elseif matchNorm(norm, ORE_KW) or hasTagChain(part, ORE_TAGS) then cat = "ore"
        elseif matchNorm(norm, TREE_KW) or hasTagChain(part, TREE_TAGS) then cat = "tree"
        end
        if cat then
            local group, size, off = part, part.Size, CFrame.new()
            local model = part:FindFirstAncestorOfClass("Model")
            if model then
                local g = groupSize(model)
                if g then group, size, off = model, g.size, g.off end
            end
            info = { cat = cat, group = group, isModel = (group ~= part), size = size, off = off,
                oreId = (cat == "ore") and oreType(norm) or nil }
            info.label, info.col = describe(info)
        end
    end
    objCache[part] = info
    return info
end

local function register(part)
    local info = classifyPart(part)
    if info then registry[info.group] = info end
end
local function registerHum(h)
    local model = h.Parent
    if model and model:IsA("Model") and not Players:GetPlayerFromCharacter(model) then
        zombies[model] = h
    end
end

local function ensureRegistry()
    if registryState ~= 0 then return end
    registryState = 1
    track(workspace.DescendantAdded:Connect(function(d)
        if d:IsA("BasePart") then task.defer(pcall, register, d)
        elseif d:IsA("Humanoid") then task.defer(pcall, registerHum, d) end
    end))
    task.spawn(function()
        local ok, all = pcall(function() return workspace:GetDescendants() end)
        if ok then
            local n = 0
            for _, d in ipairs(all) do
                if not alive then return end
                if d:IsA("BasePart") then pcall(register, d)
                elseif d:IsA("Humanoid") then pcall(registerHum, d) end
                n = n + 1
                if n % 1500 == 0 then task.wait() end
            end
        end
        registryState = 2
    end)
end

local function infoPos(info)
    local g = info.group
    if info.isModel then return g:GetPivot().Position end
    return g.Position
end

local function nearestRegistry(cats)
    ensureRegistry()
    local hrp = getRoot()
    if not hrp then return nil end
    local best, bd
    for group, info in pairs(registry) do
        if group.Parent and cats[info.cat] then
            local p = infoPos(info)
            local d = (p - hrp.Position).Magnitude
            if not bd or d < bd then best, bd = p, d end
        end
    end
    return best, bd
end

-- ==================== ESP ОБЪЕКТОВ (обводка — квадрат на экране, без Highlight) ====================
local function wantedInfo(info)
    local E = S.esp
    local c = info.cat
    if c == "chest" then return E.chest
    elseif c == "safe" or c == "iron" then return E.safe
    elseif c == "barrel" then return E.barrel
    elseif c == "ore" then return E.ore and (info.oreId == nil or S.ores[info.oreId] == true)
    elseif c == "tree" then return E.tree end
    return false
end

local scanList = {}
local function scanObjects()
    local E = S.esp
    if not (E.chest or E.safe or E.barrel or E.ore or E.tree) then scanList = {}; return end
    ensureRegistry()
    local cam = workspace.CurrentCamera
    if not cam then scanList = {}; return end
    local ref = cam.CFrame.Position
    local list = {}
    for group, info in pairs(registry) do
        if not group.Parent then registry[group] = nil
        elseif wantedInfo(info) then
            local d = (infoPos(info) - ref).Magnitude
            if d <= E.maxDistance then list[#list + 1] = { info = info, dist = d } end
        end
    end
    table.sort(list, function(a, b) return a.dist < b.dist end)
    for i = #list, 121, -1 do list[i] = nil end
    scanList = list
end

local function projectBox(cam, cf, size)
    local hx, hy, hz = size.X / 2, size.Y / 2, size.Z / 2
    local minX, minY, maxX, maxY = math.huge, math.huge, -math.huge, -math.huge
    for ix = -1, 1, 2 do
        for iy = -1, 1, 2 do
            for iz = -1, 1, 2 do
                local sp = cam:WorldToViewportPoint(cf * Vector3.new(ix * hx, iy * hy, iz * hz))
                if sp.Z <= 0 then return nil end
                if sp.X < minX then minX = sp.X end
                if sp.X > maxX then maxX = sp.X end
                if sp.Y < minY then minY = sp.Y end
                if sp.Y > maxY then maxY = sp.Y end
            end
        end
    end
    return minX, minY, maxX, maxY
end

local objSlots = {}
local objPrev = 0
local function newSlot()
    local s = { lastD = -1 }
    s.box = mk("Frame", { BackgroundTransparency = 1, BorderSizePixel = 0, Visible = false, ZIndex = 2 }, espGui)
    s.stroke = mk("UIStroke", { Thickness = 1.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, s.box)
    s.label = mk("TextLabel", { BackgroundTransparency = 1, Size = UDim2.fromOffset(180, 14),
        AnchorPoint = Vector2.new(0.5, 1), TextSize = 12, Font = Enum.Font.GothamBold,
        TextStrokeTransparency = 0.35, Visible = false, ZIndex = 3 }, espGui)
    return s
end
local function hideSlot(s) s.box.Visible = false; s.label.Visible = false end

local function updateObjOverlay()
    local cam = workspace.CurrentCamera
    local n = #scanList
    if cam and n > 0 then
        local camPos = cam.CFrame.Position
        for i = 1, n do
            local info = scanList[i].info
            local g = info.group
            local slot = objSlots[i]
            if not slot then slot = newSlot(); objSlots[i] = slot end
            local shown = false
            if g.Parent then
                local pivot = info.isModel and g:GetPivot() or g.CFrame
                local cf = pivot * info.off
                local x0, y0, x1, y1 = projectBox(cam, cf, info.size)
                if x0 then
                    shown = true
                    local w, h = math.max(x1 - x0, 8), math.max(y1 - y0, 8)
                    slot.box.Position = UDim2.fromOffset(x0, y0); slot.box.Size = UDim2.fromOffset(w, h)
                    slot.stroke.Color = info.col
                    slot.box.Visible = true
                    local d = math.floor((cf.Position - camPos).Magnitude)
                    if d ~= slot.lastD or slot.lastInfo ~= info then
                        slot.lastD = d; slot.lastInfo = info
                        slot.label.Text = info.label .. " [" .. d .. "]"
                        slot.label.TextColor3 = info.col
                    end
                    slot.label.Position = UDim2.fromOffset(x0 + w / 2, y0 - 2)
                    slot.label.Visible = true
                end
            end
            if not shown then hideSlot(slot) end
        end
    end
    for i = n + 1, objPrev do if objSlots[i] then hideSlot(objSlots[i]) end end
    objPrev = n
end
local function clearObjOverlay()
    for i, s in pairs(objSlots) do
        pcall(function() s.box:Destroy(); s.label:Destroy() end)
        objSlots[i] = nil
    end
    objPrev = 0
end

-- ==================== ESP СУЩЕСТВ (игроки и зомби, обычные GUI) ====================
local function newEntityEsp()
    local o = {}
    o.box = mk("Frame", { BackgroundTransparency = 1, BorderSizePixel = 0, Visible = false, ZIndex = 2 }, espGui)
    o.boxStroke = mk("UIStroke", { Thickness = 1.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, o.box)
    local function txt(anchorY)
        return mk("TextLabel", { BackgroundTransparency = 1, Size = UDim2.fromOffset(180, 14),
            AnchorPoint = Vector2.new(0.5, anchorY), TextSize = 13, Font = Enum.Font.GothamBold,
            TextStrokeTransparency = 0.3, Visible = false, ZIndex = 3 }, espGui)
    end
    o.name = txt(1)
    o.dist = txt(0)
    o.hpBg = mk("Frame", { BackgroundColor3 = Color3.fromRGB(15, 15, 15), BorderSizePixel = 0, Visible = false, ZIndex = 2 }, espGui)
    o.hpFill = mk("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, 0),
        Size = UDim2.fromScale(1, 1), BorderSizePixel = 0, ZIndex = 3 }, o.hpBg)
    o.tracer = mk("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), BorderSizePixel = 0, Visible = false, ZIndex = 1 }, espGui)
    return o
end
local function hideEntity(o)
    o.box.Visible = false; o.name.Visible = false; o.dist.Visible = false
    o.hpBg.Visible = false; o.tracer.Visible = false
end
local function destroyEntity(o)
    for _, k in ipairs({ "box", "name", "dist", "hpBg", "tracer" }) do
        if o[k] then pcall(function() o[k]:Destroy() end) end
    end
end

local function drawEntity(o, cam, vp, hum, hrp, head, nameText, col, cfg, dist)
    local topPos = head and (head.Position + Vector3.new(0, 0.7, 0)) or (hrp.Position + Vector3.new(0, 3, 0))
    local top = cam:WorldToViewportPoint(topPos)
    local bot = cam:WorldToViewportPoint(hrp.Position - Vector3.new(0, 3.2, 0))
    if top.Z <= 0 or bot.Z <= 0 then return false end
    local h = math.abs(bot.Y - top.Y)
    if h < 4 then return false end
    local w = h * 0.55
    local cx = (top.X + bot.X) / 2
    local x, y = cx - w / 2, math.min(top.Y, bot.Y)

    o.box.Visible = cfg.box
    if cfg.box then
        o.box.Position = UDim2.fromOffset(x, y); o.box.Size = UDim2.fromOffset(w, h)
        o.boxStroke.Color = col
    end
    o.name.Visible = cfg.name
    if cfg.name then
        o.name.Position = UDim2.fromOffset(cx, y - 2); o.name.TextColor3 = col
        if o.name.Text ~= nameText then o.name.Text = nameText end
    end
    o.dist.Visible = cfg.dist
    if cfg.dist then
        o.dist.Position = UDim2.fromOffset(cx, y + h + 2); o.dist.TextColor3 = col
        o.dist.Text = "[" .. math.floor(dist) .. "]"
    end
    o.hpBg.Visible = cfg.hp
    if cfg.hp then
        local pct = math.clamp(hum.Health / math.max(hum.MaxHealth, 1), 0, 1)
        o.hpBg.Position = UDim2.fromOffset(x - 6, y); o.hpBg.Size = UDim2.fromOffset(3, h)
        o.hpFill.Size = UDim2.fromScale(1, pct)
        o.hpFill.BackgroundColor3 = pct > 0.6 and Color3.fromRGB(60, 235, 100)
            or (pct > 0.3 and Color3.fromRGB(255, 220, 40) or Color3.fromRGB(255, 60, 60))
    end
    o.tracer.Visible = cfg.tracer
    if cfg.tracer then
        local fx, fy = vp.X / 2, vp.Y
        local tx, ty = cx, y + h
        local dx, dy = tx - fx, ty - fy
        o.tracer.Size = UDim2.fromOffset(math.sqrt(dx * dx + dy * dy), 1.5)
        o.tracer.Position = UDim2.fromOffset((fx + tx) / 2, (fy + ty) / 2)
        o.tracer.Rotation = math.deg(math.atan2(dy, dx))
        o.tracer.BackgroundColor3 = col
    end
    return true
end

-- игроки
local playerEsp = {}
local playersShown = false
track(Players.PlayerRemoving:Connect(function(plr)
    local o = playerEsp[plr]
    if o then destroyEntity(o); playerEsp[plr] = nil end
end))

local function updatePlayers()
    local P = S.players
    if not P.enabled then
        if playersShown then
            for _, o in pairs(playerEsp) do hideEntity(o) end
            playersShown = false
        end
        return
    end
    local cam = workspace.CurrentCamera
    if not cam then return end
    playersShown = true
    local camPos = cam.CFrame.Position
    local vp = cam.ViewportSize
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= player then
            local o = playerEsp[plr]
            if not o then o = newEntityEsp(); playerEsp[plr] = o end
            local char = plr.Character
            local hum = char and char:FindFirstChildOfClass("Humanoid")
            local hrp = char and char:FindFirstChild("HumanoidRootPart")
            local head = char and char:FindFirstChild("Head")
            local shown = false
            if hum and hrp and head and hum.Health > 0 then
                local dist = (hrp.Position - camPos).Magnitude
                if dist <= P.maxDistance then
                    local col = isFriend(plr) and C.Friend or C.Enemy
                    shown = drawEntity(o, cam, vp, hum, hrp, head, plr.DisplayName, col, P, dist)
                end
            end
            if not shown then hideEntity(o) end
        end
    end
end
local function clearPlayerEsp()
    for plr, o in pairs(playerEsp) do destroyEntity(o); playerEsp[plr] = nil end
end

-- зомби (любые NPC с Humanoid, не игроки)
local zombieList = {}
local zPool, zPrev = {}, 0

local function refreshZombies()
    local Z = S.zombies
    if not Z.enabled then zombieList = {}; return end
    ensureRegistry()
    local cam = workspace.CurrentCamera
    if not cam then return end
    local camPos = cam.CFrame.Position
    local myChar = player.Character
    local list = {}
    for model, hum in pairs(zombies) do
        if not model.Parent or model == myChar or Players:GetPlayerFromCharacter(model) then
            zombies[model] = nil
        else
            local hrp = model:FindFirstChild("HumanoidRootPart") or model.PrimaryPart
            if hrp and hum.Health > 0 then
                local d = (hrp.Position - camPos).Magnitude
                if d <= Z.maxDistance then list[#list + 1] = { model = model, hum = hum, hrp = hrp, dist = d } end
            end
        end
    end
    table.sort(list, function(a, b) return a.dist < b.dist end)
    for i = #list, 61, -1 do list[i] = nil end
    zombieList = list
end

local function updateZombies()
    local Z = S.zombies
    local cam = workspace.CurrentCamera
    local n = 0
    if Z.enabled and cam then
        local camPos = cam.CFrame.Position
        local vp = cam.ViewportSize
        for _, z in ipairs(zombieList) do
            local model, hum, hrp = z.model, z.hum, z.hrp
            if model.Parent and hrp.Parent and hum.Health > 0 then
                n = n + 1
                local o = zPool[n]
                if not o then o = newEntityEsp(); zPool[n] = o end
                local dist = (hrp.Position - camPos).Magnitude
                if not drawEntity(o, cam, vp, hum, hrp, model:FindFirstChild("Head"), "зомби", C.Zombie, Z, dist) then
                    hideEntity(o)
                end
            end
        end
    end
    for i = n + 1, zPrev do if zPool[i] then hideEntity(zPool[i]) end end
    zPrev = n
end
local function clearZombieEsp()
    for i, o in pairs(zPool) do destroyEntity(o); zPool[i] = nil end
    zPrev = 0
end

-- ==================== АИМ ====================
local aimHolding = false
local rayParams = RaycastParams.new()
rayParams.FilterType = FILTER_EXCLUDE
rayParams.IgnoreWater = true

local function visibleTo(cam, part, char, myChar)
    rayParams.FilterDescendantsInstances = myChar and { myChar } or {}
    local o = cam.CFrame.Position
    local r = workspace:Raycast(o, part.Position - o, rayParams)
    return r == nil or r.Instance:IsDescendantOf(char)
end

local function findAimTarget(cam, mouse)
    local A = S.aim
    local best, bestPart, bestD = nil, nil, A.fov
    local myChar = player.Character
    local partName = (A.part == "head") and "Head" or "HumanoidRootPart"
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= player and not (A.friendCheck and isFriend(plr)) then
            local char = plr.Character
            local hum = char and char:FindFirstChildOfClass("Humanoid")
            if hum and hum.Health > 0 then
                local part = char:FindFirstChild(partName)
                if part then
                    local sp, on = cam:WorldToViewportPoint(part.Position)
                    if on then
                        local d = (Vector2.new(sp.X, sp.Y) - mouse).Magnitude
                        if d < bestD and (not A.wallCheck or visibleTo(cam, part, char, myChar)) then
                            best, bestPart, bestD = plr, part, d
                        end
                    end
                end
            end
        end
    end
    return best, bestPart
end

local lastSwing = 0
local function pickTool(container)
    if not container then return nil end
    local any
    for _, t in ipairs(container:GetChildren()) do
        if t:IsA("Tool") then
            if kw(t.Name, TOOL_KW) then return t end
            any = any or t
        end
    end
    return any
end
local function swing()
    local now = os.clock()
    if now - lastSwing < 0.1 then return end
    lastSwing = now
    local char = player.Character
    if not char then return end
    local tool = char:FindFirstChildOfClass("Tool")
    if not tool then
        tool = pickTool(player:FindFirstChildOfClass("Backpack"))
        local hum = char:FindFirstChildOfClass("Humanoid")
        if tool and hum then pcall(function() hum:EquipTool(tool) end) end
    end
    if tool then pcall(function() tool:Activate() end) end
end

local remX, remY = 0, 0
local function aimStep(dt)
    local A = S.aim
    if not A.enabled then fovCircle.Visible = false; return end
    local mouse = UIS:GetMouseLocation()
    fovCircle.Visible = A.showFov
    if A.showFov then
        fovCircle.Position = UDim2.fromOffset(mouse.X, mouse.Y)
        local sz = A.fov * 2
        if fovCircle.Size.X.Offset ~= sz then fovCircle.Size = UDim2.fromOffset(sz, sz) end
    end
    if not aimHolding then remX, remY = 0, 0; return end
    local cam = workspace.CurrentCamera
    if not cam then return end
    local plr, part = findAimTarget(cam, mouse)
    if not plr then remX, remY = 0, 0; return end
    local goal = part.Position
    if A.predict then
        local hr = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
        if hr then goal = goal + hr.AssemblyLinearVelocity * 0.08 end
    end
    -- плавность: 1 = мгновенная фиксация на цели, 0.005 = очень плавно; не зависит от FPS
    local k = math.clamp(A.smooth, 0.005, 1)
    local alpha = 1
    if k < 1 then alpha = 1 - (1 - k) ^ (math.clamp(dt or 0.016, 0, 0.1) * 60) end

    if A.method == "mouse" and hasMouseMove then
        local sp, on = cam:WorldToViewportPoint(goal)
        if on then
            local mx = (sp.X - mouse.X) * alpha + remX
            local my = (sp.Y - mouse.Y) * alpha + remY
            local ix = mx >= 0 and math.floor(mx) or math.ceil(mx)
            local iy = my >= 0 and math.floor(my) or math.ceil(my)
            remX, remY = mx - ix, my - iy
            if ix ~= 0 or iy ~= 0 then mousemoverel(ix, iy) end
        end
    else
        local want = CFrame.lookAt(cam.CFrame.Position, goal)
        cam.CFrame = (alpha >= 1) and want or cam.CFrame:Lerp(want, alpha)
    end
    if A.autoHit then swing() end
end

-- ==================== АНТИ-AFK ====================
local vu
pcall(function() vu = game:GetService("VirtualUser") end)
track(player.Idled:Connect(function()
    if not S.misc.antiAfk then return end
    if vu then
        local ok = pcall(function() vu:CaptureController(); vu:ClickButton2(Vector2.new()) end)
        if ok then return end
    end
    local cam = workspace.CurrentCamera
    if cam then cam.CFrame = cam.CFrame * CFrame.Angles(0, 0.002, 0) end
end))

-- ==================== МЕНЮ ====================
local main, body, toast
local showPage
local activeSlider, dragging, dragStart, dragPos

local function lbl(parent, str, size, color, font, align)
    return mk("TextLabel", { BackgroundTransparency = 1, Text = str, TextSize = size or 13,
        TextColor3 = color or C.Text, Font = font or Enum.Font.GothamMedium,
        TextXAlignment = align or Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd }, parent)
end

local function buildMenu()
    local layoutOrder = 0
    local function place(inst) layoutOrder = layoutOrder + 1; inst.LayoutOrder = layoutOrder; inst.Parent = body; return inst end

    main = mk("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(600, 420), BackgroundColor3 = C.Bg, BorderSizePixel = 0 }, menuGui)
    round(main, 12)
    mk("UIStroke", { Color = C.AccentDark, Thickness = 1.5, Transparency = 0.1 }, main)
    local us = mk("UIScale", nil, main)
    local function rescale()
        local cam = workspace.CurrentCamera
        if not cam then return end
        local v = cam.ViewportSize
        us.Scale = math.clamp(math.min(v.X / 680, v.Y / 500), 0.55, 1)
    end
    rescale()
    if workspace.CurrentCamera then track(workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(rescale)) end

    -- шапка
    local header = mk("Frame", { Size = UDim2.new(1, 0, 0, 44), BackgroundColor3 = C.Panel, BorderSizePixel = 0 }, main)
    round(header, 12)
    mk("Frame", { Position = UDim2.fromOffset(0, 22), Size = UDim2.new(1, 0, 0, 22), BackgroundColor3 = C.Panel, BorderSizePixel = 0 }, header)
    local bar = mk("Frame", { Position = UDim2.fromOffset(0, 44), Size = UDim2.new(1, 0, 0, 3), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0 }, main)
    gradient(bar, 0)
    local brand = lbl(header, "СТЕНЫ", 20, C.Accent, Enum.Font.GothamBold)
    brand.Position = UDim2.fromOffset(16, 4); brand.Size = UDim2.fromOffset(120, 24)
    local sub = lbl(header, VERSION .. " · VNMA · RShift — меню", 10, C.Muted)
    sub.Position = UDim2.fromOffset(17, 27); sub.Size = UDim2.fromOffset(300, 12)
    local minimize = mk("TextButton", { Size = UDim2.fromOffset(34, 28), Position = UDim2.new(1, -44, 0, 8),
        BackgroundColor3 = C.Panel2, Text = "—", TextColor3 = C.Text, TextSize = 16, Font = Enum.Font.GothamBold,
        AutoButtonColor = false }, header)
    round(minimize, 8)

    -- боковая панель
    local side = mk("Frame", { Position = UDim2.fromOffset(10, 58), Size = UDim2.new(0, 130, 1, -68), BackgroundTransparency = 1 }, main)
    mk("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, side)

    -- контент
    body = mk("ScrollingFrame", { Position = UDim2.fromOffset(150, 58), Size = UDim2.new(1, -160, 1, -68),
        BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3, ScrollBarImageColor3 = C.Accent,
        AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(), ScrollingDirection = Enum.ScrollingDirection.Y }, main)
    mk("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, body)
    mk("UIPadding", { PaddingBottom = UDim.new(0, 8), PaddingRight = UDim.new(0, 4) }, body)

    -- тост
    local toastFrame = mk("Frame", { Size = UDim2.new(0, 300, 0, 28), AnchorPoint = Vector2.new(0.5, 1),
        Position = UDim2.new(0.5, 70, 1, -8), BackgroundColor3 = C.Panel3, BackgroundTransparency = 1,
        BorderSizePixel = 0, ZIndex = 20 }, main)
    round(toastFrame, 8)
    local toastLabel = lbl(toastFrame, "", 12, C.Text, Enum.Font.GothamMedium, Enum.TextXAlignment.Center)
    toastLabel.Size = UDim2.fromScale(1, 1); toastLabel.ZIndex = 21
    local toastToken = 0
    toast = function(text, col)
        toastToken = toastToken + 1
        local my = toastToken
        toastFrame.BackgroundTransparency = 0.05; toastLabel.Text = text; toastLabel.TextColor3 = col or C.Text
        task.delay(2.2, function()
            if my == toastToken then toastFrame.BackgroundTransparency = 1; toastLabel.Text = "" end
        end)
    end

    -- ----- компоненты -----
    local function section(t)
        local l = lbl(body, t, 11, C.Accent, Enum.Font.GothamBold)
        l.Size = UDim2.new(1, -8, 0, 20); place(l)
    end
    local function card(h)
        local f = mk("Frame", { Size = UDim2.new(1, -8, 0, h), BackgroundColor3 = C.Panel, BorderSizePixel = 0 })
        round(f, 8); place(f); return f
    end
    local function info(title, detail, col)
        local f = card(50)
        local t = lbl(f, title, 13, col or C.Text, Enum.Font.GothamSemibold)
        t.Position = UDim2.fromOffset(12, 6); t.Size = UDim2.new(1, -24, 0, 18)
        local d = lbl(f, detail or "", 11, C.Muted, Enum.Font.Gotham)
        d.Position = UDim2.fromOffset(12, 26); d.Size = UDim2.new(1, -24, 0, 16)
    end
    local function button(text, cb, col)
        local b = mk("TextButton", { Size = UDim2.new(1, -8, 0, 38), BackgroundColor3 = col or C.Panel2, Text = text,
            TextColor3 = C.Text, TextSize = 13, Font = Enum.Font.GothamSemibold, AutoButtonColor = false })
        round(b, 8); place(b)
        if not col then mk("UIStroke", { Color = C.Panel3, Thickness = 1 }, b) end
        b.Activated:Connect(function()
            local ok, err = pcall(cb)
            if not ok then toast("Ошибка: " .. tostring(err), C.Bad) end
        end)
        return b
    end
    local function makeSwitch(parent, get, onChange)
        local sw = mk("TextButton", { Size = UDim2.fromOffset(44, 22), AnchorPoint = Vector2.new(1, 0.5),
            Position = UDim2.new(1, -12, 0.5, 0), Text = "", AutoButtonColor = false,
            BackgroundColor3 = get() and C.Accent or C.Panel3 }, parent)
        round(sw, 11)
        local knob = mk("Frame", { Size = UDim2.fromOffset(16, 16), AnchorPoint = Vector2.new(0, 0.5),
            Position = get() and UDim2.new(1, -19, 0.5, 0) or UDim2.new(0, 3, 0.5, 0),
            BackgroundColor3 = C.Text, BorderSizePixel = 0 }, sw)
        round(knob, 8)
        local function paint(v)
            local ti = TweenInfo.new(0.12)
            TweenService:Create(sw, ti, { BackgroundColor3 = v and C.Accent or C.Panel3 }):Play()
            TweenService:Create(knob, ti, { Position = v and UDim2.new(1, -19, 0.5, 0) or UDim2.new(0, 3, 0.5, 0) }):Play()
        end
        sw.Activated:Connect(function()
            local v = not get()
            onChange(v); paint(v)
        end)
    end
    local function toggleRow(title, desc, get, set, gearPage)
        local f = card(54)
        local rp = gearPage and 118 or 72
        local t = lbl(f, title, 13, C.Text, Enum.Font.GothamSemibold)
        t.Position = UDim2.fromOffset(12, 8); t.Size = UDim2.new(1, -rp, 0, 18)
        local d = lbl(f, desc or "", 11, C.Muted, Enum.Font.Gotham)
        d.Position = UDim2.fromOffset(12, 28); d.Size = UDim2.new(1, -rp, 0, 16)
        if gearPage then
            local g = mk("TextButton", { Text = "⚙", TextSize = 18, Font = Enum.Font.GothamBold, TextColor3 = C.Accent,
                BackgroundColor3 = C.Panel2, AutoButtonColor = false, Size = UDim2.fromOffset(32, 30),
                AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -66, 0.5, 0) }, f)
            round(g, 8)
            mk("UIStroke", { Color = C.AccentDark, Thickness = 1, Transparency = 0.3 }, g)
            g.Activated:Connect(function() showPage(gearPage) end)
        end
        makeSwitch(f, get, function(v) set(v); save(); forceScan = true end)
    end
    local function slider(title, min, max, step, get, set, suffix)
        local f = card(56)
        local tl = lbl(f, title, 13, C.Text, Enum.Font.GothamSemibold)
        tl.Position = UDim2.fromOffset(12, 6); tl.Size = UDim2.new(1, -100, 0, 18)
        local vl = lbl(f, "", 12, C.Accent, Enum.Font.GothamBold, Enum.TextXAlignment.Right)
        vl.Position = UDim2.new(1, -92, 0, 6); vl.Size = UDim2.fromOffset(80, 18)
        local track_ = mk("Frame", { Position = UDim2.new(0, 12, 0, 38), Size = UDim2.new(1, -24, 0, 6),
            BackgroundColor3 = C.Panel3, BorderSizePixel = 0 }, f)
        round(track_, 3)
        local fill = mk("Frame", { Size = UDim2.new(0, 0, 1, 0), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0 }, track_)
        round(fill, 3); gradient(fill, 0)
        local knob = mk("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(14, 14),
            Position = UDim2.new(0, 0, 0.5, 0), BackgroundColor3 = C.Text, BorderSizePixel = 0, ZIndex = 3 }, track_)
        round(knob, 7)
        mk("UIStroke", { Color = C.Accent, Thickness = 2 }, knob)
        local hit = mk("TextButton", { BackgroundTransparency = 1, Text = "", Position = UDim2.fromOffset(0, 28),
            Size = UDim2.new(1, 0, 0, 26) }, f)
        local function refresh()
            local v = get()
            local a = math.clamp((v - min) / (max - min), 0, 1)
            fill.Size = UDim2.new(a, 0, 1, 0); knob.Position = UDim2.new(a, 0, 0.5, 0)
            vl.Text = tostring(v) .. (suffix or "")
        end
        local function fromX(x)
            local w = track_.AbsoluteSize.X
            if w <= 0 then return end
            local a = math.clamp((x - track_.AbsolutePosition.X) / w, 0, 1)
            local v = min + a * (max - min)
            v = math.clamp(math.floor(v / step + 0.5) * step, min, max)
            v = math.floor(v * 10000 + 0.5) / 10000
            if v ~= get() then set(v); refresh(); forceScan = true end
        end
        hit.InputBegan:Connect(function(i)
            if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
                activeSlider = fromX; fromX(i.Position.X)
            end
        end)
        refresh()
    end
    local function segmented(title, options, get, set)
        local f = card(60)
        local t = lbl(f, title, 13, C.Text, Enum.Font.GothamSemibold)
        t.Position = UDim2.fromOffset(12, 6); t.Size = UDim2.new(1, -24, 0, 18)
        local holder = mk("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(12, 28), Size = UDim2.new(1, -24, 0, 26) }, f)
        mk("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, holder)
        local btns = {}
        local function paint()
            for val, b in pairs(btns) do
                local on = (val == get())
                b.BackgroundColor3 = on and C.Accent or C.Panel2
                b.TextColor3 = on and Color3.fromRGB(24, 12, 2) or C.Text
            end
        end
        for i, opt in ipairs(options) do
            local b = mk("TextButton", { LayoutOrder = i, Size = UDim2.new(1 / #options, -4, 1, 0), Text = opt[2],
                TextSize = 12, Font = Enum.Font.GothamBold, AutoButtonColor = false, BackgroundColor3 = C.Panel2 }, holder)
            round(b, 7)
            b.Activated:Connect(function() set(opt[1]); save(); paint() end)
            btns[opt[1]] = b
        end
        paint()
    end

    -- ----- страницы -----
    local pages = {}
    local parentOf = { esp_players = "esp", esp_zombies = "esp", ores = "esp", aim_cfg = "aim" }
    local sideBtns = {}

    local function backButton(page)
        button("←  Назад", function() showPage(page) end)
    end
    local function aimFovControls()
        toggleRow("Показывать круг FOV", "круг захвата вокруг прицела", function() return S.aim.showFov end, function(v) S.aim.showFov = v end)
        slider("Радиус захвата", 10, 400, 5, function() return S.aim.fov end, function(v) S.aim.fov = v end, " px")
    end
    local function aimSmoothControl()
        slider("Плавность (1 = приклеить)", 0.005, 1, 0.005, function() return S.aim.smooth end, function(v) S.aim.smooth = v end)
    end
    local function entityToggles(cfg)
        toggleRow("Бокс", "рамка вокруг цели", function() return cfg().box end, function(v) cfg().box = v end)
        toggleRow("Ник", "имя над головой", function() return cfg().name end, function(v) cfg().name = v end)
        toggleRow("Дистанция", "расстояние под целью", function() return cfg().dist end, function(v) cfg().dist = v end)
        toggleRow("HP", "полоса здоровья слева", function() return cfg().hp end, function(v) cfg().hp = v end)
        toggleRow("Трейсер", "линия от низа экрана", function() return cfg().tracer end, function(v) cfg().tracer = v end)
    end

    pages.esp = function()
        section("ОБЪЕКТЫ (обводка — квадрат)")
        toggleRow("Сундуки", "все сундуки", function() return S.esp.chest end, function(v) S.esp.chest = v end)
        toggleRow("Сейфы и железный ящик", "фиолетовый / серый", function() return S.esp.safe end, function(v) S.esp.safe = v end)
        toggleRow("Бочки", "подсветка бочек", function() return S.esp.barrel end, function(v) S.esp.barrel = v end)
        toggleRow("Руда", "⚙ — типы; у каждой свой цвет", function() return S.esp.ore end, function(v) S.esp.ore = v end, "ores")
        toggleRow("Деревья", "подсветка деревьев", function() return S.esp.tree end, function(v) S.esp.tree = v end)
        slider("Дальность объектов", 100, 2000, 100, function() return S.esp.maxDistance end, function(v) S.esp.maxDistance = v end, " м")
        section("СУЩЕСТВА")
        toggleRow("ESP игроков", "⚙ — что показывать", function() return S.players.enabled end, function(v) S.players.enabled = v end, "esp_players")
        toggleRow("ESP зомби", "⚙ — что показывать", function() return S.zombies.enabled end, function(v) S.zombies.enabled = v end, "esp_zombies")
    end

    pages.esp_players = function()
        backButton("esp")
        section("ESP ИГРОКОВ — ЧТО ПОКАЗЫВАТЬ")
        toggleRow("Включить ESP игроков", "главный переключатель", function() return S.players.enabled end, function(v) S.players.enabled = v end)
        entityToggles(function() return S.players end)
        slider("Макс. дистанция", 100, 3000, 100, function() return S.players.maxDistance end, function(v) S.players.maxDistance = v end, " м")
    end

    pages.esp_zombies = function()
        backButton("esp")
        section("ESP ЗОМБИ — ЧТО ПОКАЗЫВАТЬ")
        toggleRow("Включить ESP зомби", "все NPC с Humanoid (не игроки)", function() return S.zombies.enabled end, function(v) S.zombies.enabled = v end)
        entityToggles(function() return S.zombies end)
        slider("Макс. дистанция", 100, 3000, 100, function() return S.zombies.maxDistance end, function(v) S.zombies.maxDistance = v end, " м")
    end

    pages.ores = function()
        backButton("esp")
        section("ТИПЫ РУДЫ")
        toggleRow("Руда в ESP", "главный переключатель", function() return S.esp.ore end, function(v) S.esp.ore = v end)
        for _, ore in ipairs(ORE_TYPES) do
            toggleRow(ore.label, nil, function() return S.ores[ore.id] end, function(v) S.ores[ore.id] = v end)
        end
    end

    pages.aim = function()
        section("АИМБОТ (удержание ПКМ)")
        toggleRow("Аимбот", "⚙ — точка, метод, проверки", function() return S.aim.enabled end, function(v) S.aim.enabled = v end, "aim_cfg")
        aimSmoothControl()
        section("FOV ЗАХВАТА")
        aimFovControls()
    end

    pages.aim_cfg = function()
        backButton("aim")
        section("НАСТРОЙКИ АИМА")
        toggleRow("Аимбот", "наведение при удержании ПКМ", function() return S.aim.enabled end, function(v) S.aim.enabled = v end)
        segmented("Точка прицеливания", { { "head", "Голова" }, { "body", "Корпус" } }, function() return S.aim.part end, function(v) S.aim.part = v end)
        segmented("Метод наводки", { { "camera", "Камера" }, { "mouse", "Мышь" } }, function() return S.aim.method end, function(v) S.aim.method = v end)
        aimSmoothControl()
        aimFovControls()
        toggleRow("Проверка стен", "не целиться через преграды", function() return S.aim.wallCheck end, function(v) S.aim.wallCheck = v end)
        toggleRow("Игнор друзей", "не целиться в друзей", function() return S.aim.friendCheck end, function(v) S.aim.friendCheck = v end)
        toggleRow("Упреждение", "поправка на скорость цели", function() return S.aim.predict end, function(v) S.aim.predict = v end)
        toggleRow("Авто-удар", "бить инструментом при наведении", function() return S.aim.autoHit end, function(v) S.aim.autoHit = v end)
    end

    pages.visual = function()
        section("ОБЗОР")
        toggleRow("FOV экрана", "шире угол обзора — видно больше вокруг", function() return S.visual.fovEnabled end, function(v) S.visual.fovEnabled = v end)
        slider("Угол обзора", 70, 120, 1, function() return S.visual.fov end, function(v) S.visual.fov = v end, "°")
        section("ОСВЕЩЕНИЕ")
        toggleRow("Без тумана", "отключить туман", function() return S.visual.noFog end, function(v) S.visual.noFog = v end)
        toggleRow("Без темноты", "яркое освещение", function() return S.visual.noDark end, function(v) S.visual.noDark = v end)
    end

    pages.friends = function()
        section("ДРУЗЬЯ")
        info("Авто-добавление", "друзья Roblox добавляются автоматически")
        button("Очистить список друзей", function() clearFriends(); showPage("friends") end, C.Bad)
        section("ИГРОКИ НА СЕРВЕРЕ")
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= player then
                local fr = isFriend(p)
                local f = card(46)
                local t = lbl(f, p.DisplayName, 13, C.Text, Enum.Font.GothamMedium)
                t.Position = UDim2.fromOffset(12, 0); t.Size = UDim2.new(1, -190, 1, 0)
                local st = lbl(f, fr and "ДРУГ" or "—", 11, fr and C.Friend or C.Muted, Enum.Font.GothamBold)
                st.Position = UDim2.new(1, -170, 0, 0); st.Size = UDim2.fromOffset(50, 46)
                local b = mk("TextButton", { Size = UDim2.fromOffset(100, 28), AnchorPoint = Vector2.new(1, 0.5),
                    Position = UDim2.new(1, -10, 0.5, 0), BackgroundColor3 = fr and C.Bad or C.AccentDark,
                    Text = fr and "УДАЛИТЬ" or "ДОБАВИТЬ", TextColor3 = C.Text, TextSize = 11,
                    Font = Enum.Font.GothamBold, AutoButtonColor = false }, f)
                round(b, 7)
                b.Activated:Connect(function()
                    if isFriend(p) then removeFriend(p) else addFriend(p) end
                    showPage("friends")
                end)
            end
        end
    end

    pages.tp = function()
        section("ПОЛЁТ")
        slider("Скорость полёта", 14, 140, 2, function() return S.misc.flySpeed end, function(v) S.misc.flySpeed = v end)
        button("Остановить полёт", function() cancelFlight() end)
        section("СТЕНА")
        segmented("Сторона", { { "N", "N" }, { "S", "S" }, { "E", "E" }, { "W", "W" } }, function() return S.misc.wall end, function(v) S.misc.wall = v end)
        button("Телепорт к стене", function()
            local hrp = getRoot()
            if not hrp then return end
            local parts = nearbyParts(400)
            local best, bd
            if parts then
                for _, o in ipairs(parts) do
                    if o.Parent then
                        local n = chainName(o)
                        if kw(n, WALL_KW) and hasToken(n, WALL_DIRS[S.misc.wall]) then
                            local d = (o.Position - hrp.Position).Magnitude
                            if not bd or d < bd then best, bd = o, d end
                        end
                    end
                end
            end
            if best then task.spawn(flyTo, best.Position + Vector3.new(0, 2.2, 0), S.misc.flySpeed)
            else toast("стена не найдена рядом", C.Bad) end
        end)
        section("БЛИЖАЙШЕЕ")
        local function tpReg(cats, nm)
            return function()
                local pos, bd = nearestRegistry(cats)
                if pos then
                    toast(string.format("%s · %.0f", nm, bd), C.Accent)
                    task.spawn(flyTo, pos + Vector3.new(0, 3, 0), S.misc.flySpeed)
                elseif registryState == 1 then toast("идёт индексация карты, повтори через пару секунд", C.Accent)
                else toast(nm .. ": не найдено", C.Bad) end
            end
        end
        button("Магазин / верстак", function()
            local best, bd = nearestByKeywords(SELL_KW, 800)
            if best then
                toast(string.format("Магазин · %.0f", bd), C.Accent)
                task.spawn(flyTo, best.Position + Vector3.new(0, 2.2, 0), S.misc.flySpeed)
            else toast("Магазин: не найдено рядом", C.Bad) end
        end)
        button("Ближайший сундук", tpReg({ chest = true }, "Сундук"))
        button("Ближайшая руда", tpReg({ ore = true }, "Руда"))
        button("Ближайшее дерево", tpReg({ tree = true }, "Дерево"))
    end

    pages.settings = function()
        section("СОХРАНЕНИЕ")
        if HAS_FS then info("Настройки сохраняются", FILE, C.Accent)
        else info("Сохранение недоступно", "executor без writefile/readfile", C.Bad) end
        section("ПРОЧЕЕ")
        toggleRow("Анти-AFK", "не кикает за простой", function() return S.misc.antiAfk end, function(v) S.misc.antiAfk = v end)
        button("Отладка: имена объектов рядом (F9)", function()
            local parts = nearbyParts(60)
            if not parts then toast("нет персонажа", C.Bad); return end
            local seen, out = {}, {}
            for _, p in ipairs(parts) do
                local n = chainName(p)
                if not seen[n] then seen[n] = true; out[#out + 1] = n end
            end
            table.sort(out)
            print("[СТЕНЫ] объекты в радиусе 60 (" .. #out .. "):")
            for i = 1, math.min(#out, 80) do print("  " .. out[i]) end
            toast("имена выведены в консоль F9", C.Accent)
        end)
        button("Сбросить настройки", function()
            local fresh = deepCopy(DEFAULTS)
            fresh.friends = nil
            for k, v in pairs(fresh) do S[k] = v end
            forceScan = true; save(); showPage("settings"); toast("настройки сброшены", C.Accent)
        end, C.Bad)
        section("О СКРИПТЕ")
        info("Клавиши", "RShift — меню · ПКМ — аим")
        info("Telegram", "@" .. TG, C.Accent)
        button("Копировать ссылку TG", function()
            if type(setclipboard) == "function" then setclipboard("https://t.me/" .. TG); toast("скопировано", C.Accent)
            else toast("@" .. TG, C.Accent) end
        end)
        button("Выгрузить скрипт", function() genv.StenyUnload() end, C.Bad)
    end

    local SIDE = { { "esp", "ESP" }, { "aim", "АИМ" }, { "visual", "ВИЗУАЛ" }, { "friends", "ДРУЗЬЯ" },
                   { "tp", "ТЕЛЕПОРТ" }, { "settings", "НАСТРОЙКИ" } }
    local function paintSide(b, on)
        b.BackgroundColor3 = on and Color3.new(1, 1, 1) or C.Panel
        b.Gradient.Enabled = on
        b.TextColor3 = on and Color3.new(1, 1, 1) or C.Muted
    end
    for i, s in ipairs(SIDE) do
        local b = mk("TextButton", { LayoutOrder = i, Size = UDim2.new(1, 0, 0, 36), Text = s[2], TextSize = 13,
            Font = Enum.Font.GothamBold, AutoButtonColor = false, BackgroundColor3 = C.Panel }, side)
        round(b, 8)
        local g = gradient(b, 0); g.Name = "Gradient"; g.Enabled = false
        b.Activated:Connect(function() showPage(s[1]) end)
        sideBtns[s[1]] = b
    end

    showPage = function(id)
        activeSlider = nil
        for _, c in ipairs(body:GetChildren()) do
            if not c:IsA("UIListLayout") and not c:IsA("UIPadding") then c:Destroy() end
        end
        layoutOrder = 0
        body.CanvasPosition = Vector2.new(0, 0)
        local top = parentOf[id] or id
        for tid, b in pairs(sideBtns) do paintSide(b, tid == top) end
        local fn = pages[id]
        if fn then
            local ok, err = pcall(fn)
            if not ok then warn("[СТЕНЫ] страница " .. id .. ": " .. tostring(err)) end
        end
    end

    -- свернуть
    local minimized = false
    minimize.Activated:Connect(function()
        minimized = not minimized
        body.Visible = not minimized; side.Visible = not minimized
        main.Size = UDim2.fromOffset(600, minimized and 47 or 420)
        minimize.Text = minimized and "+" or "—"
    end)

    -- перетаскивание окна
    track(header.InputBegan:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
            dragging = true; dragStart = i.Position; dragPos = main.Position
        end
    end))

    showPage("esp")
end

-- общие обработчики ввода
track(UIS.InputChanged:Connect(function(i)
    local t = i.UserInputType
    if t == Enum.UserInputType.MouseMovement or t == Enum.UserInputType.Touch then
        if activeSlider then activeSlider(i.Position.X) end
        if dragging and main then
            local d = i.Position - dragStart
            main.Position = UDim2.new(dragPos.X.Scale, dragPos.X.Offset + d.X, dragPos.Y.Scale, dragPos.Y.Offset + d.Y)
        end
    end
end))
track(UIS.InputBegan:Connect(function(i, proc)
    if i.UserInputType == Enum.UserInputType.MouseButton2 then aimHolding = true end
    if proc then return end
    if i.KeyCode == MENU_KEY then menuGui.Enabled = not menuGui.Enabled end
end))
track(UIS.InputEnded:Connect(function(i)
    local t = i.UserInputType
    if t == Enum.UserInputType.MouseButton2 then aimHolding = false end
    if t == Enum.UserInputType.MouseButton1 or t == Enum.UserInputType.Touch then
        dragging = false
        if activeSlider then activeSlider = nil; save() end
    end
end))
track(UIS.WindowFocusReleased:Connect(function() aimHolding = false; dragging = false end))

-- ==================== ЗАПУСК ====================
local okBuild, errBuild = xpcall(buildMenu, function(e) return tostring(e) .. "\n" .. debug.traceback() end)
if not okBuild then warn("[СТЕНЫ] ОШИБКА МЕНЮ: " .. tostring(errBuild)) end
menuGui.Parent = root

-- поиск объектов: раз в 0.8 с или сразу после переключения настроек
task.spawn(function()
    while alive do
        guard("scan", scanObjects)
        local t = 0
        while alive and t < 0.8 and not forceScan do t = t + task.wait(0.1) end
        forceScan = false
    end
end)
task.spawn(function()
    while alive do
        guard("zombies", refreshZombies)
        task.wait(0.35)
    end
end)
track(RunService.RenderStepped:Connect(function()
    guard("visual", visualTick)
    guard("players", updatePlayers)
    guard("zombieDraw", updateZombies)
    guard("objDraw", updateObjOverlay)
end))
RunService:BindToRenderStep("StenyAim", Enum.RenderPriority.Camera.Value + 1, function(dt)
    guard("aim", aimStep, dt)
end)

genv.StenyUnload = function()
    alive = false
    pcall(function() RunService:UnbindFromRenderStep("StenyAim") end)
    for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
    conns = {}
    cancelFlight()
    restoreVisuals()
    saveNow()
    clearObjOverlay(); clearPlayerEsp(); clearZombieEsp()
    pcall(function() espGui:Destroy() end)
    pcall(function() menuGui:Destroy() end)
    genv.StenyUnload = nil
    print("[СТЕНЫ] выгружен")
end

print("[СТЕНЫ " .. VERSION .. "] запущен · RShift меню · ПКМ аим · TG @" .. TG)
