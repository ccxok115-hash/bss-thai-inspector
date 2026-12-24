--====================================================================
-- ผึ้งไทย Inspector v6.3 (Strict Category Icons + Deep Beequip Sync + Buff Monitor | 100% Offline)
-- v6.3: แยกหมวดรูปไอคอนชัดเจน (bee/gear/beequip/amulet/item/buff) เลิกรูปหลง/สลับข้ามหมวด
--       + สแกน Beequip ทั้งที่ใส่บนผึ้งและในกล่องครบขึ้น (dynamic cache keys + Honeycomb sync + GUI แยก Equipped/Stored)
-- v6.2: เพิ่มระบบจับเวลาความต่อเนื่องบัพจริง (Uptime %, จำนวนหลุด, ช่วงขาดนานสุด, Stack เฉลี่ย,
--       Honey/ชม., ตรวจจับจังหวะหลุดทุ่ง/รีเซ็ตบัพ) + ปุ่มคัดลอกผลวนบัพส่งให้ AI
-- v6.1: ดีไซน์ใหม่สไตล์ Atlas v1.0 (หัวสีน้ำเงินกรมท่า #25467A + ธีมดำแมตต์ #141517)
--       + ดึงรูป rbxassetid:// ของจริงจากในเกม (Gear / Beequip / สร้อย / ผึ้ง / คลัง / บัพ TileGrid)
-- Bee Swarm Simulator | ภาษาไทย 100% | รันในเครื่องอย่างเดียว (ไม่ออกออนไลน์)
-- เปิดคู่กับ Atlas ได้เลยไม่ชนกัน! ไม่ออกเน็ต / ไม่มีรีโมต / ไม่เดิน / ไม่แก้ไขเกม
--
-- v6.0 แก้ครบทุกจุดที่พบจากรายงานจริงของ M_OUOM:
--   1. อ่าน 2D Honeycomb[col][row] (5x10) จาก ClientStatCache จริง!
--      -> ได้ Gifted, เลเวล, Mutation และ Beequip ประจำตัวผึ้งครบทุกช่อง!
--   2. อ่าน Beequip จาก Toys / EquippedToys / ToyCase / Beequips / BeequipCase
--      + กรองข้อความคำอธิบายขยะ (Keeps some sugar...) และคำว่า Equipped ออก
--   3. แก้ Boots รองรับ EquippedShoes / EquippedBoot / Character:GetDescendants()
--   4. FormatModifierEntry ใหม่: ตัดบรรทัดซ้ำ +0.05 Value ทิ้งทั้งหมด + ให้คะแนน SSA แม่นยำ
--      (นับ BeeAbilityRate / BaseProductionRate / PollenBonus Blue เป็น 5/5!)
--   5. Debug Keys ใหม่: ส่องคีย์ตัวอย่าง 1 ช่อง Honeycomb[1][1] และ 1 ชิ้น Toys/Beequips
--====================================================================

-- ===== Clean Re-execution Guard =====
local env = (type(getgenv) == "function" and getgenv()) or _G
if type(env.BSS_ThaiHub_Cleanup) == "function" then
    pcall(env.BSS_ThaiHub_Cleanup)
end

-- ===== Services (Read-Only & Offline) =====
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local CoreGui = game:GetService("CoreGui")

local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")

-- ===== Module Tables =====
local Const = {}
local State = {}
local Core = {}
local Scan = {}
local Audit = {}
local Report = {}
local Monitor = {}
local UI = {}

-- ===== Constants =====
Const.VERSION = "6.3"

Const.KNOWN_GEAR = {
    Masks = { "Diamond Mask", "Demon Mask", "Gummy Mask", "Bubble Mask", "Fire Mask", "Honey Mask", "Beekeeper's Mask", "Helmet", "Propeller Hat" },
    Bags = { "Coconut Canister", "Porcelain Port-O-Hive", "Blue Port-O-Hive", "Red Port-O-Hive", "Port-O-Hive", "Mega-Jug", "Compressor", "Elite Barrel", "Barrel", "Canister", "Backpack", "Pouch" },
    Boots = { "Gummy Boots", "Coconut Clogs", "Beekeeper's Boots", "Hiking Boots", "Basic Boots" },
    Belts = { "Petal Belt", "Honeycomb Belt", "Mondo Belt Bag", "Belt Bag", "Belt Pocket" },
    LeftGuards = { "Cobalt Guard", "Blue Guard", "Bucko Guard", "Looker Guard", "Brave Guard" },
    RightGuards = { "Crimson Guard", "Red Guard", "Riley Guard", "Hasty Guard", "Bomber Guard" },
    Gliders = { "Glider", "Parachute" },
    Sprinklers = { "The Supreme Saturator", "Supreme Saturator", "Diamond Drenchers", "Golden Gushers", "Silver Soakers", "Basic Sprinkler" },
}

Const.BEE_COLORS = {
    Blue = { Bubble = true, Bucko = true, Cobalt = true, Cool = true, Diamond = true, Frosty = true, Ninja = true, Buoyant = true, Tadpole = true },
    Red = { Brave = true, Crimson = true, Demon = true, Fire = true, Rad = true, Rascal = true, Riley = true, Shy = true, Precise = true, Spicy = true },
    Event = { Bear = true, Cobalt = true, Crimson = true, Digital = true, Festive = true, Gummy = true, Photon = true, Puppy = true, Tabby = true, Vicious = true, Windy = true },
    Mythic = { Buoyant = true, Tadpole = true, Precise = true, Spicy = true, Vector = true, Fuzzy = true },
}

Const.BLUE_KEY_GIFTED = { "Basic", "Bubble", "Bucko", "Cool", "Diamond", "Frosty", "Looker", "Bumble", "Commander", "Stubborn", "Fuzzy", "Tadpole", "Buoyant", "Bear", "Festive", "Gummy", "Tabby", "Vicious" }
Const.RED_KEY_GIFTED = { "Basic", "Brave", "Fire", "Rad", "Riley", "Shy", "Looker", "Commander", "Stubborn", "Fuzzy", "Vector", "Precise", "Spicy", "Bear", "Crimson", "Digital", "Festive", "Gummy", "Photon", "Tabby" }

Const.PASSIVE_KEYWORDS = { "Pop Star", "Star Shower", "Guiding Star", "Scorching Star", "Star Saw", "Gummy Star" }

-- Supports BOTH display names AND BSS internal ClientStatCache modifier names!
Const.SSA_BLUE_BIS = {
    { Name = "Blue Pollen", Keys = { "blue pollen", "bluepollen" } },
    { Name = "Convert Rate", Keys = { "convert rate", "baseproductionrate", "productionrate" } },
    { Name = "Bee Ability Rate", Keys = { "bee ability rate", "beeabilityrate" } },
    { Name = "Critical Chance", Keys = { "critical chance", "criticalchance" } },
    { Name = "Pollen", Keys = { "pollenbonus", "allpollen", " pollen" } },
}

Const.SSA_RED_BIS = {
    { Name = "Red Pollen", Keys = { "red pollen", "redpollen" } },
    { Name = "Instant Conversion", Keys = { "instant conversion", "pollenconversion", "instantconversion" } },
    { Name = "Bee Ability Rate", Keys = { "bee ability rate", "beeabilityrate" } },
    { Name = "Critical Chance", Keys = { "critical chance", "criticalchance" } },
    { Name = "Pollen", Keys = { "pollenbonus", "allpollen", " pollen" } },
}

Const.MOD_LABELS = {
    ContainerSpaceMultiplier = "Capacity",
    ContainerSpace = "Capacity",
    BaseProductionRate = "Convert Rate",
    BaseConversionRate = "Convert Rate At Hive",
    BeeAbilityRate = "Bee Ability Rate",
    CriticalChance = "Critical Chance",
    CriticalPower = "Critical Power",
    PollenBonus = "Pollen",
    PollenConversion = "Instant Conversion",
    TreatBondMultiplier = "Bond From Treats",
    BattleBondMultiplier = "Bond From Battle",
    BeeAttack = "Bee Attack",
    BeeAttackMultiplier = "Bee Attack %",
    GooAmount = "Goo",
    PlayerAbility = "Passive",
}

Const.AMULET_ORDER = { "Star", "Ant", "Moon", "KingBeetle", "StumpSnail", "StickBug", "Robo" }
Const.AMULET_TITLES = {
    Star = "Star Amulet (ดาว)",
    Ant = "Ant Amulet (มด)",
    Moon = "Moon Amulet (จันทร์)",
    KingBeetle = "King Beetle (ด้วง)",
    StumpSnail = "Shell/Stump (หอย)",
    StickBug = "Stick Bug (ตั๊กแตน)",
    Robo = "Cog/Robo (โรโบ)",
}

Const.INV_CATEGORIES = {
    { Key = "Basic", Title = "🎫 ตั๋ว & พื้นฐาน", Items = { "Ticket", "RoyalJelly", "StarJelly", "Gumdrops", "Stinger", "StarTreat", "AntPass", "RoboPass", "Micro-Converter", "CloudVial" } },
    { Key = "Craft", Title = "🧪 วัสดุคราฟต์ & แว็กซ์", Items = { "BlueExtract", "RedExtract", "Oil", "Enzymes", "Glue", "TropicalDrink", "Glitter", "SuperSmoothie", "PurplePotion", "SoftWax", "HardWax", "SwirledWax", "CausticWax", "Turpentine", "MagicBean", "FieldDice", "SmoothDice", "LoadedDice", "MarshmallowBee", "Coconut" } },
    { Key = "Eggs", Title = "🥚 ไข่", Items = { "MythicEgg", "StarEgg", "DiamondEgg", "GoldEgg", "SilverEgg", "BasicEgg", "GiftedDiamondEgg", "GiftedGoldEgg", "GiftedSilverEgg" } },
    { Key = "Treats", Title = "🍓 ผลไม้/ขนม & อีเวนต์", Items = { "Treat", "Blueberry", "Strawberry", "Pineapple", "SunflowerSeed", "Bitterberry", "Neonberry", "MoonCharm", "GingerbreadBear", "AgedGingerbreadBear", "Snowflake", "Honeysuckle", "Whirligig", "FestiveBean", "AtomicTreat" } },
    { Key = "Drives", Title = "💾 Drives (Robo/Digital)", Items = { "RedDrive", "BlueDrive", "WhiteDrive", "GlitchedDrive" } },
}

Const.RECIPES = {
    { Name = "Tide Popper", Slot = "Collector", Need = { BlueExtract = 1500, TropicalDrink = 150, SwirledWax = 75, SuperSmoothie = 50, Turpentine = 3 } },
    { Name = "Dark Scythe", Slot = "Collector", Need = { RedExtract = 1500, Stinger = 150, SwirledWax = 75, SuperSmoothie = 50, Turpentine = 3 } },
    { Name = "Gummyballer", Slot = "Collector", Need = { Glue = 1500, Gumdrops = 2000, CausticWax = 50, SuperSmoothie = 50, Turpentine = 5 } },
    { Name = "Gummy Boots", Slot = "Boots", Need = { Glue = 500, RedExtract = 250, BlueExtract = 250, Glitter = 250 } },
    { Name = "Petal Belt", Slot = "Belt", Need = { Glitter = 100, Glue = 50, StarJelly = 25 } },
    { Name = "Diamond Mask", Slot = "Hat", Need = { BlueExtract = 250, Oil = 150, Glitter = 100, DiamondEgg = 5 } },
    { Name = "Demon Mask", Slot = "Hat", Need = { Stinger = 500, RedExtract = 250, Enzymes = 150, Glue = 100 } },
    { Name = "Coconut Canister", Slot = "Container", Need = { TropicalDrink = 150, RedExtract = 150, BlueExtract = 150, Coconut = 250 } },
}

Const.NECTAR_NAMES = { "Comforting", "Motivating", "Satisfying", "Refreshing", "Invigorating" }

-- ===== State =====
State = {
    Alive = true,
    Connections = {},
    UIScale = 1.0,
    SelectedHiveOwner = "ฉันเอง (LocalPlayer)",
    Data = nil,
    StatFilter = "",
    InvFilter = "",
    LastLog = "พร้อมสแกน (ออฟไลน์ & อ่านอย่างเดียว 100%)",
    Gui = nil,
    MainFrame = nil,
    MiniPill = nil,
    MainScale = nil,
    PillScale = nil,
    ReportBox = nil,
    Labels = {},
    Containers = {},
    Icons = { bee = {}, gear = {}, beequip = {}, amulet = {}, item = {}, buff = {} },
    IconCount = 0,
    GlobalFilter = "",
    ActiveTab = "สรุปรวม",
    IconToName = {},
    BuffMon = {
        Running = true,
        StartedAt = os.clock(),
        Ticks = 0,
        StartHoney = nil,
        LastHoney = 0,
        HoneyGained = 0,
        BagSum = 0,
        BagMax = 0,
        LastBagPct = 0,
        HasBalloonTicks = 0,
        LastActiveCount = 0,
        CrashCount = 0,
        CrashLog = {},
        Buffs = {},
        Order = {},
        NextIdx = 0,
    },
}

-- ===== Core Utilities =====
function Core.AddConn(c)
    table.insert(State.Connections, c)
    return c
end

function Core.FormatNum(n)
    n = tonumber(n) or 0
    local neg = n < 0
    n = math.abs(n)
    local out
    if n >= 1e15 then out = string.format("%.2fQ", n / 1e15)
    elseif n >= 1e12 then out = string.format("%.2fT", n / 1e12)
    elseif n >= 1e9 then out = string.format("%.2fB", n / 1e9)
    elseif n >= 1e6 then out = string.format("%.2fM", n / 1e6)
    elseif n >= 1e3 then out = string.format("%.1fK", n / 1e3)
    else out = string.format("%.0f", n) end
    return neg and ("-" .. out) or out
end

function Core.FormatDuration(sec)
    sec = math.max(0, math.floor(tonumber(sec) or 0))
    local d = math.floor(sec / 86400)
    local h = math.floor((sec % 86400) / 3600)
    local m = math.floor((sec % 3600) / 60)
    if d > 0 then return string.format("%dว. %dชม. %dน.", d, h, m) end
    if h > 0 then return string.format("%dชม. %dน.", h, m) end
    return string.format("%dน.", m)
end

function Core.Trim(s)
    s = tostring(s or "")
    s = string.gsub(s, "^%s+", "")
    s = string.gsub(s, "%s+$", "")
    return s
end

function Core.SafeNum(v)
    if type(v) == "number" then return v end
    if type(v) == "string" then
        return tonumber((string.gsub(v, ",", "")))
    end
    return nil
end

function Core.SortedKeys(tbl)
    local ks = {}
    if type(tbl) == "table" then
        for k in pairs(tbl) do table.insert(ks, tostring(k)) end
        table.sort(ks)
    end
    return ks
end

function Core.NormalizeKey(s)
    return (string.gsub(string.lower(tostring(s or "")), "[^a-z0-9]", ""))
end

function Core.ExtractAssetId(val)
    if type(val) == "number" then
        if val > 10000 and val == math.floor(val) then
            return "rbxassetid://" .. tostring(val)
        end
        return ""
    end
    if type(val) ~= "string" then return "" end
    local s = Core.Trim(val)
    if s == "" then return "" end
    if string.sub(s, 1, 13) == "rbxassetid://" then
        local id = string.match(s, "rbxassetid://(%d+)")
        return (id and tonumber(id) and tonumber(id) > 1000) and ("rbxassetid://" .. id) or ""
    end
    if string.sub(s, 1, 11) == "rbxasset://" then
        return s
    end
    local qid = string.match(s, "asset/%?id=(%d+)") or string.match(s, "id=(%d+)")
    if qid and tonumber(qid) and tonumber(qid) > 1000 then
        return "rbxassetid://" .. qid
    end
    if string.match(s, "^%d+$") and tonumber(s) and tonumber(s) > 10000 then
        return "rbxassetid://" .. s
    end
    return ""
end

local ICON_STOPWORDS = {
    icon = true, image = true, thumbnail = true, texture = true, sprite = true, decal = true,
    faceicon = true, portrait = true, img = true, assetid = true, bg = true, background = true,
    border = true, frame = true, glow = true, outline = true, shadow = true, star = true,
    check = true, equip = true, unequip = true, equipped = true, storage = true, stored = true,
    case = true, buy = true, owned = true, max = true, close = true, back = true,
    blue = true, red = true, white = true, common = true, rare = true, epic = true,
    legendary = true, mythic = true, event = true, gifted = true, level = true, stats = true,
    info = true, wax = true, locked = true, active = true, use = true, feed = true,
    craft = true, upgrade = true, button = true, slot = true, row = true, item = true,
    tile = true, icontile = true, content = true, header = true, list = true, grid = true,
    scroll = true, menu = true, panel = true, title = true, label = true, count = true,
    discard = true, delete = true, rename = true, lock = true, capacity = true, none = true,
}

function Core.IsBadIconKey(rawKey)
    local nk = Core.NormalizeKey(rawKey)
    if #nk < 2 then return true end
    if ICON_STOPWORDS[nk] then return true end
    if string.match(nk, "^%d+$") then return true end
    return false
end

function Core.IsGoodGuiIcon(obj)
    if not obj or not (obj:IsA("ImageLabel") or obj:IsA("ImageButton")) then return false end
    if not obj.Image or obj.Image == "" then return false end
    if obj.ScaleType == Enum.ScaleType.Slice then return false end
    local okSz, sz = pcall(function() return obj.AbsoluteSize end)
    if okSz and sz and sz.X > 0 and sz.Y > 0 then
        if sz.X < 16 or sz.Y < 16 or sz.X > 136 or sz.Y > 136 then return false end
        local ratio = math.max(sz.X / sz.Y, sz.Y / sz.X)
        if ratio > 2.2 then return false end
    end
    return true
end

function Core.RegisterIcon(rawKey, rawVal, category, overwrite)
    local id = Core.ExtractAssetId(rawVal)
    if id == "" then return false end
    if Core.IsBadIconKey(rawKey) then return false end
    local cat = (category and State.Icons[category]) and category or "item"
    local nk = Core.NormalizeKey(rawKey)
    local bucket = State.Icons[cat]

    local cleanName = Core.Trim(tostring(rawKey or ""))
    if #cleanName >= 3 and #cleanName <= 36 then
        local prev = State.IconToName[id]
        if cat == "buff" then
            if not prev or not string.find(prev, " ", 1, true) then
                State.IconToName[id] = cleanName
            end
        elseif not prev then
            State.IconToName[id] = cleanName
        end
    end

    if overwrite or not bucket[nk] then
        local isNew = (bucket[nk] == nil)
        bucket[nk] = id
        if isNew then State.IconCount = State.IconCount + 1 end
        return true
    end
    return false
end

function Core.ResolveIcon(name, kind)
    if type(name) ~= "string" then return "" end
    local trimmed = Core.Trim(name)
    if trimmed == "" or trimmed == "-" then return "" end
    local nk = Core.NormalizeKey(trimmed)
    if nk == "" then return "" end
    local cat = (kind and State.Icons[kind]) and kind or "item"
    local bucket = State.Icons[cat]

    -- Strict exact match inside the requested category ONLY (no cross-category bleed!)
    if bucket[nk] then return bucket[nk] end

    if cat == "bee" then
        local stripped = string.gsub(nk, "bee$", "")
        if stripped ~= "" and bucket[stripped] then return bucket[stripped] end
        if stripped ~= "" and bucket[stripped .. "bee"] then return bucket[stripped .. "bee"] end
    elseif cat == "amulet" then
        local amuAliases = {
            star = { "supremestaramulet", "diamondstaramulet", "goldstaramulet", "silverstaramulet", "bronzestaramulet", "staramulet" },
            ant = { "supremeantamulet", "diamondantamulet", "goldantamulet", "silverantamulet", "bronzeantamulet", "antamulet" },
            moon = { "moonamulet" },
            kingbeetle = { "kingbeetleamulet" },
            stumpsnail = { "supremeshellamulet", "diamondshellamulet", "goldshellamulet", "silvershellamulet", "bronzeshellamulet", "shellamulet", "stumpsnail" },
            stickbug = { "diamondstickbugamulet", "goldstickbugamulet", "silverstickbugamulet", "bronzestickbugamulet", "stickbugamulet", "stickbug" },
            robo = { "supremecogamulet", "diamondcogamulet", "goldcogamulet", "silvercogamulet", "bronzecogamulet", "cogamulet", "roboamulet" },
        }
        local list = amuAliases[nk]
        if list then
            for _, ak in ipairs(list) do
                if bucket[ak] then return bucket[ak] end
            end
        end
    elseif cat == "item" then
        if bucket[nk .. "egg"] then return bucket[nk .. "egg"] end
        local noEgg = string.gsub(nk, "egg$", "")
        if noEgg ~= nk and #noEgg >= 3 and bucket[noEgg] then return bucket[noEgg] end
    elseif cat == "gear" then
        if nk == "thesupremesaturator" and bucket["supremesaturator"] then return bucket["supremesaturator"] end
        if nk == "supremesaturator" and bucket["thesupremesaturator"] then return bucket["thesupremesaturator"] end
    end

    -- Never return a random substring match from another item/category
    return ""
end

function Core.FallbackMonogram(name)
    local clean = Core.Trim(tostring(name or "?"))
    if clean == "" or clean == "-" then return "?" end
    local w1, w2 = string.match(clean, "(%a)%a*%s+(%a)")
    if w1 and w2 then return string.upper(w1 .. w2) end
    return string.upper(string.sub(clean, 1, math.min(2, #clean)))
end

function Core.IsGenericTileName(s)
    local low = string.lower(Core.Trim(tostring(s or "")))
    return (low == "" or low == "icontile" or low == "tile" or low == "buff" or low == "frame" or low == "icon" or low == "content")
end

function Core.IdentifyBuffTile(tile, imgId, stackTxt)
    -- 1. Check Roblox Attributes / StringValues on the tile (100% read-only)
    local attrKeys = { "Buff", "BuffName", "Name", "Type", "Ability", "Title" }
    local found = ""
    pcall(function()
        if tile and type(tile.GetAttribute) == "function" then
            for _, ak in ipairs(attrKeys) do
                local v = tile:GetAttribute(ak)
                if type(v) == "string" and not Core.IsGenericTileName(v) then
                    found = Core.Trim(v)
                    return
                end
            end
        end
        if tile then
            for _, ak in ipairs(attrKeys) do
                local sv = tile:FindFirstChild(ak)
                if sv and sv:IsA("StringValue") and not Core.IsGenericTileName(sv.Value) then
                    found = Core.Trim(sv.Value)
                    return
                end
            end
        end
    end)
    if found ~= "" then return found end

    -- 2. Reverse icon lookup from live client atlas
    if imgId and imgId ~= "" and State.IconToName[imgId] then
        return State.IconToName[imgId]
    end

    -- 3. Non-generic tile.Name
    if tile and not Core.IsGenericTileName(tile.Name) then
        return Core.Trim(tile.Name)
    end

    -- 4. Unmistakable stack-pattern heuristics
    if stackTxt and stackTxt ~= "" then
        local num = tonumber(string.match(stackTxt, "([%d%.]+)"))
        if num then
            if string.find(stackTxt, "%.", 1, true) and num >= 1.0 and num <= 6.01 then
                return "Bubble Bloat"
            elseif not string.find(stackTxt, "%.", 1, true) and num >= 500 and num <= 1000 then
                return "Tabby Love"
            end
        end
    end

    return ""
end

function Core.WalkTable(tbl, maxDepth, fn, visited, depth)
    if type(tbl) ~= "table" then return end
    visited = visited or {}
    if visited[tbl] then return end
    visited[tbl] = true
    depth = depth or 0
    if depth > (maxDepth or 3) then return end
    for k, v in pairs(tbl) do
        fn(k, v, depth)
        if type(v) == "table" then
            Core.WalkTable(v, maxDepth, fn, visited, depth + 1)
        end
    end
end

function Core.ExtractPassivesFromText(text)
    local found, seen = {}, {}
    local norm = Core.NormalizeKey(text)
    if norm == "" then return found end
    for _, pk in ipairs(Const.PASSIVE_KEYWORDS) do
        if string.find(norm, Core.NormalizeKey(pk), 1, true) and not seen[pk] then
            seen[pk] = true
            table.insert(found, pk)
        end
    end
    return found
end

function Core.GetGuiMenusRoot()
    local sg = PlayerGui:FindFirstChild("ScreenGui")
    if not sg then return nil end
    local menus = sg:FindFirstChild("Menus")
    if not menus then return sg end
    return menus:FindFirstChild("Children") or menus
end

-- Clean single-line formatter for BSS modifier tables (ZERO duplicate "+0.05 Value" lines!)
function Core.FormatModifierEntry(entry, keyName)
    if type(entry) == "string" then
        return entry
    end
    if type(entry) == "number" then
        local nm = Const.MOD_LABELS[tostring(keyName or "")] or tostring(keyName or "")
        local low = string.lower(nm)
        if nm == "" or low == "value" or low == "amount" or low == "tier" or low == "id" or low == "timestamp" or low == "level" or low == "count" or low == "chance" then
            return nil
        end
        if string.find(low, "capacity") and entry >= 1000 then
            return string.format("+%s %s", Core.FormatNum(entry), nm)
        elseif string.find(low, "attack") and entry <= 10 then
            return string.format("+%s %s", tostring(entry), nm)
        elseif math.abs(entry) > 0 and math.abs(entry) <= 5 then
            return string.format("%s%d%% %s", entry >= 0 and "+" or "", math.floor(entry * 100 + 0.5), nm)
        end
        return string.format("%s%s %s", entry >= 0 and "+" or "", tostring(entry), nm)
    end
    if type(entry) ~= "table" then return nil end

    local rawType = tostring(entry.Type or entry.Name or entry.Stat or entry.Mod or entry[1] or keyName or "")
    local label = Const.MOD_LABELS[rawType] or rawType
    local op = tostring(entry.Op or entry.Operator or "")
    local val = entry.Value or entry.Amount or entry[2]
    local color = entry.Params and (entry.Params.Color or entry.Params.Field or entry.Params.Tag) or entry.Color or entry.Field

    if rawType == "PlayerAbility" or label == "Passive" then
        local ab = entry.Params and (entry.Params.Ability or entry.Params.Name) or entry.Ability or (type(val) == "string" and val)
        if type(ab) == "string" and ab ~= "" then
            return "Passive: " .. ab
        end
        return nil
    end

    if type(val) ~= "number" then
        return (label ~= "" and label ~= "table") and label or nil
    end

    if type(color) == "string" and color ~= "" and rawType == "PollenBonus" then
        label = color .. " Pollen"
    elseif type(color) == "string" and color ~= "" and string.find(label, "Convert Rate", 1, true) then
        label = label .. " (" .. color .. ")"
    elseif type(color) == "string" and color ~= "" and not string.find(string.lower(label), string.lower(color), 1, true) then
        label = color .. " " .. label
    end

    local lowOp = string.lower(op)
    local lowL = string.lower(label)
    if string.find(lowOp, "mul") and val >= 0.9 and val <= 20 then
        return string.format("x%.2f %s", val, label)
    elseif string.find(lowL, "capacity") and val >= 1000 then
        return string.format("+%s %s", Core.FormatNum(val), label)
    elseif string.find(lowL, "capacity") and val >= 1.05 and val <= 10 then
        return string.format("x%.2f %s", val, label)
    elseif rawType == "BaseProductionRate" and val >= 1.01 and val <= 5 then
        return string.format("x%.2f %s", val, label)
    elseif string.find(lowL, "attack") and val <= 10 then
        return string.format("+%s %s", tostring(val), label)
    elseif rawType == "GooAmount" then
        return string.format("+%s %s", tostring(val), label)
    elseif math.abs(val) > 0 and math.abs(val) <= 5 then
        return string.format("%s%d%% %s", val >= 0 and "+" or "", math.floor(val * 100 + 0.5), label)
    end
    return string.format("%s%s %s", val >= 0 and "+" or "", tostring(val), label)
end

function Core.FormatBeequipShort(bq)
    if type(bq) == "string" then return bq end
    if type(bq) ~= "table" then return "-" end
    local nm = tostring(bq.Type or bq.Name or bq.Item or bq.T or "Beequip")
    local parts = { nm }
    local lvl = bq.Level or bq.Lvl or bq.L
    if lvl then table.insert(parts, "Lv." .. tostring(lvl)) end
    local pot = bq.Potential or bq.Pot or bq.Stars or bq.Tier or bq.P
    if pot then table.insert(parts, "★" .. tostring(pot)) end
    if type(bq.Waxes) == "table" then
        local wc = 0
        for _ in pairs(bq.Waxes) do wc = wc + 1 end
        if wc > 0 then table.insert(parts, "Wax:" .. tostring(wc)) end
    elseif type(bq.WaxCount) == "number" and bq.WaxCount > 0 then
        table.insert(parts, "Wax:" .. tostring(bq.WaxCount))
    end
    local statParts = {}
    for _, sk in ipairs({ "Stats", "Mods", "Buffs", "Bonuses", "Modifiers", "HiveBonuses" }) do
        if type(bq[sk]) == "table" then
            for k, v in pairs(bq[sk]) do
                local line = Core.FormatModifierEntry(v, k)
                if line and #statParts < 5 then table.insert(statParts, line) end
            end
        end
    end
    local base = table.concat(parts, " ")
    if #statParts > 0 then
        return base .. " [" .. table.concat(statParts, ", ") .. "]"
    end
    return base
end

function Core.MatchKnown(list, text)
    local low = string.lower(tostring(text or ""))
    if low == "" then return nil end
    for _, item in ipairs(list) do
        if string.find(low, string.lower(item), 1, true) then
            return item
        end
    end
    return nil
end

function Core.FindPlayerByName(choice)
    if not choice or choice == "ฉันเอง (LocalPlayer)" then
        return LocalPlayer
    end
    return Players:FindFirstChild(choice) or LocalPlayer
end

function Core.GetCoreStats()
    local cs = LocalPlayer:FindFirstChild("CoreStats")
    if not cs then return 0, 1, 0, 0 end
    local p = cs:FindFirstChild("Pollen") and cs.Pollen.Value or 0
    local c = cs:FindFirstChild("Capacity") and cs.Capacity.Value or 1
    local h = cs:FindFirstChild("Honey") and cs.Honey.Value or 0
    local pct = (c > 0) and math.clamp((p / c) * 100, 0, 100) or 0
    return p, c, h, pct
end

function Core.HasHiveBalloon()
    local found = false
    pcall(function()
        local hb = workspace:FindFirstChild("Balloons")
        hb = hb and hb:FindFirstChild("HiveBalloons")
        if not hb then return end
        local me = string.lower(LocalPlayer.Name)
        for _, b in ipairs(hb:GetChildren()) do
            if string.find(string.lower(b.Name), me, 1, true) then found = true return end
            local own = b:FindFirstChild("PlayerName") or b:FindFirstChild("Owner")
            if own and (own.Value == LocalPlayer.Name or own.Value == LocalPlayer) then found = true return end
        end
    end)
    return found
end

function Core.GetHiveModel(plr)
    plr = plr or LocalPlayer
    local hives = workspace:FindFirstChild("Honeycombs")
    if not hives then return nil end
    for _, hive in ipairs(hives:GetChildren()) do
        local own = hive:FindFirstChild("Owner")
        if own and own.Value == plr then return hive end
    end
    return nil
end

-- ===== Read-Only Scanners =====
function Scan.TryGetStatCache()
    local data = nil
    pcall(function()
        local mod = ReplicatedStorage:FindFirstChild("ClientStatCache")
        if not mod or not mod:IsA("ModuleScript") then return end
        local okReq, cache = pcall(require, mod)
        if not okReq or type(cache) ~= "table" then return end
        if type(cache.Get) == "function" then
            local ok1, r1 = pcall(function() return cache:Get() end)
            if ok1 and type(r1) == "table" then data = r1 return end
            local ok2, r2 = pcall(function() return cache.Get() end)
            if ok2 and type(r2) == "table" then data = r2 end
        end
    end)
    return data
end

function Scan.Account(cache)
    local pollen, cap, honey, pct = Core.GetCoreStats()
    local res = {
        Name = LocalPlayer.Name, DisplayName = LocalPlayer.DisplayName,
        Honey = honey, TotalHoney = honey, Pollen = pollen, Capacity = cap, BagPct = pct,
        Playtime = 0, PolarPower = 0, HasBalloon = Core.HasHiveBalloon(),
        BalloonBlessing = "-", BubbleBloat = "-", GiftedTypes = 0,
        CacheOK = (type(cache) == "table"),
    }
    if type(cache) == "table" then
        if type(cache.Totals) == "table" then
            res.TotalHoney = Core.SafeNum(cache.Totals.Honey) or res.TotalHoney
            res.Playtime = Core.SafeNum(cache.Totals.Playtime) or 0
        end
        res.PolarPower = Core.SafeNum(cache.PolarPower) or 0
    end
    pcall(function()
        local sg = PlayerGui:FindFirstChild("ScreenGui")
        local grid = sg and sg:FindFirstChild("TileGrid")
        if not grid then return end
        for _, tile in ipairs(grid:GetChildren()) do
            if tile:IsA("GuiObject") and tile.Visible then
                local low = string.lower(tile.Name)
                local bestTxt = ""
                for _, d in ipairs(tile:GetDescendants()) do
                    if d:IsA("TextLabel") and d.Visible and d.Text and #d.Text > 0 and #d.Text <= 14 then
                        if #d.Text > #bestTxt then bestTxt = d.Text end
                    end
                end
                if string.find(low, "blessing", 1, true) then
                    res.BalloonBlessing = bestTxt ~= "" and bestTxt or "Active"
                elseif string.find(low, "bloat", 1, true) then
                    res.BubbleBloat = bestTxt ~= "" and bestTxt or "Active"
                end
            end
        end
    end)
    return res
end

function Scan.AllStats(cache)
    local res = { Source = "CoreStats", Items = {}, Count = 0 }
    local seen = {}
    local function push(name, value, group)
        name, value = Core.Trim(name), Core.Trim(value)
        if name == "" or value == "" then return end
        local key = string.lower(name)
        if seen[key] then return end
        seen[key] = true
        table.insert(res.Items, { Name = name, Value = value, Group = group or "ทั่วไป" })
    end
    local function classifyGroup(name)
        local l = string.lower(name)
        if string.find(l, "pollen") or string.find(l, "goo") or string.find(l, "bubble") or string.find(l, "flame") or string.find(l, "bomb") or string.find(l, "tool") then
            return "เกสร & โบนัสสี"
        elseif string.find(l, "convert") or string.find(l, "capacity") or string.find(l, "honey") or string.find(l, "instant") then
            return "แปลง & ความจุ"
        elseif string.find(l, "crit") or string.find(l, "attack") or string.find(l, "ability") or string.find(l, "respawn") or string.find(l, "defense") then
            return "ต่อสู้ & ผึ้ง"
        end
        return "อื่นๆ"
    end

    local p, c, h, pct = Core.GetCoreStats()
    push("Honey (ปัจจุบัน)", Core.FormatNum(h), "แปลง & ความจุ")
    push("Pollen / Capacity", string.format("%s / %s (%.1f%%)", Core.FormatNum(p), Core.FormatNum(c), pct), "แปลง & ความจุ")

    pcall(function()
        local sg = PlayerGui:FindFirstChild("ScreenGui")
        if not sg then return end
        local foundGui = 0
        for _, obj in ipairs(sg:GetDescendants()) do
            local nm = string.lower(obj.Name)
            if (obj:IsA("Frame") or obj:IsA("ScrollingFrame")) and (nm == "stats" or nm == "statsmenu" or string.find(nm, "statlist", 1, true) or string.find(nm, "statframe", 1, true) or nm == "system") then
                for _, d in ipairs(obj:GetDescendants()) do
                    if d:IsA("TextLabel") and d.Text and #d.Text > 1 and #d.Text <= 120 then
                        local line = Core.Trim(string.gsub(d.Text, "\n", " "))
                        local statName, statVal = string.match(line, "^([^:]+):%s*(.+)$")
                        if statName and statVal and #statName >= 2 and #statVal <= 40 then
                            push(statName, statVal, classifyGroup(statName))
                            foundGui = foundGui + 1
                        end
                    elseif d:IsA("Frame") then
                        local labels = {}
                        for _, ch in ipairs(d:GetChildren()) do
                            if ch:IsA("TextLabel") and ch.Text and #Core.Trim(ch.Text) > 0 then
                                table.insert(labels, ch)
                            end
                        end
                        if #labels == 2 then
                            table.sort(labels, function(a, b) return a.AbsolutePosition.X < b.AbsolutePosition.X end)
                            local kTxt, vTxt = Core.Trim(labels[1].Text), Core.Trim(labels[2].Text)
                            if #kTxt >= 3 and #vTxt >= 1 and #vTxt <= 28 and string.find(vTxt, "%d") and not string.find(kTxt, "%d%d%d") then
                                push(string.gsub(kTxt, ":$", ""), vTxt, classifyGroup(kTxt))
                                foundGui = foundGui + 1
                            end
                        end
                    end
                end
            end
        end
        if foundGui > 0 then res.Source = "StatsMenu+Cache" end
    end)

    if type(cache) == "table" then
        for _, mKey in ipairs({ "Modifiers", "Stats", "PlayerStats" }) do
            local mods = cache[mKey]
            if type(mods) == "table" then
                if res.Source == "CoreStats" then res.Source = "ClientStatCache" end
                for k, v in pairs(mods) do
                    local line = Core.FormatModifierEntry(v, k)
                    if line then
                        local vPart, nPart = string.match(line, "^([x%+%-]?[%d%.%%KMBTQ]+)%s+(.+)$")
                        if vPart and nPart then push(nPart, vPart, classifyGroup(nPart)) end
                    end
                end
            end
        end
    end

    table.sort(res.Items, function(a, b)
        if a.Group ~= b.Group then return a.Group < b.Group end
        return a.Name < b.Name
    end)
    res.Count = #res.Items
    return res
end

function Scan.Equipment(cache)
    local res = {
        Source = "Workspace",
        Collector = "-", Hat = "-", Container = "-", Boots = "-", Belt = "-",
        LeftGuard = "-", RightGuard = "-", Parachute = "-", Sprinkler = "-",
        EquippedBeequips = {},
        StoredBeequips = {},
        BeequipBySlot = {},
        BeequipById = {},
    }

    if type(cache) == "table" then
        res.Source = "ClientStatCache"
        local function pick(...)
            for _, k in ipairs({ ... }) do
                local v = cache[k]
                if type(v) == "string" and v ~= "" then return v end
                if type(v) == "table" and type(v.Name) == "string" and v.Name ~= "" then return v.Name end
            end
            return nil
        end
        res.Collector = pick("EquippedCollector", "Collector") or "-"
        res.Hat = pick("EquippedHat", "Hat", "EquippedMask") or "-"
        res.Container = pick("EquippedContainer", "Container", "EquippedBag") or "-"
        -- Fix Boots key aliases in BSS!
        res.Boots = pick("EquippedShoes", "EquippedBoot", "EquippedBoots", "Shoes", "Boots") or "-"
        res.Belt = pick("EquippedBelt", "Belt") or "-"
        res.LeftGuard = pick("EquippedLeftGuard", "LeftGuard") or "-"
        res.RightGuard = pick("EquippedRightGuard", "RightGuard") or "-"
        res.Parachute = pick("EquippedParachute", "Parachute", "EquippedGlider") or "-"
        res.Sprinkler = pick("EquippedSprinkler", "Sprinkler") or "-"

        local seenEq, seenSt = {}, {}
        local function ingestList(tbl, forceEquipped)
            if type(tbl) ~= "table" then return end
            for k, item in pairs(tbl) do
                if type(item) == "table" then
                    local nm = item.Type or item.Name or item.Item or item.T
                    if type(nm) == "string" and nm ~= "" and #nm <= 36 then
                        local slot = item.Slot or item.BeeSlot or item.EquippedSlot or item.EquippedTo or item.OwnerSlot or item.Cell
                        local isEq = forceEquipped or (slot ~= nil and slot ~= false and slot ~= "") or item.Equipped == true
                        local slotStr = ""
                        if type(slot) == "table" then
                            local sc = slot[1] or slot.Col or slot.X
                            local sr = slot[2] or slot.Row or slot.Y
                            if sc and sr then slotStr = "C" .. tostring(sc) .. "," .. tostring(sr) end
                        elseif slot ~= nil and slot ~= false then
                            slotStr = tostring(slot)
                        end
                        local idStr = tostring(item.ID or item.Id or item.GUID or k)
                        local desc = Core.FormatBeequipShort(item)
                        local entry = { Name = nm, Slot = slotStr, Id = idStr, Desc = desc, Raw = item }
                        res.BeequipById[idStr] = entry
                        if isEq then
                            if not seenEq[idStr .. desc] then
                                seenEq[idStr .. desc] = true
                                table.insert(res.EquippedBeequips, entry)
                            end
                            if slotStr ~= "" then
                                res.BeequipBySlot[slotStr] = entry
                                local rc = string.match(slotStr, "(%d+[,%-%_]%d+)")
                                if rc then res.BeequipBySlot["C" .. rc] = entry end
                                local num = string.match(slotStr, "^(%d+)$")
                                if num then res.BeequipBySlot[num] = entry end
                            end
                        else
                            if not seenSt[idStr .. desc] then
                                seenSt[idStr .. desc] = true
                                table.insert(res.StoredBeequips, entry)
                            end
                        end
                    end
                end
            end
        end

        local function parseBqItem(k, item, forceEquipped, slotHint)
            if type(item) ~= "table" then return end
            local nm = item.Type or item.Name or item.N or item.T or item.Kind or item.Beequip or item.BeequipType
            if type(nm) == "string" and nm ~= "" and #nm <= 36 and not Core.IsBadIconKey(nm) then
                local slot = slotHint or item.Slot or item.BeeSlot or item.EquippedSlot or item.EquippedTo or item.OwnerSlot or item.Cell or item.Bee
                local isEq = forceEquipped or (slot ~= nil and slot ~= false and slot ~= "") or item.Equipped == true or item.Active == true
                local slotStr = ""
                if type(slot) == "table" then
                    local sc = slot[1] or slot.Col or slot.X
                    local sr = slot[2] or slot.Row or slot.Y
                    if sc and sr then slotStr = "C" .. tostring(sc) .. "," .. tostring(sr) end
                elseif slot ~= nil and slot ~= false and slot ~= "" then
                    slotStr = tostring(slot)
                end
                local idStr = tostring(item.ID or item.Id or item.GUID or k)
                local desc = Core.FormatBeequipShort(item)
                local entry = { Name = nm, Slot = slotStr, Id = idStr, Desc = desc, Raw = item }
                res.BeequipById[idStr] = entry
                if isEq then
                    if not seenEq[idStr .. desc] then
                        seenEq[idStr .. desc] = true
                        table.insert(res.EquippedBeequips, entry)
                    end
                    if slotStr ~= "" then
                        res.BeequipBySlot[slotStr] = entry
                        local rc = string.match(slotStr, "(%d+[,%-%_]%d+)")
                        if rc then res.BeequipBySlot["C" .. rc] = entry end
                        local num = string.match(slotStr, "^(%d+)$")
                        if num then res.BeequipBySlot[num] = entry end
                    end
                else
                    if not seenSt[idStr .. desc] then
                        seenSt[idStr .. desc] = true
                        table.insert(res.StoredBeequips, entry)
                    end
                end
            end
        end

        local function ingestAny(tbl, forceEquipped, depth, visited)
            if type(tbl) ~= "table" or depth > 3 then return end
            visited = visited or {}
            if visited[tbl] then return end
            visited[tbl] = true
            local isItem = (type(tbl.Type) == "string" or type(tbl.Name) == "string" or type(tbl.BeequipType) == "string")
                and (tbl.Wax ~= nil or tbl.Waxes ~= nil or tbl.Potential ~= nil or tbl.Mods ~= nil or tbl.Stats ~= nil or tbl.Buffs ~= nil or tbl.Slot ~= nil or tbl.Equipped ~= nil or tbl.Level ~= nil or tbl.Lvl ~= nil)
            if isItem then
                parseBqItem("item", tbl, forceEquipped, nil)
                return
            end
            for k, v in pairs(tbl) do
                if type(v) == "table" then
                    local kl = string.lower(tostring(k))
                    local childForceEq = forceEquipped or (string.find(kl, "equip", 1, true) ~= nil) or (kl == "active")
                    local vIsItem = (type(v.Type) == "string" or type(v.Name) == "string" or type(v.BeequipType) == "string")
                        and not (kl == "equipped" or kl == "active" or kl == "case" or kl == "storage" or kl == "stored" or kl == "slots")
                    if vIsItem then
                        local slotHint = nil
                        if string.match(tostring(k), "^C?%d+[,%-%_]%d+$") then slotHint = tostring(k) end
                        parseBqItem(k, v, childForceEq, slotHint)
                    else
                        local nextForce = childForceEq
                        if kl == "case" or kl == "storage" or kl == "stored" then nextForce = false end
                        ingestAny(v, nextForce, depth + 1, visited)
                    end
                end
            end
        end

        -- Dynamic scan across ALL cache keys containing "beequip" or "toy"
        for k, v in pairs(cache) do
            if type(v) == "table" then
                local kl = string.lower(tostring(k))
                if string.find(kl, "beequip", 1, true) or string.find(kl, "toy", 1, true) then
                    local forceEq = (string.find(kl, "equip", 1, true) ~= nil) and not (string.find(kl, "case", 1, true) or string.find(kl, "stor", 1, true))
                    ingestAny(v, forceEq, 0, {})
                end
            end
        end
    end

    -- Fallback: scan ALL descendants of Character & Backpack (fixes Boots on feet!)
    local function scanDeep(folder)
        if not folder then return end
        for _, obj in ipairs(folder:GetDescendants()) do
            local nm = obj.Name
            if res.Collector == "-" and obj:IsA("Tool") then res.Collector = nm end
            if res.Hat == "-" then res.Hat = Core.MatchKnown(Const.KNOWN_GEAR.Masks, nm) or "-" end
            if res.Container == "-" then res.Container = Core.MatchKnown(Const.KNOWN_GEAR.Bags, nm) or "-" end
            if res.Boots == "-" then res.Boots = Core.MatchKnown(Const.KNOWN_GEAR.Boots, nm) or "-" end
            if res.Belt == "-" then res.Belt = Core.MatchKnown(Const.KNOWN_GEAR.Belts, nm) or "-" end
            if res.LeftGuard == "-" then res.LeftGuard = Core.MatchKnown(Const.KNOWN_GEAR.LeftGuards, nm) or "-" end
            if res.RightGuard == "-" then res.RightGuard = Core.MatchKnown(Const.KNOWN_GEAR.RightGuards, nm) or "-" end
            if res.Parachute == "-" then res.Parachute = Core.MatchKnown(Const.KNOWN_GEAR.Gliders, nm) or "-" end
        end
    end
    scanDeep(LocalPlayer.Character)
    scanDeep(LocalPlayer:FindFirstChild("Backpack"))

    if res.Sprinkler == "-" then
        local gadgets = workspace:FindFirstChild("Gadgets")
        if gadgets then
            for _, g in ipairs(gadgets:GetChildren()) do
                local m = Core.MatchKnown(Const.KNOWN_GEAR.Sprinklers, g.Name)
                if m then res.Sprinkler = m break end
            end
        end
    end

    -- Smart PlayerGui Beequip fallback (runs if Equipped OR Stored is empty!)
    if #res.EquippedBeequips == 0 or #res.StoredBeequips == 0 then
        local skipWords = { equipped = true, storage = true, stored = true, case = true, unequip = true, equip = true, beequips = true, discard = true, delete = true, rename = true, lock = true, wax = true, waxes = true, stats = true, info = true, close = true }
        pcall(function()
            local root = Core.GetGuiMenusRoot()
            if not root then return end
            local seenEqNames, seenStNames = {}, {}
            for _, e in ipairs(res.EquippedBeequips) do seenEqNames[string.lower(e.Name)] = true end
            for _, s in ipairs(res.StoredBeequips) do seenStNames[string.lower(s.Name)] = true end

            for _, m in ipairs(root:GetChildren()) do
                if m:IsA("GuiObject") and string.find(string.lower(m.Name), "beequip", 1, true) then
                    -- Find Y position of "Equipped" and "Case"/"Storage" section headers if present
                    local eqHeaderY, caseHeaderY = nil, nil
                    for _, d in ipairs(m:GetDescendants()) do
                        if d:IsA("TextLabel") and d.Text then
                            local lt = string.lower(Core.Trim(d.Text))
                            local okY, py = pcall(function() return d.AbsolutePosition.Y end)
                            if okY and py then
                                if not eqHeaderY and (lt == "equipped" or string.find(lt, "^equipped%s*%(", 1)) then
                                    eqHeaderY = py
                                elseif not caseHeaderY and (lt == "case" or lt == "storage" or string.find(lt, "^case%s*%(", 1) or string.find(lt, "^storage%s*%(", 1)) then
                                    caseHeaderY = py
                                end
                            end
                        end
                    end

                    local seenCards = {}
                    for _, card in ipairs(m:GetDescendants()) do
                        if (card:IsA("Frame") or card:IsA("ImageButton") or card:IsA("TextButton")) and not seenCards[card] then
                            local bestTxt = ""
                            local bestImg = ""
                            local hasUnequip = false
                            for _, ch in ipairs(card:GetChildren()) do
                                if ch:IsA("TextLabel") or ch:IsA("TextButton") then
                                    local t = Core.Trim(ch.Text or "")
                                    local lt = string.lower(t)
                                    if lt == "unequip" or string.find(lt, "unequip", 1, true) then hasUnequip = true end
                                    local isSentence = (string.find(t, ".", 1, true) ~= nil) or (#t > 32)
                                    if #t >= 3 and not isSentence and not skipWords[lt] and not Core.IsBadIconKey(t) and not string.find(lt, "beequip", 1, true) and not string.find(lt, "capacity", 1, true) and not string.match(t, "^[%d%p%s]+$") and string.find(t, "^[A-Z]") then
                                        if #t > #bestTxt then bestTxt = t end
                                    end
                                elseif Core.IsGoodGuiIcon(ch) then
                                    local aid = Core.ExtractAssetId(ch.Image)
                                    if aid ~= "" and bestImg == "" then bestImg = aid end
                                end
                            end

                            if bestTxt ~= "" then
                                seenCards[card] = true
                                if bestImg ~= "" then Core.RegisterIcon(bestTxt, bestImg, "beequip", false) end

                                local isEq = hasUnequip
                                if not isEq then
                                    local anc = card
                                    for _ = 1, 5 do
                                        anc = anc and anc.Parent
                                        if not anc or anc == m then break end
                                        local al = string.lower(anc.Name)
                                        if string.find(al, "equip", 1, true) and not string.find(al, "beequip", 1, true) and not string.find(al, "case", 1, true) then
                                            isEq = true
                                            break
                                        elseif string.find(al, "case", 1, true) or string.find(al, "stor", 1, true) then
                                            isEq = false
                                            break
                                        end
                                    end
                                end
                                if not isEq and eqHeaderY and caseHeaderY and eqHeaderY < caseHeaderY then
                                    local okY, cy = pcall(function() return card.AbsolutePosition.Y end)
                                    if okY and cy and cy > eqHeaderY and cy < caseHeaderY then
                                        isEq = true
                                    end
                                end

                                local keyLow = string.lower(bestTxt)
                                if isEq then
                                    if #res.EquippedBeequips < 30 and not seenEqNames[keyLow] then
                                        seenEqNames[keyLow] = true
                                        table.insert(res.EquippedBeequips, { Name = bestTxt, Slot = "", Id = bestTxt, Desc = bestTxt, Raw = nil })
                                    end
                                else
                                    if #res.StoredBeequips < 36 and not seenStNames[keyLow] and not seenEqNames[keyLow] then
                                        seenStNames[keyLow] = true
                                        table.insert(res.StoredBeequips, { Name = bestTxt, Slot = "", Id = bestTxt, Desc = bestTxt, Raw = nil })
                                    end
                                end
                            end
                        end
                    end
                end
            end
        end)
    end

    return res
end

function Scan.DetectAmuletSlot(rawKey)
    local t = string.lower(tostring(rawKey or ""))
    if string.find(t, "star", 1, true) then return "Star"
    elseif string.find(t, "ant", 1, true) then return "Ant"
    elseif string.find(t, "moon", 1, true) then return "Moon"
    elseif string.find(t, "king", 1, true) or string.find(t, "beetle", 1, true) then return "KingBeetle"
    elseif string.find(t, "shell", 1, true) or string.find(t, "snail", 1, true) or string.find(t, "stump", 1, true) then return "StumpSnail"
    elseif string.find(t, "stick", 1, true) then return "StickBug"
    elseif string.find(t, "cog", 1, true) or string.find(t, "robo", 1, true) then return "Robo"
    end
    return nil
end

function Scan.ScoreSSA(starEntry)
    if not starEntry then return 0, "ไม่พบข้อมูล SSA", "Unknown", {} end
    local combined = string.lower(table.concat(starEntry.Stats or {}, " | "))
    local passNorm = Core.NormalizeKey(table.concat(starEntry.Passives or {}, " "))
    local isRed = string.find(passNorm, "scorchingstar", 1, true) ~= nil
        or (string.find(combined, "red pollen", 1, true) ~= nil and not string.find(combined, "blue pollen", 1, true))
    local bisList = isRed and Const.SSA_RED_BIS or Const.SSA_BLUE_BIS
    local score = 0
    local matchedNames = {}
    for _, rule in ipairs(bisList) do
        local hit = false
        for _, kw in ipairs(rule.Keys) do
            if string.find(combined, kw, 1, true) then
                hit = true
                break
            end
        end
        if hit then
            score = score + 1
            table.insert(matchedNames, rule.Name)
        end
    end
    local pCnt = #(starEntry.Passives or {})
    local pTxt = (pCnt >= 2) and ("Double Passive: " .. table.concat(starEntry.Passives, " + "))
        or (pCnt == 1 and starEntry.Passives[1] or "ยังอ่าน Passive ไม่ติด")
    local style = isRed and "Red" or "Blue"
    return score, string.format("%d/5 (%s) | %s", score, style, pTxt), style, matchedNames
end

function Scan.Amulets(cache)
    local res = {
        Source = "PlayerGui",
        FoundCount = 0,
        ByType = {},
        SSAScore = 0,
        SSASummary = "ยังไม่พบข้อมูล SSA",
        SSAMatched = {},
        DetectedStyle = "Blue",
    }

    local function ensureEntry(slotKey)
        if not res.ByType[slotKey] then
            res.ByType[slotKey] = { Tier = "", Stats = {}, Passives = {}, _pSeen = {}, _sSeen = {} }
        end
        return res.ByType[slotKey]
    end

    local function addPassive(entry, pName)
        if not pName or pName == "" then return end
        local nk = Core.NormalizeKey(pName)
        if nk == "" or entry._pSeen[nk] then return end
        entry._pSeen[nk] = true
        table.insert(entry.Passives, pName)
    end

    local function addStat(entry, line)
        if not line or line == "" then return end
        -- Collapse duplicate exact stat lines
        local norm = Core.NormalizeKey(line)
        if entry._sSeen[norm] then return end
        entry._sSeen[norm] = true
        table.insert(entry.Stats, line)
    end

    local function parseEntryTable(slotKey, rawEntry)
        if type(rawEntry) ~= "table" then return end
        local entry = ensureEntry(slotKey)
        local tierVal = rawEntry.Tier or rawEntry.Rarity or rawEntry.Quality or rawEntry.Type or rawEntry.Name
        if type(tierVal) == "string" and tierVal ~= "" and entry.Tier == "" then
            entry.Tier = tierVal
        end

        -- Clean structured modifier parsing FIRST (no duplicate "+0.05 Value"!)
        for _, mk in ipairs({ "Mods", "Stats", "Bonuses", "Buffs" }) do
            if type(rawEntry[mk]) == "table" then
                for k, mod in pairs(rawEntry[mk]) do
                    local line = Core.FormatModifierEntry(mod, k)
                    if line then
                        if string.find(line, "^Passive:%s*") then
                            local pRaw = string.gsub(line, "^Passive:%s*", "")
                            local pMatch = Core.ExtractPassivesFromText(pRaw)
                            if #pMatch > 0 then
                                for _, pk in ipairs(pMatch) do addPassive(entry, pk) end
                            else
                                addPassive(entry, pRaw)
                            end
                        else
                            addStat(entry, line)
                        end
                    end
                end
            end
        end

        -- Extract passives from dedicated keys / nested strings
        local passiveKeys = { p = true, passive = true, passives = true, ability = true, abilities = true, trait = true, traits = true, special = true }
        Core.WalkTable(rawEntry, 3, function(k, v)
            local lk = string.lower(tostring(k))
            if passiveKeys[lk] and type(v) == "string" then
                local matched = Core.ExtractPassivesFromText(v)
                if #matched > 0 then
                    for _, pk in ipairs(matched) do addPassive(entry, pk) end
                elseif #v >= 3 and #v <= 30 then
                    addPassive(entry, v)
                end
            end
            if type(v) == "string" then
                for _, pk in ipairs(Core.ExtractPassivesFromText(v)) do addPassive(entry, pk) end
            elseif v == true then
                for _, pk in ipairs(Core.ExtractPassivesFromText(tostring(k))) do addPassive(entry, pk) end
            end
        end)

        -- Fallback direct numeric fields only if Mods/Stats yielded nothing
        if #entry.Stats == 0 then
            for k, v in pairs(rawEntry) do
                if type(v) == "number" then
                    local line = Core.FormatModifierEntry(v, k)
                    if line then addStat(entry, line) end
                end
            end
        end
    end

    if type(cache) == "table" then
        local foundCache = false
        for _, tblKey in ipairs({ "Amulets", "EquippedAmulets", "AmuletStats", "ModifierData" }) do
            local src = cache[tblKey]
            if type(src) == "table" then
                for k, v in pairs(src) do
                    local slot = Scan.DetectAmuletSlot(k)
                    if not slot and type(v) == "table" then
                        slot = Scan.DetectAmuletSlot(tostring(v.Type or v.Name or v.Slot or ""))
                    end
                    if slot and type(v) == "table" then
                        parseEntryTable(slot, v)
                        foundCache = true
                    end
                end
            end
        end
        if foundCache then res.Source = "ClientStatCache" end
    end

    -- Corroborate live passives from TileGrid
    local anyTile = false
    pcall(function()
        local sg = PlayerGui:FindFirstChild("ScreenGui")
        local grid = sg and sg:FindFirstChild("TileGrid")
        if not grid then return end
        for _, tile in ipairs(grid:GetChildren()) do
            if tile:IsA("GuiObject") and tile.Visible then
                for _, pk in ipairs(Core.ExtractPassivesFromText(tile.Name)) do
                    anyTile = true
                    addPassive(ensureEntry("Star"), pk)
                end
            end
        end
    end)
    if anyTile then res.Source = res.Source .. "+TileGrid" end

    local cnt = 0
    for _, key in ipairs(Const.AMULET_ORDER) do
        local e = res.ByType[key]
        if e then
            e._pSeen = nil
            e._sSeen = nil
            if #e.Stats > 0 or #e.Passives > 0 or e.Tier ~= "" then
                cnt = cnt + 1
            else
                res.ByType[key] = nil
            end
        end
    end
    res.FoundCount = cnt
    if res.ByType.Star then
        res.SSAScore, res.SSASummary, res.DetectedStyle, res.SSAMatched = Scan.ScoreSSA(res.ByType.Star)
    end
    return res
end

-- Fixed 2D Honeycomb[col][row] (5x10) Matrix Scanner!
function Scan.Hive(cache, equipData, targetPlayer)
    targetPlayer = targetPlayer or LocalPlayer
    local isMe = (targetPlayer == LocalPlayer)
    local res = {
        Owner = targetPlayer.Name,
        Source = "Workspace",
        HasHive = false, HiveSlot = "-",
        TotalCells = 0, OccupiedBees = 0, EmptyCells = 0,
        GiftedCount = 0, MutationCount = 0, BeequipWornCount = 0,
        MinLevel = 0, MaxLevel = 0, AvgLevel = 0,
        LevelHistogram = {}, LevelHistLines = {},
        ColorCounts = { Blue = 0, Red = 0, White = 0, Mythic = 0, Event = 0 },
        BeeCounts = {}, GiftedTypesSet = {}, BeeBreakdown = {},
        Slots = {}, MutationSummary = {},
        MissingBlueGifted = {}, MissingRedGifted = {},
    }

    local levelSum, levelCnt, minLv, maxLv = 0, 0, 999, 0
    local beeMap, mutMap = {}, {}
    local bqBySlot = (isMe and equipData and equipData.BeequipBySlot) or {}
    local bqById = (isMe and equipData and equipData.BeequipById) or {}

    local function recordSlot(slotKey, beeType, isGifted, lv, mutStr, bqStr, bondVal)
        res.OccupiedBees = res.OccupiedBees + 1
        local bName = Core.Trim(string.gsub(tostring(beeType or "Bee"), "%s*Bee$", ""))
        if bName == "" then bName = "Bee" end

        res.BeeCounts[bName] = (res.BeeCounts[bName] or 0) + 1
        if not beeMap[bName] then
            beeMap[bName] = { Name = bName, Count = 0, Gifted = 0, LvSum = 0, LvCnt = 0 }
        end
        local bm = beeMap[bName]
        bm.Count = bm.Count + 1
        if isGifted then
            res.GiftedCount = res.GiftedCount + 1
            bm.Gifted = bm.Gifted + 1
            res.GiftedTypesSet[bName] = true
        end
        if mutStr and mutStr ~= "" then
            res.MutationCount = res.MutationCount + 1
            mutMap[mutStr] = (mutMap[mutStr] or 0) + 1
        end
        if bqStr and bqStr ~= "" and bqStr ~= "-" then
            res.BeequipWornCount = res.BeequipWornCount + 1
        end
        if Const.BEE_COLORS.Blue[bName] then res.ColorCounts.Blue = res.ColorCounts.Blue + 1
        elseif Const.BEE_COLORS.Red[bName] then res.ColorCounts.Red = res.ColorCounts.Red + 1
        elseif not Const.BEE_COLORS.Event[bName] then res.ColorCounts.White = res.ColorCounts.White + 1 end
        if Const.BEE_COLORS.Event[bName] then res.ColorCounts.Event = res.ColorCounts.Event + 1 end
        if Const.BEE_COLORS.Mythic[bName] then res.ColorCounts.Mythic = res.ColorCounts.Mythic + 1 end

        local nLv = tonumber(lv)
        if nLv and nLv >= 1 and nLv <= 25 then
            levelSum = levelSum + nLv
            levelCnt = levelCnt + 1
            bm.LvSum = bm.LvSum + nLv
            bm.LvCnt = bm.LvCnt + 1
            res.LevelHistogram[nLv] = (res.LevelHistogram[nLv] or 0) + 1
            if nLv < minLv then minLv = nLv end
            if nLv > maxLv then maxLv = nLv end
        end

        table.insert(res.Slots, {
            Slot = tostring(slotKey), Bee = bName, Level = nLv or 0,
            Gifted = isGifted == true, Mutation = mutStr or "", Beequip = bqStr or "", Bond = bondVal,
        })
    end

    local function parseCellTable(slotLabel, cell)
        if type(cell) ~= "table" then return end
        res.TotalCells = res.TotalCells + 1
        local bType = cell.Type or cell.BeeType or cell.T or cell.B
        if type(bType) ~= "string" or bType == "" or bType == "Empty" then
            res.EmptyCells = res.EmptyCells + 1
            return
        end
        local gifted = (cell.Gifted == true or cell.Gifted == 1 or cell.G == true or cell.G == 1)
        local lv = cell.Lvl or cell.Level or cell.L
        local bondVal = Core.SafeNum(cell.Bond)
        local mutRaw = cell.Mut or cell.Mutation or cell.M
        local mutStr = ""
        if type(mutRaw) == "table" then
            mutStr = Core.FormatModifierEntry(mutRaw, "Mut") or ""
        elseif mutRaw ~= nil and tostring(mutRaw) ~= "" then
            mutStr = tostring(mutRaw)
        end
        local bqRaw = cell.Toy or cell.Beequip or cell.Equip or cell.EquippedToy or cell.EQ or cell.BQ or cell.Accessory
        if bqRaw == nil then
            for _, v in pairs(cell) do
                if type(v) == "table" and (type(v.Type) == "string" or type(v.Name) == "string") then
                    if v.Wax ~= nil or v.Waxes ~= nil or v.Stats ~= nil or v.Mods ~= nil or v.Buffs ~= nil or v.Potential ~= nil then
                        bqRaw = v
                        break
                    end
                end
            end
        end
        local bqName = ""
        local bqStr = ""
        if type(bqRaw) == "table" then
            bqName = tostring(bqRaw.Type or bqRaw.Name or bqRaw.Item or "")
            bqStr = Core.FormatBeequipShort(bqRaw)
        elseif type(bqRaw) == "string" and bqRaw ~= "" then
            local linked = bqById[bqRaw]
            bqName = linked and linked.Name or bqRaw
            bqStr = linked and linked.Desc or bqRaw
        elseif type(bqRaw) == "number" then
            local linked = bqById[tostring(bqRaw)]
            if linked then
                bqName = linked.Name
                bqStr = linked.Desc
            end
        end
        if bqStr == "" then
            local linked = bqBySlot[slotLabel] or bqBySlot[string.gsub(slotLabel, "^C", "")]
            if linked then
                bqName = linked.Name
                bqStr = linked.Desc
            end
        end
        -- Sync Beequip worn on LocalPlayer hive cell back into equipData.EquippedBeequips
        if isMe and bqStr ~= "" and bqStr ~= "-" and equipData and equipData.EquippedBeequips then
            local cleanNm = (bqName ~= "") and bqName or (string.match(bqStr, "^([^%(]+)") or bqStr)
            cleanNm = Core.Trim(cleanNm)
            if not bqBySlot[slotLabel] then
                local dup = false
                for _, ex in ipairs(equipData.EquippedBeequips) do
                    if ex.Slot == slotLabel and ex.Desc == bqStr then dup = true break end
                end
                local entry = { Name = cleanNm, Slot = slotLabel, Id = slotLabel, Desc = bqStr, Raw = (type(bqRaw) == "table" and bqRaw or nil) }
                bqBySlot[slotLabel] = entry
                if not dup then table.insert(equipData.EquippedBeequips, entry) end
            end
        end
        recordSlot(slotLabel, bType, gifted, lv, mutStr, bqStr, bondVal)
    end

    -- 1. Primary for LocalPlayer: unpack BOTH 2D Honeycomb[col][row] AND 1D Honeycomb[slot]!
    if isMe and type(cache) == "table" and type(cache.Honeycomb) == "table" then
        res.Source = "ClientStatCache"
        res.HasHive = true
        for k1, v1 in pairs(cache.Honeycomb) do
            if type(v1) == "table" then
                if v1.Type or v1.BeeType or v1.T or v1.B then
                    parseCellTable(tostring(k1), v1)
                else
                    -- 2D column table: Honeycomb[col][row]
                    for k2, cell in pairs(v1) do
                        if type(cell) == "table" then
                            local colNum = tonumber(string.match(tostring(k1), "%d+")) or tostring(k1)
                            local rowNum = tonumber(string.match(tostring(k2), "%d+")) or tostring(k2)
                            parseCellTable("C" .. tostring(colNum) .. "," .. tostring(rowNum), cell)
                        end
                    end
                end
            end
        end
    end

    -- 2. Hive slot & Workspace fallback (also used for peeking other players!)
    local hiveModel = Core.GetHiveModel(targetPlayer)
    if hiveModel then
        res.HasHive = true
        local hid = hiveModel:FindFirstChild("HiveID")
        res.HiveSlot = tostring((hid and hid.Value) or string.match(hiveModel.Name, "%d+") or hiveModel.Name)
        if res.OccupiedBees == 0 then
            res.Source = "Workspace"
            res.TotalCells, res.EmptyCells = 0, 0
            local cells = hiveModel:FindFirstChild("Cells")
            if cells then
                for _, cell in ipairs(cells:GetChildren()) do
                    res.TotalCells = res.TotalCells + 1
                    local ct = cell:FindFirstChild("CellType")
                    local bType = (ct and ct:IsA("StringValue")) and ct.Value or ""
                    local isOcc = (bType ~= "" and bType ~= "Empty") or cell:FindFirstChild("Bee") or cell:FindFirstChild("Face")
                    if isOcc then
                        local lv = nil
                        local lvObj = cell:FindFirstChild("Level") or cell:FindFirstChild("BeeLevel")
                        if lvObj and lvObj:IsA("ValueBase") then
                            lv = tonumber(lvObj.Value)
                        else
                            for _, d in ipairs(cell:GetDescendants()) do
                                if d:IsA("TextLabel") and d.Text and #d.Text <= 4 then
                                    local parsed = tonumber(string.match(d.Text, "^(%d+)$"))
                                    if parsed and parsed >= 1 and parsed <= 25 then lv = parsed break end
                                end
                            end
                        end
                        local gObj = cell:FindFirstChild("Gifted")
                        local isG = (gObj and gObj:IsA("BoolValue") and gObj.Value == true) or false
                        local bqStr = ""
                        local bqObj = cell:FindFirstChild("Beequip") or cell:FindFirstChild("Toy")
                        if bqObj then bqStr = bqObj:IsA("ValueBase") and tostring(bqObj.Value) or bqObj.Name end
                        if bqStr == "" and isMe then
                            local linked = bqBySlot[cell.Name] or bqBySlot[string.gsub(cell.Name, "^C", "")]
                            if linked then bqStr = linked.Desc end
                        end
                        recordSlot(cell.Name, bType ~= "" and bType or "Bee", isG, lv, "", bqStr, nil)
                    else
                        res.EmptyCells = res.EmptyCells + 1
                    end
                end
            end
        end
    end

    if levelCnt > 0 then res.MinLevel, res.MaxLevel, res.AvgLevel = minLv, maxLv, levelSum / levelCnt end

    local lvKeys = {}
    for lv in pairs(res.LevelHistogram) do table.insert(lvKeys, lv) end
    table.sort(lvKeys, function(a, b) return a > b end)
    for _, lv in ipairs(lvKeys) do
        table.insert(res.LevelHistLines, string.format("Lv.%d: %d ตัว", lv, res.LevelHistogram[lv]))
    end

    local sortedBees = {}
    for _, bm in pairs(beeMap) do table.insert(sortedBees, bm) end
    table.sort(sortedBees, function(a, b)
        if a.Count ~= b.Count then return a.Count > b.Count end
        return a.Name < b.Name
    end)
    res.BeeStatsList = sortedBees
    for _, bm in ipairs(sortedBees) do
        local avgTxt = (bm.LvCnt > 0) and string.format(", avg Lv%.1f", bm.LvSum / bm.LvCnt) or ""
        if bm.Gifted > 0 then
            table.insert(res.BeeBreakdown, string.format("%s x%d (G%d%s)", bm.Name, bm.Count, bm.Gifted, avgTxt))
        else
            table.insert(res.BeeBreakdown, string.format("%s x%d%s", bm.Name, bm.Count, avgTxt))
        end
    end

    table.sort(res.Slots, function(a, b)
        local c1, r1 = string.match(a.Slot, "(%d+),(%d+)")
        local c2, r2 = string.match(b.Slot, "(%d+),(%d+)")
        if c1 and c2 then
            if tonumber(c1) ~= tonumber(c2) then return tonumber(c1) < tonumber(c2) end
            return tonumber(r1) < tonumber(r2)
        end
        return a.Slot < b.Slot
    end)

    for mut, cnt in pairs(mutMap) do table.insert(res.MutationSummary, string.format("%s x%d", mut, cnt)) end
    table.sort(res.MutationSummary)
    for _, gb in ipairs(Const.BLUE_KEY_GIFTED) do if not res.GiftedTypesSet[gb] then table.insert(res.MissingBlueGifted, gb) end end
    for _, gb in ipairs(Const.RED_KEY_GIFTED) do if not res.GiftedTypesSet[gb] then table.insert(res.MissingRedGifted, gb) end end
    return res
end

function Scan.Inventory(cache)
    local res = { Source = "Unavailable", RawMap = {}, Groups = {}, TotalKinds = 0 }
    local knownUsed = {}
    local raw = (type(cache) == "table") and (cache.Eggs or cache.Items or cache.Inventory) or nil
    if type(raw) == "table" then
        res.Source = "ClientStatCache"
        for k, v in pairs(raw) do
            if type(v) == "number" and v > 0 then
                res.RawMap[tostring(k)] = v
                res.TotalKinds = res.TotalKinds + 1
            end
        end
    end
    for _, cat in ipairs(Const.INV_CATEGORIES) do
        local items = {}
        for _, nm in ipairs(cat.Items) do
            if res.RawMap[nm] then
                knownUsed[nm] = true
                table.insert(items, { Name = nm, Count = res.RawMap[nm] })
            end
        end
        if #items > 0 then table.insert(res.Groups, { Key = cat.Key, Title = cat.Title, Items = items }) end
    end
    local others = {}
    for k, v in pairs(res.RawMap) do
        if not knownUsed[k] then table.insert(others, { Name = k, Count = v }) end
    end
    table.sort(others, function(a, b) return a.Name < b.Name end)
    if #others > 0 then table.insert(res.Groups, { Key = "Other", Title = "📦 อื่นๆ ทั้งหมด", Items = others }) end
    return res
end

function Scan.QuestsMilestonesAndExtras(cache, invData)
    local res = {
        PolarPower = 0, ScienceEnhancement = 0,
        BuckoQuests = 0, RileyQuests = 0, SpiritQuests = 0, DapperQuests = 0, RoboMaxRound = 0,
        Drives = { Red = 0, Blue = 0, White = 0, Glitched = 0 },
        Badges = { Grandmaster = 0, Master = 0, Ace = 0, Other = {} },
        StickerStackCount = 0, StickerInvCount = 0,
    }
    if invData and invData.RawMap then
        res.Drives.Red = invData.RawMap.RedDrive or 0
        res.Drives.Blue = invData.RawMap.BlueDrive or 0
        res.Drives.White = invData.RawMap.WhiteDrive or 0
        res.Drives.Glitched = invData.RawMap.GlitchedDrive or 0
    end
    if type(cache) ~= "table" then return res end
    res.PolarPower = Core.SafeNum(cache.PolarPower) or 0
    res.ScienceEnhancement = Core.SafeNum(cache.ScienceEnhancement) or 0
    local qt = cache.Quests or cache.QuestTotals or cache.Totals
    if type(qt) == "table" then
        local qCount = qt.Completed or qt.Counts or qt
        if type(qCount) == "table" then
            res.BuckoQuests = Core.SafeNum(qCount["Bucko Bee"] or qCount.Bucko or qCount.BuckoBee) or 0
            res.RileyQuests = Core.SafeNum(qCount["Riley Bee"] or qCount.Riley or qCount.RileyBee) or 0
            res.SpiritQuests = Core.SafeNum(qCount["Spirit Bear"] or qCount.Spirit or qCount.SpiritBear) or 0
            res.DapperQuests = Core.SafeNum(qCount["Dapper Bear"] or qCount.Dapper or qCount.DapperBear) or 0
        end
    end
    if type(cache.Badges) == "table" then
        for nm, val in pairs(cache.Badges) do
            local tier = (type(val) == "table" and (val.Tier or val.Level)) or (type(val) == "number" and val) or 0
            if tier >= 5 then res.Badges.Grandmaster = res.Badges.Grandmaster + 1
            elseif tier == 4 then res.Badges.Master = res.Badges.Master + 1
            elseif tier == 3 then res.Badges.Ace = res.Badges.Ace + 1
            elseif #res.Badges.Other < 12 then table.insert(res.Badges.Other, string.format("%s(T%s)", tostring(nm), tostring(tier))) end
        end
    end
    return res
end

function Scan.BuildIconAtlas()
    -- 100% Read-Only & Offline: harvest real rbxassetid:// icons strictly separated by category
    local function scanModuleTable(tbl, cat, depth, visited)
        if type(tbl) ~= "table" or depth > 3 then return end
        visited = visited or {}
        if visited[tbl] then return end
        visited[tbl] = true
        for k, v in pairs(tbl) do
            if type(v) == "table" then
                local entryName = (type(v.Name) == "string" and v.Name) or (type(v.DisplayName) == "string" and v.DisplayName) or (type(v.Type) == "string" and v.Type) or (type(k) == "string" and k) or ""
                local foundIcon = false
                for _, fk in ipairs({ "Icon", "Image", "Thumbnail", "Texture", "Sprite", "FaceIcon", "Decal", "Portrait", "Img", "AssetId" }) do
                    local fv = v[fk]
                    if fv ~= nil and entryName ~= "" and not Core.IsBadIconKey(entryName) then
                        if Core.RegisterIcon(entryName, fv, cat, true) then foundIcon = true end
                        if type(k) == "string" and not Core.IsBadIconKey(k) then
                            Core.RegisterIcon(k, fv, cat, true)
                        end
                        if type(v.Type) == "string" and not Core.IsBadIconKey(v.Type) then
                            Core.RegisterIcon(v.Type, fv, cat, true)
                        end
                    end
                end
                if not foundIcon and depth < 2 then
                    scanModuleTable(v, cat, depth + 1, visited)
                end
            end
        end
    end

    -- Source 1: Authoritative ReplicatedStorage modules mapped explicitly to each category
    local modSpecs = {
        { Name = "BeeTypes", Cat = "bee" },
        { Name = "EggTypes", Cat = "item" },
        { Name = "PlanterTypes", Cat = "item" },
        { Name = "ItemTypes", Cat = "item" },
        { Name = "BeequipTypes", Cat = "beequip" },
        { Name = "ToyTypes", Cat = "beequip" },
        { Name = "AmuletTypes", Cat = "amulet" },
        { Name = "CollectorTypes", Cat = "gear" },
        { Name = "Accessories", Cat = "gear" },
        { Name = "BootsTypes", Cat = "gear" },
        { Name = "BackpackTypes", Cat = "gear" },
        { Name = "HatTypes", Cat = "gear" },
        { Name = "BeltTypes", Cat = "gear" },
        { Name = "GuardTypes", Cat = "gear" },
        { Name = "SprinklerTypes", Cat = "gear" },
        { Name = "BuffTileTypes", Cat = "buff" },
        { Name = "Buffs", Cat = "buff" },
        { Name = "PassiveTypes", Cat = "buff" },
        { Name = "AbilityTypes", Cat = "buff" },
        { Name = "TileTypes", Cat = "buff" },
    }
    for _, spec in ipairs(modSpecs) do
        pcall(function()
            local mod = ReplicatedStorage:FindFirstChild(spec.Name)
            if not mod then
                for _, ch in ipairs(ReplicatedStorage:GetDescendants()) do
                    if ch.Name == spec.Name and ch:IsA("ModuleScript") then mod = ch break end
                end
            end
            if not mod or not mod:IsA("ModuleScript") then return end
            local okReq, t = pcall(require, mod)
            if not okReq or type(t) ~= "table" then return end
            scanModuleTable(t, spec.Cat, 0, {})
            for _, getter in ipairs({ "GetTypes", "GetAll", "Get" }) do
                if type(t[getter]) == "function" then
                    local okG, gt = pcall(function() return t[getter]() end)
                    if okG and type(gt) == "table" then scanModuleTable(gt, spec.Cat, 0, {}) end
                end
            end
        end)
    end

    -- Source 2: workspace.Honeycombs -> strictly "bee" category (never overwrites BeeTypes)
    pcall(function()
        local hives = workspace:FindFirstChild("Honeycombs")
        if not hives then return end
        for _, hive in ipairs(hives:GetChildren()) do
            local cells = hive:FindFirstChild("Cells")
            if cells then
                for _, cell in ipairs(cells:GetChildren()) do
                    local ct = cell:FindFirstChild("CellType")
                    local bType = (ct and ct:IsA("StringValue")) and Core.Trim(ct.Value) or ""
                    if bType ~= "" and bType ~= "Empty" and not Core.IsBadIconKey(bType) then
                        local bestAid = ""
                        for _, d in ipairs(cell:GetDescendants()) do
                            local nmL = string.lower(d.Name)
                            if d:IsA("Decal") or d:IsA("Texture") then
                                local aid = Core.ExtractAssetId(d.Texture)
                                if aid ~= "" then
                                    if string.find(nmL, "face", 1, true) or string.find(nmL, "icon", 1, true) or string.find(nmL, "bee", 1, true) or string.find(nmL, "decal", 1, true) then
                                        bestAid = aid
                                        break
                                    elseif bestAid == "" then
                                        bestAid = aid
                                    end
                                end
                            elseif d:IsA("ImageLabel") and d.Image ~= "" then
                                local aid = Core.ExtractAssetId(d.Image)
                                if aid ~= "" then
                                    if string.find(nmL, "face", 1, true) or string.find(nmL, "icon", 1, true) or string.find(nmL, "bee", 1, true) then
                                        bestAid = aid
                                        break
                                    elseif bestAid == "" then
                                        bestAid = aid
                                    end
                                end
                            end
                        end
                        if bestAid ~= "" then
                            Core.RegisterIcon(bType, bestAid, "bee", false)
                            Core.RegisterIcon(bType .. " Bee", bestAid, "bee", false)
                        end
                    end
                end
            end
        end
    end)

    -- Source 3: PlayerGui.ScreenGui.Menus strictly scoped per menu category
    pcall(function()
        local root = Core.GetGuiMenusRoot()
        if not root then return end
        local menuCats = {
            eggs = "item",
            bees = "bee",
            amulets = "amulet",
            amulet = "amulet",
            beequips = "beequip",
            toys = "beequip",
            shop = "gear",
        }
        local function harvestRow(container, cat)
            local img = ""
            local bestTxt = ""
            local bestImgScore = -1
            for _, ch in ipairs(container:GetChildren()) do
                if Core.IsGoodGuiIcon(ch) then
                    local aid = Core.ExtractAssetId(ch.Image)
                    if aid ~= "" then
                        local score = 1
                        local okSz, sz = pcall(function() return ch.AbsoluteSize end)
                        if okSz and sz and sz.X > 0 and sz.Y > 0 then
                            local ratio = math.max(sz.X / sz.Y, sz.Y / sz.X)
                            if ratio <= 1.35 and sz.X >= 24 and sz.X <= 96 then score = 3
                            elseif ratio <= 1.8 then score = 2 end
                        end
                        if score > bestImgScore then
                            bestImgScore = score
                            img = aid
                        end
                    end
                elseif ch:IsA("TextLabel") and ch.Text and #ch.Text >= 3 and #ch.Text <= 32 then
                    local t = Core.Trim(ch.Text)
                    if not string.find(t, ".", 1, true) and not string.find(t, ":", 1, true) and not string.match(t, "^[%d%p%s]+$") and not string.match(t, "^[xX]%d") and not Core.IsBadIconKey(t) then
                        if #t > #bestTxt then bestTxt = t end
                    end
                end
            end
            if img ~= "" and bestTxt ~= "" then
                Core.RegisterIcon(bestTxt, img, cat, false)
            end
        end

        for _, m in ipairs(root:GetChildren()) do
            local cat = m:IsA("GuiObject") and menuCats[string.lower(m.Name)] or nil
            if cat then
                local seenN = 0
                for _, d in ipairs(m:GetDescendants()) do
                    if d:IsA("Frame") or d:IsA("ImageButton") or d:IsA("TextButton") then
                        seenN = seenN + 1
                        if seenN <= 650 then harvestRow(d, cat) end
                    end
                end
            end
        end
    end)

    -- Source 4: Live Buffs in PlayerGui.ScreenGui.TileGrid -> strictly "buff" category
    pcall(function()
        local sg = PlayerGui:FindFirstChild("ScreenGui")
        local grid = sg and sg:FindFirstChild("TileGrid")
        if not grid then return end
        for _, tile in ipairs(grid:GetChildren()) do
            if tile:IsA("GuiObject") and tile.Visible and not Core.IsGenericTileName(tile.Name) then
                for _, d in ipairs(tile:GetDescendants()) do
                    if (d:IsA("ImageLabel") or d:IsA("ImageButton")) and d.Image ~= "" then
                        if Core.RegisterIcon(tile.Name, d.Image, "buff", false) then break end
                    end
                end
            end
        end
    end)
    return State.IconCount
end

function Scan.BuffsAndNectars(cache)
    local res = { Nectars = {}, Planters = {}, Buffs = {}, BuffItems = {}, BuffCount = 0 }
    if type(cache) == "table" then
        local nSrc = cache.Nectars or cache.Nectar
        if type(nSrc) == "table" then
            for _, nk in ipairs(Const.NECTAR_NAMES) do
                local v = nSrc[nk]
                if type(v) == "number" then
                    res.Nectars[nk] = (v <= 1.01) and string.format("%.0f%% (%.1fชม.)", v * 100, v * 24) or string.format("%.1fชม.", v / 3600)
                elseif type(v) == "table" and tonumber(v.Duration or v.Time) then
                    res.Nectars[nk] = string.format("%.1fชม.", tonumber(v.Duration or v.Time) / 3600)
                end
            end
        end
        if type(cache.Planters) == "table" then
            for _, p in pairs(cache.Planters) do
                if type(p) == "table" and p.Type then
                    table.insert(res.Planters, string.format("%s @ %s", tostring(p.Type), tostring(p.Field or "?")))
                end
            end
        end
    end
    local seen = {}
    pcall(function()
        local sg = PlayerGui:FindFirstChild("ScreenGui")
        local grid = sg and sg:FindFirstChild("TileGrid")
        if not grid then return end
        for _, tile in ipairs(grid:GetChildren()) do
            if tile:IsA("GuiObject") and tile.Visible then
                local stackTxt = ""
                local imgId = ""
                local imgColor = nil
                for _, d in ipairs(tile:GetDescendants()) do
                    if d:IsA("TextLabel") and d.Visible and d.Text and #d.Text > 0 and #d.Text <= 14 then
                        if #d.Text > #stackTxt then stackTxt = d.Text end
                    elseif (d:IsA("ImageLabel") or d:IsA("ImageButton")) and imgId == "" and d.Image ~= "" then
                        local aid = Core.ExtractAssetId(d.Image)
                        if aid ~= "" then
                            imgId = aid
                            imgColor = d.ImageColor3
                        end
                    end
                end
                local nm = Core.IdentifyBuffTile(tile, imgId, stackTxt)
                if nm == "" then nm = "Buff" end
                local label = (stackTxt ~= "") and (nm .. " (" .. stackTxt .. ")") or nm
                if not seen[label] and #res.BuffItems < 48 then
                    seen[label] = true
                    table.insert(res.Buffs, label)
                    table.insert(res.BuffItems, {
                        Name = nm,
                        Stack = stackTxt,
                        Image = imgId,
                        BgColor = tile.BackgroundColor3,
                        ImgColor = imgColor,
                        Label = label,
                    })
                end
            end
        end
    end)
    res.BuffCount = #res.Buffs
    return res
end

function Scan.RunAll(targetPlayer)
    local cache = Scan.TryGetStatCache()
    Scan.BuildIconAtlas()
    local acc = Scan.Account(cache)
    local stats = Scan.AllStats(cache)
    local equip = Scan.Equipment(cache)
    local amu = Scan.Amulets(cache)
    local hive = Scan.Hive(cache, equip, targetPlayer or LocalPlayer)
    local inv = Scan.Inventory(cache)
    local extras = Scan.QuestsMilestonesAndExtras(cache, inv)
    local bn = Scan.BuffsAndNectars(cache)
    local data = {
        Timestamp = os.date("%Y-%m-%d %H:%M:%S"),
        Account = acc, Stats = stats, Equip = equip, Amulets = amu,
        Hive = hive, Inventory = inv, Extras = extras, BuffsNectars = bn,
    }
    State.Data = data
    State.LastLog = "สแกนเสร็จแล้วเมื่อ " .. os.date("%H:%M:%S")
    return data
end

function Scan.ReadInGameMenus()
    local root = Core.GetGuiMenusRoot()
    local saved, visited = {}, 0
    if root then
        local wanted = { eggs = true, amulets = true, amulet = true, stats = true, system = true, beequips = true, badges = true, quests = true, bees = true }
        for _, ch in ipairs(root:GetChildren()) do
            if ch:IsA("GuiObject") and wanted[string.lower(ch.Name)] then
                saved[ch] = ch.Visible
                visited = visited + 1
                pcall(function() ch.Visible = true end)
                task.wait(0.16)
            end
        end
        Scan.BuildIconAtlas()
    end
    local data = Scan.RunAll(Core.FindPlayerByName(State.SelectedHiveOwner))
    for obj, wasVis in pairs(saved) do
        pcall(function() if obj and obj.Parent then obj.Visible = wasVis end end)
    end
    State.LastLog = string.format("สแกนลึก %d เมนู + ดึงรูปในเกม %d รูป (%s)", visited, State.IconCount, os.date("%H:%M:%S"))
    return data
end

-- ===== Real-Time Buff Continuity Monitor (100% Offline & Read-Only) =====
function Monitor.Reset()
    State.BuffMon = {
        Running = State.BuffMon and State.BuffMon.Running or true,
        StartedAt = os.clock(),
        Ticks = 0,
        StartHoney = nil,
        LastHoney = 0,
        HoneyGained = 0,
        BagSum = 0,
        BagMax = 0,
        LastBagPct = 0,
        HasBalloonTicks = 0,
        LastActiveCount = 0,
        CrashCount = 0,
        CrashLog = {},
        Buffs = {},
        Order = {},
        NextIdx = 0,
    }
    if State.MainFrame and UI.RenderBuffMonitor then pcall(UI.RenderBuffMonitor) end
end

function Monitor.ColorSig(c)
    if not c then return "255_255_255" end
    return string.format("%d_%d_%d",
        math.floor((c.R or 1) * 255 + 0.5),
        math.floor((c.G or 1) * 255 + 0.5),
        math.floor((c.B or 1) * 255 + 0.5)
    )
end

function Monitor.Step()
    if not State.Alive then return end
    local bm = State.BuffMon
    if not bm or not bm.Running then return end

    bm.Ticks = bm.Ticks + 1
    local _, _, honey, pct = Core.GetCoreStats()
    honey = tonumber(honey) or 0
    pct = tonumber(pct) or 0
    if bm.StartHoney == nil and honey > 0 then bm.StartHoney = honey end
    bm.LastHoney = honey
    if bm.StartHoney and honey >= bm.StartHoney then
        bm.HoneyGained = honey - bm.StartHoney
    end
    bm.BagSum = bm.BagSum + pct
    bm.LastBagPct = pct
    if pct > bm.BagMax then bm.BagMax = pct end
    if Core.HasHiveBalloon() then
        bm.HasBalloonTicks = bm.HasBalloonTicks + 1
    end

    local present = {}
    local curActive = 0
    pcall(function()
        local sg = PlayerGui:FindFirstChild("ScreenGui")
        local grid = sg and sg:FindFirstChild("TileGrid")
        if not grid then return end
        for _, tile in ipairs(grid:GetChildren()) do
            if tile:IsA("GuiObject") and tile.Visible then
                local stackTxt = ""
                local imgId = ""
                local imgColor = nil
                local bgColor = tile.BackgroundColor3
                for _, d in ipairs(tile:GetDescendants()) do
                    if d:IsA("TextLabel") and d.Visible and d.Text and #d.Text > 0 and #d.Text <= 14 then
                        if #d.Text > #stackTxt then stackTxt = Core.Trim(d.Text) end
                    elseif (d:IsA("ImageLabel") or d:IsA("ImageButton")) and imgId == "" and d.Image ~= "" then
                        local aid = Core.ExtractAssetId(d.Image)
                        if aid ~= "" then
                            imgId = aid
                            imgColor = d.ImageColor3
                        end
                    end
                end
                local resolved = Core.IdentifyBuffTile(tile, imgId, stackTxt)
                local key = (imgId ~= "")
                    and (imgId .. "#" .. Monitor.ColorSig(imgColor))
                    or ("T:" .. (resolved ~= "" and resolved or "Buff") .. ":" .. stackTxt)

                if not present[key] then
                    present[key] = true
                    curActive = curActive + 1
                    local entry = bm.Buffs[key]
                    if not entry then
                        bm.NextIdx = bm.NextIdx + 1
                        local dispName = (resolved ~= "") and resolved or ("Buff #" .. tostring(bm.NextIdx))
                        entry = {
                            Key = key,
                            Idx = bm.NextIdx,
                            Name = dispName,
                            IsAutoName = (resolved == ""),
                            Image = imgId,
                            BgColor = bgColor,
                            ImgColor = imgColor,
                            FirstTick = bm.Ticks,
                            ActiveTicks = 0,
                            DropCount = 0,
                            CurrentGap = 0,
                            MaxGap = 0,
                            WasActive = false,
                            IsActive = true,
                            CurrentStack = stackTxt,
                            MaxStackNum = 0,
                            StackSum = 0,
                            StackSamples = 0,
                            FullTicks = 0,
                            HasDecimal = false,
                        }
                        bm.Buffs[key] = entry
                        table.insert(bm.Order, key)
                    else
                        if entry.IsAutoName and resolved ~= "" then
                            entry.Name = resolved
                            entry.IsAutoName = false
                        end
                        if imgId ~= "" and entry.Image == "" then entry.Image = imgId end
                        if bgColor then entry.BgColor = bgColor end
                        if imgColor then entry.ImgColor = imgColor end
                    end
                    entry.CurrentStack = stackTxt
                    local num = tonumber(string.match(stackTxt, "([%d%.]+)"))
                    if num then
                        if string.find(stackTxt, "%.", 1, true) then entry.HasDecimal = true end
                        if num > entry.MaxStackNum then entry.MaxStackNum = num end
                        entry.StackSum = entry.StackSum + num
                        entry.StackSamples = entry.StackSamples + 1
                        if (entry.HasDecimal and num >= 5.9) or (not entry.HasDecimal and num >= 10 and entry.MaxStackNum <= 15) then
                            entry.FullTicks = entry.FullTicks + 1
                        end
                    end
                end
            end
        end
    end)

    for _, key in ipairs(bm.Order) do
        local entry = bm.Buffs[key]
        if present[key] then
            entry.ActiveTicks = entry.ActiveTicks + 1
            entry.IsActive = true
            entry.CurrentGap = 0
            entry.WasActive = true
        else
            entry.IsActive = false
            if entry.WasActive then
                entry.DropCount = entry.DropCount + 1
            end
            entry.WasActive = false
            entry.CurrentGap = entry.CurrentGap + 1
            if entry.CurrentGap > entry.MaxGap then
                entry.MaxGap = entry.CurrentGap
            end
        end
    end

    if bm.LastActiveCount >= 6 and (bm.LastActiveCount - curActive) >= 4 then
        bm.CrashCount = bm.CrashCount + 1
        local stamp = string.format("%s (%d→%d บัพ)", os.date("%H:%M:%S"), bm.LastActiveCount, curActive)
        table.insert(bm.CrashLog, stamp)
        if #bm.CrashLog > 15 then table.remove(bm.CrashLog, 1) end
    end
    bm.LastActiveCount = curActive
end

function Monitor.Classify(entry, totalTicks)
    local uptime = (totalTicks > 0) and (entry.ActiveTicks / totalTicks * 100) or 0
    if uptime >= 85 and entry.MaxGap <= 15 then
        return uptime, "ต่อเนื่อง", UI.THEME.Green
    elseif uptime >= 55 and entry.MaxGap <= 45 then
        return uptime, "หลุดบ้าง", UI.THEME.Amber
    end
    return uptime, "ขาดช่วง", UI.THEME.Red
end

function Monitor.SortedEntries()
    local bm = State.BuffMon
    local list = {}
    for _, key in ipairs(bm.Order) do
        table.insert(list, bm.Buffs[key])
    end
    table.sort(list, function(a, b)
        local ua = (bm.Ticks > 0) and (a.ActiveTicks / bm.Ticks) or 0
        local ub = (bm.Ticks > 0) and (b.ActiveTicks / bm.Ticks) or 0
        local aDyn = (a.DropCount > 0 or ua < 0.995) and 1 or 0
        local bDyn = (b.DropCount > 0 or ub < 0.995) and 1 or 0
        if aDyn ~= bDyn then return aDyn > bDyn end
        if math.abs(ua - ub) > 0.005 then return ua < ub end
        if a.DropCount ~= b.DropCount then return a.DropCount > b.DropCount end
        return a.Name < b.Name
    end)
    return list
end

function Monitor.FormatClock(sec)
    sec = math.max(0, math.floor(tonumber(sec) or 0))
    local h = math.floor(sec / 3600)
    local m = math.floor((sec % 3600) / 60)
    local s = sec % 60
    if h > 0 then return string.format("%d:%02d:%02d", h, m, s) end
    return string.format("%02d:%02d", m, s)
end

function Monitor.StartLoop()
    task.spawn(function()
        while State.Alive do
            pcall(Monitor.Step)
            if State.BuffMon.Ticks % 2 == 0 and State.MainFrame and State.MainFrame.Visible and State.ActiveTab == "บัพสด" then
                pcall(UI.RenderBuffMonitor)
            end
            task.wait(1)
        end
    end)
end

-- ===== Auto Audit & Craft Readiness =====
function Audit.CheckCraftReadiness(equip, inv)
    local out, raw = {}, (inv and inv.RawMap) or {}
    for _, rec in ipairs(Const.RECIPES) do
        if equip and equip[rec.Slot] == rec.Name then
            table.insert(out, { Name = rec.Name, Owned = true, Text = "✅ " .. rec.Name .. ": มีแล้ว!" })
        else
            local missing = {}
            for mat, reqQty in pairs(rec.Need) do
                local have = raw[mat] or 0
                if have < reqQty then
                    table.insert(missing, string.format("%s ขาด %s (%s/%s)", mat, Core.FormatNum(reqQty - have), Core.FormatNum(have), Core.FormatNum(reqQty)))
                end
            end
            table.sort(missing)
            if #missing == 0 then
                table.insert(out, { Name = rec.Name, Owned = false, Text = "🟢 " .. rec.Name .. ": ของครบพร้อมคราฟต์! (เช็ก Honey/เควสเพิ่ม)" })
            else
                table.insert(out, { Name = rec.Name, Owned = false, Text = "🔧 " .. rec.Name .. " (โดยประมาณ): " .. table.concat(missing, ", ") })
            end
        end
    end
    return out
end

function Audit.BuildDiagnosis(data)
    if not data then return { "• กดสแกนก่อนเพื่อเริ่มวิเคราะห์" } end
    local tips = {}
    local eq, amu, hive = data.Equip, data.Amulets, data.Hive
    local isRed = (amu.DetectedStyle == "Red")
    if amu.ByType.Star then
        local pList = amu.ByType.Star.Passives or {}
        if #pList == 0 then
            table.insert(tips, "• SSA: ยังอ่าน Passive ไม่ติด — กด '📂 สแกนลึก' หรือส่ง Debug Keys")
        elseif not isRed and not string.find(Core.NormalizeKey(table.concat(pList, " ")), "popstar", 1, true) then
            table.insert(tips, "• SSA รังฟ้า: ยังไม่พบ Pop Star")
        elseif isRed and not string.find(Core.NormalizeKey(table.concat(pList, " ")), "scorchingstar", 1, true) then
            table.insert(tips, "• SSA รังแดง: ยังไม่พบ Scorching Star")
        end
        if amu.SSAScore >= 4 then
            table.insert(tips, string.format("• SSA สแตทดีมาก (%d/5 %s) — ยังไม่ต้องรี SSA เก็บเงินอัพผึ้งก่อน!", amu.SSAScore, amu.DetectedStyle))
        elseif amu.SSAScore > 0 then
            table.insert(tips, string.format("• SSA สแตทตรงสายได้ %d/5 — ยังอัปเกรดเป็น 4/5 หรือ 5/5 ได้", amu.SSAScore))
        end
    end
    if not isRed and hive.BeeCounts then
        local buoy, tad = hive.BeeCounts.Buoyant or 0, hive.BeeCounts.Tadpole or 0
        if buoy > 0 and tad > 0 and buoy < tad then
            table.insert(tips, string.format("• Buoyant (%d) น้อยกว่า Tadpole (%d) — ควรเพิ่ม Buoyant ให้ได้ 13-16+ ตัว!", buoy, tad))
        end
    end
    if hive.Source ~= "ClientStatCache" then
        table.insert(tips, "⚠ รังอ่านจาก Workspace — กด '🔎 คัดลอก Debug Keys' ส่งมาให้ปรับคีย์ Honeycomb จริงได้")
    end
    if hive.BeequipWornCount == 0 then
        table.insert(tips, "• ยังไม่พบ Beequip ผูกบนตัวผึ้ง — กด '🔎 คัดลอก Debug Keys' ส่งมาให้แมปชื่อคีย์จริงได้")
    end
    if #tips == 0 then table.insert(tips, "• ข้อมูลครบถ้วนและอยู่ในเกณฑ์ดี 👍") end
    return tips
end

-- ===== Reports & Targeted Schema Debug Dumper =====
function Report.BuildShort(data)
    if not data then return "ยังไม่มีข้อมูลสแกน" end
    local acc, eq, amu, hive = data.Account, data.Equip, data.Amulets, data.Hive
    local topBees = {}
    for i = 1, math.min(6, #hive.BeeBreakdown) do table.insert(topBees, hive.BeeBreakdown[i]) end
    local lvTxt = (hive.AvgLevel > 0) and string.format("Lv%d-%d (เฉลี่ย %.1f)", hive.MinLevel, hive.MaxLevel, hive.AvgLevel) or "-"
    return table.concat({
        string.format("[ผึ้งไทย Inspector v%s] %s | %s", Const.VERSION, acc.DisplayName, data.Timestamp),
        string.format("Honey: %s (รวม %s) | กระเป๋า: %.1f%%", Core.FormatNum(acc.Honey), Core.FormatNum(acc.TotalHoney), acc.BagPct),
        string.format("ของใส่: %s | %s | %s | %s | รองเท้า:%s | L:%s R:%s", eq.Collector, eq.Hat, eq.Container, eq.Belt, eq.Boots, eq.LeftGuard, eq.RightGuard),
        string.format("สร้อย: %d/7 | SSA: %s", amu.FoundCount, amu.SSASummary),
        string.format("รัง %s (#%s [%s]): %d/%d (G%d, Mut:%d, BQ:%d) | %s", hive.Owner, hive.HiveSlot, hive.Source, hive.OccupiedBees, hive.TotalCells, hive.GiftedCount, hive.MutationCount, hive.BeequipWornCount, lvTxt),
        "ผึ้งเด่น: " .. (#topBees > 0 and table.concat(topBees, ", ") or "-"),
    }, "\n")
end

function Report.BuildFull(data)
    if not data then return "ยังไม่มีข้อมูลสแกน" end
    local acc, stats, eq, amu, hive, inv, ext, bn = data.Account, data.Stats, data.Equip, data.Amulets, data.Hive, data.Inventory, data.Extras, data.BuffsNectars
    local lvTxt = (hive.AvgLevel > 0) and string.format("Lv.%d - Lv.%d (เฉลี่ย %.2f)", hive.MinLevel, hive.MaxLevel, hive.AvgLevel) or "อ่านเลเวลไม่ได้"
    local lines = {
        "=== รายงานตรวจทั้งบัญชี: ผึ้งไทย Inspector v" .. Const.VERSION .. " (Offline Read-Only) ===",
        string.format("ผู้เล่น: %s (@%s) | เวลาสแกน: %s | Cache: %s", acc.DisplayName, acc.Name, data.Timestamp, tostring(acc.CacheOK)),
        string.format("Honey ปัจจุบัน: %s | Honey รวมตลอดกาล: %s | กระเป๋า: %s/%s (%.1f%%)", Core.FormatNum(acc.Honey), Core.FormatNum(acc.TotalHoney), Core.FormatNum(acc.Pollen), Core.FormatNum(acc.Capacity), acc.BagPct),
        "",
        "--- 1. ค่าสเตตัสทั้งหมด (" .. tostring(stats.Count) .. " ค่า | Source: " .. stats.Source .. ") ---",
    }
    for _, it in ipairs(stats.Items) do table.insert(lines, string.format("• [%s] %s: %s", it.Group, it.Name, it.Value)) end
    table.insert(lines, "")
    table.insert(lines, "--- 2. ของสวมใส่ & Beequips (Source: " .. eq.Source .. ") ---")
    table.insert(lines, string.format("ไม้: %s | หน้ากาก: %s | กระเป๋า: %s", eq.Collector, eq.Hat, eq.Container))
    table.insert(lines, string.format("รองเท้า: %s | เข็มขัด: %s | การ์ด: %s / %s", eq.Boots, eq.Belt, eq.LeftGuard, eq.RightGuard))
    table.insert(lines, string.format("ร่ม: %s | สปริงเกอร์: %s", eq.Parachute, eq.Sprinkler))
    table.insert(lines, "Beequips ที่ใส่อยู่ (" .. tostring(#eq.EquippedBeequips) .. " ชิ้น):")
    for _, bq in ipairs(eq.EquippedBeequips) do
        table.insert(lines, "  - " .. (bq.Slot ~= "" and ("[ช่อง " .. bq.Slot .. "] ") or "") .. bq.Desc)
    end
    if #eq.StoredBeequips > 0 then
        table.insert(lines, "Beequips ในกล่องเก็บ (" .. tostring(#eq.StoredBeequips) .. " ชิ้น):")
        for i = 1, math.min(24, #eq.StoredBeequips) do table.insert(lines, "  - " .. eq.StoredBeequips[i].Desc) end
    end
    table.insert(lines, "")
    table.insert(lines, "--- 3. สร้อยคอทั้งหมด (" .. tostring(amu.FoundCount) .. "/7 | Source: " .. amu.Source .. ") ---")
    table.insert(lines, "คะแนน SSA: " .. amu.SSASummary)
    for _, key in ipairs(Const.AMULET_ORDER) do
        local e = amu.ByType[key]
        if e then
            local hdr = Const.AMULET_TITLES[key] .. (e.Tier ~= "" and (" [" .. e.Tier .. "]") or "")
            local pTxt = (#e.Passives > 0) and (" | Passive: " .. table.concat(e.Passives, ", ")) or ""
            table.insert(lines, "• " .. hdr .. pTxt .. " => " .. (#e.Stats > 0 and table.concat(e.Stats, ", ") or "-"))
        else
            table.insert(lines, "• " .. Const.AMULET_TITLES[key] .. " => ไม่พบข้อมูล")
        end
    end
    table.insert(lines, "")
    table.insert(lines, string.format("--- 4. รัง & เลเวลผึ้ง (%s | ช่อง #%s | Source: %s) ---", hive.Owner, hive.HiveSlot, hive.Source))
    table.insert(lines, string.format("ผึ้ง: %d/%d (ว่าง %d) | Gifted: %d | Mutation: %d | ใส่ Beequip: %d ตัว | %s",
        hive.OccupiedBees, hive.TotalCells, hive.EmptyCells, hive.GiftedCount, hive.MutationCount, hive.BeequipWornCount, lvTxt))
    table.insert(lines, "Histogram เลเวล: " .. (#hive.LevelHistLines > 0 and table.concat(hive.LevelHistLines, " | ") or "-"))
    table.insert(lines, "สรุปชนิดผึ้ง: " .. (#hive.BeeBreakdown > 0 and table.concat(hive.BeeBreakdown, ", ") or "-"))
    if #hive.MutationSummary > 0 then table.insert(lines, "Mutation: " .. table.concat(hive.MutationSummary, ", ")) end
    table.insert(lines, "รายละเอียดรายตัว (ช่อง | ผึ้ง | Lv | Gifted | Mutation | Beequip):")
    for _, s in ipairs(hive.Slots) do
        local g = s.Gifted and "G" or "-"
        local lv = s.Level > 0 and ("Lv." .. tostring(s.Level)) or "Lv.?"
        local mut = s.Mutation ~= "" and (" | Mut:" .. s.Mutation) or ""
        local bq = s.Beequip ~= "" and (" | ใส่:" .. s.Beequip) or ""
        table.insert(lines, string.format("  #%s: %s (%s, %s)%s%s", s.Slot, s.Bee, lv, g, mut, bq))
    end
    table.insert(lines, "")
    table.insert(lines, "--- 5. คลังของทั้งหมด (" .. tostring(inv.TotalKinds) .. " ชนิด) ---")
    for _, grp in ipairs(inv.Groups) do
        local parts = {}
        for _, it in ipairs(grp.Items) do table.insert(parts, string.format("%s: %s", it.Name, Core.FormatNum(it.Count))) end
        table.insert(lines, grp.Title .. " => " .. table.concat(parts, ", "))
    end
    table.insert(lines, "")
    table.insert(lines, "--- 6. เควส / ตรา / ความพร้อมคราฟต์ ---")
    table.insert(lines, string.format("Drives: R=%d B=%d W=%d G=%d | Badges: GM=%d M=%d Ace=%d", ext.Drives.Red, ext.Drives.Blue, ext.Drives.White, ext.Drives.Glitched, ext.Badges.Grandmaster, ext.Badges.Master, ext.Badges.Ace))
    for _, cr in ipairs(Audit.CheckCraftReadiness(eq, inv)) do table.insert(lines, cr.Text) end
    table.insert(lines, "")
    table.insert(lines, "--- 7. คำแนะนำวิเคราะห์ ---")
    for _, t in ipairs(Audit.BuildDiagnosis(data)) do table.insert(lines, t) end
    if State.BuffMon and State.BuffMon.Ticks >= 10 then
        table.insert(lines, "")
        table.insert(lines, "--- 8. ผลจับเวลาความต่อเนื่องบัพจริง (ย่อ) ---")
        table.insert(lines, Report.BuildBuffContinuity())
    end
    return table.concat(lines, "\n")
end

function Report.BuildBuffContinuity()
    local bm = State.BuffMon
    if not bm or bm.Ticks == 0 then
        return "ยังไม่มีข้อมูลจับเวลาบัพ (รออย่างน้อย 5-10 วินาที)"
    end
    local hrRate = (bm.Ticks >= 10) and (bm.HoneyGained / bm.Ticks * 3600) or 0
    local avgBag = (bm.Ticks > 0) and (bm.BagSum / bm.Ticks) or 0
    local balloonPct = (bm.Ticks > 0) and (bm.HasBalloonTicks / bm.Ticks * 100) or 0
    local lines = {
        string.format("=== ผลตรวจสอบการวนบัพจริง: ผึ้งไทย Inspector v%s ===", Const.VERSION),
        string.format("ระยะเวลาจับ: %s (%d วินาที) | สถานะ: %s", Monitor.FormatClock(bm.Ticks), bm.Ticks, bm.Running and "กำลังจับเวลา" or "หยุดชั่วคราว"),
        string.format("Honey ที่ได้เพิ่ม: %s (อัตรา ~%s/ชม.)", Core.FormatNum(bm.HoneyGained), Core.FormatNum(hrRate)),
        string.format("กระเป๋าเฉลี่ย: %.1f%% (สูงสุด %.1f%%) | มี Hive Balloon: %.0f%%", avgBag, bm.BagMax, balloonPct),
        string.format("จังหวะบัพตกฮวบ (ออกนอกทุ่ง/รีเซ็ต): %d ครั้ง%s", bm.CrashCount, (#bm.CrashLog > 0) and (" [" .. table.concat(bm.CrashLog, ", ") .. "]") or ""),
        "",
        string.format("--- รายละเอียดบัพทั้งหมด (%d บัพ | เรียงจากหลุดบ่อยไปนิ่ง) ---", #bm.Order),
    }
    for _, e in ipairs(Monitor.SortedEntries()) do
        local up, st = Monitor.Classify(e, bm.Ticks)
        local mark = (st == "ต่อเนื่อง") and "🟢" or ((st == "หลุดบ้าง") and "🟡" or "🔴")
        local avgStk = (e.StackSamples > 0) and (e.StackSum / e.StackSamples) or 0
        local stkTxt = (e.CurrentStack ~= "") and e.CurrentStack or "หลุดอยู่"
        local maxTxt = e.HasDecimal and string.format("%.2f", e.MaxStackNum) or string.format("%.0f", e.MaxStackNum)
        local avgTxt = e.HasDecimal and string.format("%.2f", avgStk) or string.format("%.1f", avgStk)
        local idPart = (e.Image ~= "") and (" | Icon: " .. e.Image) or ""
        table.insert(lines, string.format("• [%s %s] %s | Uptime: %.0f%% (%d/%dวิ) | หลุด: %d ครั้ง | ขาดนานสุด: %dวิ | Stack: %s (เฉลี่ย %s / สูงสุด %s)%s",
            mark, st, e.Name, up, e.ActiveTicks, bm.Ticks, e.DropCount, e.MaxGap, stkTxt, avgTxt, maxTxt, idPart))
    end
    return table.concat(lines, "\n")
end

-- Sanitized schema key dumper including 1 sample Honeycomb cell & 1 sample Toy/Beequip!
function Report.BuildDebugKeyDump()
    local lines = { "=== Debug Keys v" .. Const.VERSION .. " (Offline Read-Only) ===" }
    local cache = Scan.TryGetStatCache()
    if type(cache) ~= "table" then
        table.insert(lines, "ClientStatCache: nil / blocked")
    else
        local topKeys = Core.SortedKeys(cache)
        local topSum = {}
        for _, k in ipairs(topKeys) do table.insert(topSum, k .. "(" .. type(cache[k]) .. ")") end
        table.insert(lines, "Top (" .. tostring(#topKeys) .. "): " .. table.concat(topSum, ", "))

        local function sampleSchema(label, tbl)
            if type(tbl) ~= "table" then return end
            local ks = Core.SortedKeys(tbl)
            local sample = {}
            for i = 1, math.min(18, #ks) do
                local key = ks[i]
                table.insert(sample, key .. "(" .. type(tbl[key]) .. ")")
            end
            table.insert(lines, string.format("[%s] (%d): %s", label, #ks, table.concat(sample, ", ")))
        end

        if type(cache.Honeycomb) == "table" then
            sampleSchema("Honeycomb", cache.Honeycomb)
            for k1, v1 in pairs(cache.Honeycomb) do
                if type(v1) == "table" then
                    if v1.Type or v1.BeeType then
                        sampleSchema("Cell:" .. tostring(k1), v1)
                        break
                    else
                        for k2, cell in pairs(v1) do
                            if type(cell) == "table" then
                                sampleSchema("Cell:" .. tostring(k1) .. "," .. tostring(k2), cell)
                                break
                            end
                        end
                        break
                    end
                end
            end
        end

        local dumped = {}
        for _, k in ipairs(topKeys) do
            local kl = string.lower(k)
            if string.find(kl, "beequip", 1, true) or string.find(kl, "toy", 1, true) or string.find(kl, "equip", 1, true) or string.find(kl, "case", 1, true) or kl == "amulets" or kl == "modifiers" or kl == "nectars" then
                local sub = cache[k]
                if type(sub) == "table" and not dumped[k] then
                    dumped[k] = true
                    sampleSchema(k, sub)
                    for sk, sv in pairs(sub) do
                        if type(sv) == "table" then
                            sampleSchema(k .. "[" .. tostring(sk) .. "]", sv)
                            break
                        end
                    end
                end
            end
        end
    end
    pcall(function()
        local root = Core.GetGuiMenusRoot()
        if not root then return end
        for _, m in ipairs(root:GetChildren()) do
            if string.find(string.lower(m.Name), "beequip", 1, true) then
                local chNames = {}
                for _, ch in ipairs(m:GetChildren()) do
                    table.insert(chNames, ch.Name .. "(" .. ch.ClassName .. ")")
                    if #chNames >= 20 then break end
                end
                table.insert(lines, "GUI " .. m.Name .. ": " .. table.concat(chNames, ", "))
            end
        end
    end)
    return string.sub(table.concat(lines, "\n"), 1, 3800)
end

function Report.CopyToClipboard(text)
    if State.ReportBox and State.ReportBox.Parent then State.ReportBox.Text = text end
    local fn = (type(setclipboard) == "function" and setclipboard)
        or (type(toclipboard) == "function" and toclipboard)
        or (type(syn) == "table" and type(syn.write_clipboard) == "function" and syn.write_clipboard)
    local copied = fn and pcall(function() fn(text) end) or false
    State.LastLog = copied and "📋 คัดลอกลงคลิปบอร์ดแล้ว!" or "⚠ ก๊อปอัตโนมัติไม่ได้ — เลือกก๊อปในกล่องด้านล่าง"
    if UI.RenderBuffMonitor then pcall(UI.RenderBuffMonitor) end
    if UI.FooterStatus then UI.FooterStatus.Text = State.LastLog end
    return copied
end

-- ===== Atlas v1.0 Styled Offline UI + Real In-Game Icons (8 Tabs) =====
UI.THEME = {
    BG = Color3.fromRGB(20, 21, 23),         -- #141517 Matte dark charcoal
    Sidebar = Color3.fromRGB(24, 26, 29),    -- #181A1D
    Divider = Color3.fromRGB(42, 45, 51),    -- #2A2D33
    ActiveTab = Color3.fromRGB(46, 50, 58),  -- #2E323A Subtle pill
    Card = Color3.fromRGB(35, 37, 42),       -- #23252A Flat clean card
    CardInner = Color3.fromRGB(28, 30, 34),  -- #1C1E22
    Border = Color3.fromRGB(48, 52, 60),     -- #30343C
    Header = Color3.fromRGB(37, 70, 122),    -- #25467A Atlas signature navy
    HeaderBtn = Color3.fromRGB(45, 86, 150),
    NeutralBtn = Color3.fromRGB(52, 55, 62),
    Text = Color3.fromRGB(238, 240, 244),
    Muted = Color3.fromRGB(154, 160, 172),
    Green = Color3.fromRGB(46, 175, 98),
    Amber = Color3.fromRGB(224, 158, 44),
    Red = Color3.fromRGB(205, 68, 68),
    Cyan = Color3.fromRGB(72, 178, 232),
}
UI.TabButtons = {}
UI.TabPages = {}

function UI.Corner(inst, r)
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, r or 6)
    c.Parent = inst
    return c
end

function UI.Stroke(inst, color, thick)
    local s = Instance.new("UIStroke")
    s.Color = color or UI.THEME.Border
    s.Thickness = thick or 1
    s.Parent = inst
    return s
end

function UI.ClearContainer(frame)
    if not frame then return end
    for _, ch in ipairs(frame:GetChildren()) do
        if ch:IsA("Frame") or ch:IsA("TextLabel") or ch:IsA("TextButton") or ch:IsA("ImageLabel") or ch:IsA("ImageButton") then
            ch:Destroy()
        end
    end
end

function UI.MakeDraggable(frame, handle)
    handle = handle or frame
    local dragging, dragInput, dragStart, startPos = false, nil, nil, nil
    Core.AddConn(handle.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging, dragStart, startPos = true, input.Position, frame.Position
            input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then dragging = false end
            end)
        end
    end))
    Core.AddConn(handle.InputChanged:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then dragInput = input end
    end))
    Core.AddConn(UserInputService.InputChanged:Connect(function(input)
        if input == dragInput and dragging then
            local delta = input.Position - dragStart
            frame.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
        end
    end))
end

function UI.SwitchTab(name)
    State.ActiveTab = name
    for k, p in pairs(UI.TabPages) do p.Visible = (k == name) end
    if name == "บัพสด" and UI.RenderBuffMonitor then pcall(UI.RenderBuffMonitor) end
    for k, b in pairs(UI.TabButtons) do
        local on = (k == name)
        b.BackgroundColor3 = on and UI.THEME.ActiveTab or UI.THEME.Sidebar
        b.BackgroundTransparency = on and 0 or 1
        b.TextColor3 = on and UI.THEME.Text or UI.THEME.Muted
    end
end

function UI.CreatePage(name, label)
    local page = Instance.new("ScrollingFrame")
    page.Name = "Page_" .. name
    page.Size = UDim2.new(1, -12, 1, -12)
    page.Position = UDim2.new(0, 6, 0, 6)
    page.BackgroundTransparency = 1
    page.BorderSizePixel = 0
    page.ScrollBarThickness = 3
    page.ScrollBarImageColor3 = UI.THEME.HeaderBtn
    page.AutomaticCanvasSize = Enum.AutomaticSize.Y
    page.CanvasSize = UDim2.new(0, 0, 0, 0)
    page.Visible = false
    page.Parent = UI.Content
    local lay = Instance.new("UIListLayout")
    lay.Padding = UDim.new(0, 6)
    lay.SortOrder = Enum.SortOrder.LayoutOrder
    lay.Parent = page
    local pad = Instance.new("UIPadding")
    pad.PaddingBottom = UDim.new(0, 10)
    pad.PaddingRight = UDim.new(0, 4)
    pad.Parent = page

    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(1, 0, 0, 29)
    btn.BackgroundColor3 = UI.THEME.ActiveTab
    btn.BackgroundTransparency = 1
    btn.BorderSizePixel = 0
    btn.AutoButtonColor = true
    btn.Font = Enum.Font.GothamMedium
    btn.TextSize = 11
    btn.TextColor3 = UI.THEME.Muted
    btn.TextXAlignment = Enum.TextXAlignment.Left
    btn.Text = "  " .. label
    btn.Parent = UI.Sidebar
    UI.Corner(btn, 6)
    Core.AddConn(btn.MouseButton1Click:Connect(function() UI.SwitchTab(name) end))
    UI.TabPages[name], UI.TabButtons[name] = page, btn
    return page
end

function UI.IconBox(parent, imgId, fallbackText, sizePx, bgColor, imgColor)
    sizePx = sizePx or 32
    local box = Instance.new("Frame")
    box.Size = UDim2.new(0, sizePx, 0, sizePx)
    box.BackgroundColor3 = bgColor or UI.THEME.Sidebar
    box.BorderSizePixel = 0
    box.ClipsDescendants = true
    box.Parent = parent
    UI.Corner(box, 6)
    UI.Stroke(box, UI.THEME.Border, 1)

    if imgId and imgId ~= "" then
        local im = Instance.new("ImageLabel")
        im.Size = UDim2.new(1, -4, 1, -4)
        im.Position = UDim2.new(0, 2, 0, 2)
        im.BackgroundTransparency = 1
        im.Image = imgId
        im.ScaleType = Enum.ScaleType.Fit
        if imgColor then im.ImageColor3 = imgColor end
        im.Parent = box
    else
        local fl = Instance.new("TextLabel")
        fl.Size = UDim2.new(1, 0, 1, 0)
        fl.BackgroundTransparency = 1
        fl.Font = Enum.Font.GothamBold
        fl.TextSize = math.max(9, math.floor(sizePx * 0.36))
        fl.TextColor3 = UI.THEME.Muted
        fl.Text = Core.FallbackMonogram(fallbackText)
        fl.Parent = box
    end
    return box
end

function UI.Card(parent, title)
    local card = Instance.new("Frame")
    card.Size = UDim2.new(1, 0, 0, 38)
    card.AutomaticSize = Enum.AutomaticSize.Y
    card.BackgroundColor3 = UI.THEME.Card
    card.BorderSizePixel = 0
    card.Parent = parent
    UI.Corner(card, 6)
    UI.Stroke(card, UI.THEME.Border, 1)
    local pad = Instance.new("UIPadding")
    pad.PaddingTop, pad.PaddingBottom, pad.PaddingLeft, pad.PaddingRight = UDim.new(0, 6), UDim.new(0, 7), UDim.new(0, 9), UDim.new(0, 9)
    pad.Parent = card
    local lay = Instance.new("UIListLayout")
    lay.Padding = UDim.new(0, 3)
    lay.Parent = card
    local h = Instance.new("TextLabel")
    h.Size = UDim2.new(1, 0, 0, 15)
    h.BackgroundTransparency = 1
    h.Font = Enum.Font.GothamBold
    h.TextSize = 11
    h.TextColor3 = UI.THEME.Text
    h.TextXAlignment = Enum.TextXAlignment.Left
    h.Text = title
    h.Parent = card
    local body = Instance.new("TextLabel")
    body.Size = UDim2.new(1, 0, 0, 14)
    body.AutomaticSize = Enum.AutomaticSize.Y
    body.BackgroundTransparency = 1
    body.Font = Enum.Font.Gotham
    body.TextSize = 10
    body.TextColor3 = UI.THEME.Muted
    body.TextXAlignment = Enum.TextXAlignment.Left
    body.TextYAlignment = Enum.TextYAlignment.Top
    body.TextWrapped = true
    body.Text = "กดสแกนเพื่อดึงข้อมูล..."
    body.Parent = card
    return body
end

function UI.GridContainer(parent, cellHeight, columns)
    columns = columns or 2
    local wrap = Instance.new("Frame")
    wrap.Size = UDim2.new(1, 0, 0, 10)
    wrap.AutomaticSize = Enum.AutomaticSize.Y
    wrap.BackgroundTransparency = 1
    wrap.BorderSizePixel = 0
    wrap.Parent = parent
    local grid = Instance.new("UIGridLayout")
    local gap = 5
    grid.CellPadding = UDim2.new(0, gap, 0, gap)
    grid.CellSize = UDim2.new(1 / columns, -math.ceil(gap * (columns - 1) / columns), 0, cellHeight or 44)
    grid.SortOrder = Enum.SortOrder.LayoutOrder
    grid.Parent = wrap
    return wrap
end

function UI.ListContainer(parent, gap)
    local wrap = Instance.new("Frame")
    wrap.Size = UDim2.new(1, 0, 0, 4)
    wrap.AutomaticSize = Enum.AutomaticSize.Y
    wrap.BackgroundTransparency = 1
    wrap.BorderSizePixel = 0
    wrap.Parent = parent
    local lay = Instance.new("UIListLayout")
    lay.Padding = UDim.new(0, gap or 4)
    lay.SortOrder = Enum.SortOrder.LayoutOrder
    lay.Parent = wrap
    return wrap
end

function UI.ItemTile(parent, imgId, titleText, subText, badgeText, badgeColor, bgColor, imgColor)
    local tile = Instance.new("Frame")
    tile.BackgroundColor3 = UI.THEME.Card
    tile.BorderSizePixel = 0
    tile.Parent = parent
    UI.Corner(tile, 6)
    UI.Stroke(tile, UI.THEME.Border, 1)

    local icon = UI.IconBox(tile, imgId, titleText, 30, bgColor or UI.THEME.Sidebar, imgColor)
    icon.Position = UDim2.new(0, 6, 0.5, -15)

    local rightReserve = (badgeText and badgeText ~= "") and 44 or 8
    local tLbl = Instance.new("TextLabel")
    tLbl.Size = UDim2.new(1, -(42 + rightReserve), 0, 15)
    tLbl.Position = UDim2.new(0, 42, 0, subText and subText ~= "" and 6 or 14)
    tLbl.BackgroundTransparency = 1
    tLbl.Font = Enum.Font.GothamBold
    tLbl.TextSize = 10
    tLbl.TextColor3 = UI.THEME.Text
    tLbl.TextXAlignment = Enum.TextXAlignment.Left
    tLbl.TextTruncate = Enum.TextTruncate.AtEnd
    tLbl.Text = titleText or "-"
    tLbl.Parent = tile

    if subText and subText ~= "" then
        local sLbl = Instance.new("TextLabel")
        sLbl.Size = UDim2.new(1, -(42 + rightReserve), 0, 14)
        sLbl.Position = UDim2.new(0, 42, 0, 22)
        sLbl.BackgroundTransparency = 1
        sLbl.Font = Enum.Font.Gotham
        sLbl.TextSize = 9
        sLbl.TextColor3 = UI.THEME.Muted
        sLbl.TextXAlignment = Enum.TextXAlignment.Left
        sLbl.TextTruncate = Enum.TextTruncate.AtEnd
        sLbl.Text = subText
        sLbl.Parent = tile
    end

    if badgeText and badgeText ~= "" then
        local bLbl = Instance.new("TextLabel")
        bLbl.Size = UDim2.new(0, 40, 0, 18)
        bLbl.Position = UDim2.new(1, -45, 0.5, -9)
        bLbl.BackgroundColor3 = badgeColor or UI.THEME.Header
        bLbl.BorderSizePixel = 0
        bLbl.Font = Enum.Font.GothamBold
        bLbl.TextSize = 9
        bLbl.TextColor3 = UI.THEME.Text
        bLbl.Text = badgeText
        bLbl.Parent = tile
        UI.Corner(bLbl, 4)
    end
    return tile
end

function UI.RowCard(parent, imgId, titleText, bodyText, tierText, tierColor, rightIconId, rightFallback)
    local row = Instance.new("Frame")
    row.Size = UDim2.new(1, 0, 0, 46)
    row.AutomaticSize = Enum.AutomaticSize.Y
    row.BackgroundColor3 = UI.THEME.Card
    row.BorderSizePixel = 0
    row.Parent = parent
    UI.Corner(row, 6)
    UI.Stroke(row, UI.THEME.Border, 1)
    local pad = Instance.new("UIPadding")
    pad.PaddingTop, pad.PaddingBottom, pad.PaddingLeft, pad.PaddingRight = UDim.new(0, 6), UDim.new(0, 6), UDim.new(0, 6), UDim.new(0, 8)
    pad.Parent = row

    local icon = UI.IconBox(row, imgId, titleText, 36, UI.THEME.Sidebar)
    icon.Position = UDim2.new(0, 0, 0, 0)

    local rightPad = (rightIconId and rightIconId ~= "") and 32 or 0
    local textCol = Instance.new("Frame")
    textCol.Size = UDim2.new(1, -(44 + rightPad), 0, 32)
    textCol.Position = UDim2.new(0, 44, 0, 0)
    textCol.AutomaticSize = Enum.AutomaticSize.Y
    textCol.BackgroundTransparency = 1
    textCol.Parent = row
    local lay = Instance.new("UIListLayout")
    lay.Padding = UDim.new(0, 2)
    lay.Parent = textCol

    local hdrLine = Instance.new("Frame")
    hdrLine.Size = UDim2.new(1, 0, 0, 16)
    hdrLine.BackgroundTransparency = 1
    hdrLine.Parent = textCol

    local tLbl = Instance.new("TextLabel")
    tLbl.Size = UDim2.new(1, (tierText and tierText ~= "") and -82 or 0, 1, 0)
    tLbl.BackgroundTransparency = 1
    tLbl.Font = Enum.Font.GothamBold
    tLbl.TextSize = 10
    tLbl.TextColor3 = UI.THEME.Text
    tLbl.TextXAlignment = Enum.TextXAlignment.Left
    tLbl.TextTruncate = Enum.TextTruncate.AtEnd
    tLbl.Text = titleText or "-"
    tLbl.Parent = hdrLine

    if tierText and tierText ~= "" then
        local pill = Instance.new("TextLabel")
        pill.Size = UDim2.new(0, 78, 0, 15)
        pill.Position = UDim2.new(1, -78, 0, 0)
        pill.BackgroundColor3 = tierColor or UI.THEME.Header
        pill.BorderSizePixel = 0
        pill.Font = Enum.Font.GothamBold
        pill.TextSize = 9
        pill.TextColor3 = UI.THEME.Text
        pill.TextTruncate = Enum.TextTruncate.AtEnd
        pill.Text = tierText
        pill.Parent = hdrLine
        UI.Corner(pill, 4)
    end

    if bodyText and bodyText ~= "" then
        local bLbl = Instance.new("TextLabel")
        bLbl.Size = UDim2.new(1, 0, 0, 12)
        bLbl.AutomaticSize = Enum.AutomaticSize.Y
        bLbl.BackgroundTransparency = 1
        bLbl.Font = Enum.Font.Gotham
        bLbl.TextSize = 9
        bLbl.TextColor3 = UI.THEME.Muted
        bLbl.TextXAlignment = Enum.TextXAlignment.Left
        bLbl.TextYAlignment = Enum.TextYAlignment.Top
        bLbl.TextWrapped = true
        bLbl.Text = bodyText
        bLbl.Parent = textCol
    end

    if rightIconId and rightIconId ~= "" then
        local rIcon = UI.IconBox(row, rightIconId, rightFallback or "", 26, UI.THEME.Sidebar)
        rIcon.Position = UDim2.new(1, -26, 0, 4)
    end
    return row
end

function UI.Button(parent, label, color, onClick)
    local b = Instance.new("TextButton")
    b.Size = UDim2.new(1, 0, 0, 30)
    b.BackgroundColor3 = color or UI.THEME.Header
    b.BorderSizePixel = 0
    b.Font = Enum.Font.GothamBold
    b.TextSize = 11
    b.TextColor3 = UI.THEME.Text
    b.Text = label
    b.Parent = parent
    UI.Corner(b, 6)
    UI.Stroke(b, UI.THEME.Border, 1)
    Core.AddConn(b.MouseButton1Click:Connect(onClick))
    return b
end

-- Atlas v1.0 style Accordion: clean dark header bar + right-aligned white ◂ / ▾ chevron
function UI.Accordion(parent, title, defaultOpen)
    local wrap = Instance.new("Frame")
    wrap.Size = UDim2.new(1, 0, 0, 32)
    wrap.AutomaticSize = Enum.AutomaticSize.Y
    wrap.BackgroundColor3 = UI.THEME.Card
    wrap.BorderSizePixel = 0
    wrap.Parent = parent
    UI.Corner(wrap, 6)
    UI.Stroke(wrap, UI.THEME.Border, 1)
    local wlay = Instance.new("UIListLayout")
    wlay.SortOrder = Enum.SortOrder.LayoutOrder
    wlay.Parent = wrap

    local hdr = Instance.new("TextButton")
    hdr.Size = UDim2.new(1, 0, 0, 32)
    hdr.BackgroundTransparency = 1
    hdr.Text = ""
    hdr.LayoutOrder = 1
    hdr.Parent = wrap

    local hTitle = Instance.new("TextLabel")
    hTitle.Size = UDim2.new(1, -36, 1, 0)
    hTitle.Position = UDim2.new(0, 10, 0, 0)
    hTitle.BackgroundTransparency = 1
    hTitle.Font = Enum.Font.GothamBold
    hTitle.TextSize = 11
    hTitle.TextColor3 = UI.THEME.Text
    hTitle.TextXAlignment = Enum.TextXAlignment.Left
    hTitle.Text = title
    hTitle.Parent = hdr

    local arrow = Instance.new("TextLabel")
    arrow.Size = UDim2.new(0, 24, 1, 0)
    arrow.Position = UDim2.new(1, -28, 0, 0)
    arrow.BackgroundTransparency = 1
    arrow.Font = Enum.Font.GothamBold
    arrow.TextSize = 13
    arrow.TextColor3 = UI.THEME.Text
    arrow.TextXAlignment = Enum.TextXAlignment.Center
    arrow.Parent = hdr

    local body = Instance.new("Frame")
    body.Size = UDim2.new(1, 0, 0, 0)
    body.AutomaticSize = Enum.AutomaticSize.Y
    body.BackgroundColor3 = UI.THEME.CardInner
    body.BorderSizePixel = 0
    body.LayoutOrder = 2
    body.Parent = wrap
    local blay = Instance.new("UIListLayout")
    blay.Padding = UDim.new(0, 5)
    blay.Parent = body
    local bpad = Instance.new("UIPadding")
    bpad.PaddingTop, bpad.PaddingLeft, bpad.PaddingRight, bpad.PaddingBottom = UDim.new(0, 6), UDim.new(0, 6), UDim.new(0, 6), UDim.new(0, 6)
    bpad.Parent = body

    local open = (defaultOpen ~= false)
    local function sync()
        arrow.Text = open and "▾" or "◂"
        body.Visible = open
    end
    sync()
    Core.AddConn(hdr.MouseButton1Click:Connect(function() open = not open sync() end))
    return body
end

function UI.RenderStats()
    local d = State.Data
    if not d or not State.Labels.StatsBody then return end
    local q = string.lower(Core.Trim(State.StatFilter ~= "" and State.StatFilter or State.GlobalFilter))
    local out, curGroup = {}, ""
    for _, it in ipairs(d.Stats.Items) do
        if q == "" or string.find(string.lower(it.Name .. " " .. it.Value .. " " .. it.Group), q, 1, true) then
            if it.Group ~= curGroup then
                curGroup = it.Group
                table.insert(out, "\n[" .. curGroup .. "]")
            end
            table.insert(out, string.format("• %s: %s", it.Name, it.Value))
        end
    end
    State.Labels.StatsBody.Text = (#out > 0) and Core.Trim(table.concat(out, "\n")) or "ไม่พบสเตตัสที่ตรงคำค้น"
end

function UI.RenderInventory()
    local d = State.Data
    local host = State.Containers.InvHost
    if not d or not host then return end
    UI.ClearContainer(host)
    local q = string.lower(Core.Trim(State.InvFilter ~= "" and State.InvFilter or State.GlobalFilter))
    if State.Labels.InvMeta then
        State.Labels.InvMeta.Text = string.format("พบ %d ชนิด [Source: %s] | ไอคอนที่แมปได้: %d รูป", d.Inventory.TotalKinds, d.Inventory.Source, State.IconCount)
    end
    local rendered = 0
    for _, grp in ipairs(d.Inventory.Groups) do
        local matched = {}
        for _, it in ipairs(grp.Items) do
            if q == "" or string.find(string.lower(it.Name .. " " .. grp.Title), q, 1, true) then
                table.insert(matched, it)
            end
        end
        if #matched > 0 then
            local gHdr = Instance.new("TextLabel")
            gHdr.Size = UDim2.new(1, 0, 0, 18)
            gHdr.BackgroundTransparency = 1
            gHdr.Font = Enum.Font.GothamBold
            gHdr.TextSize = 11
            gHdr.TextColor3 = UI.THEME.Cyan
            gHdr.TextXAlignment = Enum.TextXAlignment.Left
            gHdr.Text = grp.Title .. string.format(" (%d)", #matched)
            gHdr.Parent = host

            local grid = UI.GridContainer(host, 42, 2)
            for _, it in ipairs(matched) do
                if rendered >= 220 then break end
                rendered = rendered + 1
                UI.ItemTile(grid, Core.ResolveIcon(it.Name, "item"), it.Name, "", Core.FormatNum(it.Count), UI.THEME.Header)
            end
        end
        if rendered >= 220 then break end
    end
    if rendered == 0 then
        local empty = Instance.new("TextLabel")
        empty.Size = UDim2.new(1, 0, 0, 22)
        empty.BackgroundTransparency = 1
        empty.Font = Enum.Font.Gotham
        empty.TextSize = 10
        empty.TextColor3 = UI.THEME.Muted
        empty.TextXAlignment = Enum.TextXAlignment.Left
        empty.Text = "ไม่พบไอเทมที่ตรงคำค้น"
        empty.Parent = host
    end
end

function UI.RenderBeeGrid()
    local d = State.Data
    local host = State.Containers.BeeGrid
    if not d or not host then return end
    UI.ClearContainer(host)
    local q = string.lower(Core.Trim(State.GlobalFilter))
    local list = d.Hive.BeeStatsList or {}
    for _, bm in ipairs(list) do
        if q == "" or string.find(string.lower(bm.Name), q, 1, true) then
            local avgTxt = (bm.LvCnt > 0) and string.format("Lv %.1f", bm.LvSum / bm.LvCnt) or "Lv ?"
            if bm.Gifted > 0 then avgTxt = avgTxt .. " • G" .. tostring(bm.Gifted) end
            local col = Const.BEE_COLORS.Blue[bm.Name] and UI.THEME.Header
                or (Const.BEE_COLORS.Red[bm.Name] and UI.THEME.Red
                or (Const.BEE_COLORS.Event[bm.Name] and UI.THEME.Amber or UI.THEME.NeutralBtn))
            UI.ItemTile(host, Core.ResolveIcon(bm.Name, "bee"), bm.Name, avgTxt, "x" .. tostring(bm.Count), col)
        end
    end
end

function UI.BuffMonitorRow(parent, entry, totalTicks)
    local uptime, statusText, statusColor = Monitor.Classify(entry, totalTicks)
    local card = Instance.new("Frame")
    card.Size = UDim2.new(1, 0, 0, 56)
    card.BackgroundColor3 = UI.THEME.Card
    card.BorderSizePixel = 0
    card.Parent = parent
    UI.Corner(card, 6)
    UI.Stroke(card, UI.THEME.Border, 1)

    local icon = UI.IconBox(card, entry.Image, entry.Name, 34, entry.BgColor or UI.THEME.Sidebar, entry.ImgColor)
    icon.Position = UDim2.new(0, 7, 0.5, -17)

    local dot = Instance.new("Frame")
    dot.Size = UDim2.new(0, 9, 0, 9)
    dot.Position = UDim2.new(0, 34, 0.5, 9)
    dot.BackgroundColor3 = entry.IsActive and UI.THEME.Green or UI.THEME.Red
    dot.BorderSizePixel = 0
    dot.Parent = card
    UI.Corner(dot, 5)
    UI.Stroke(dot, UI.THEME.Card, 1.5)

    local nameLbl = Instance.new("TextLabel")
    nameLbl.Size = UDim2.new(1, -138, 0, 15)
    nameLbl.Position = UDim2.new(0, 48, 0, 6)
    nameLbl.BackgroundTransparency = 1
    nameLbl.Font = Enum.Font.GothamBold
    nameLbl.TextSize = 10
    nameLbl.TextColor3 = UI.THEME.Text
    nameLbl.TextXAlignment = Enum.TextXAlignment.Left
    nameLbl.TextTruncate = Enum.TextTruncate.AtEnd
    local curStk = entry.IsActive and (entry.CurrentStack ~= "" and ("  [" .. entry.CurrentStack .. "]") or "  [เปิดอยู่]") or "  [หลุดอยู่]"
    nameLbl.Text = entry.Name .. curStk
    nameLbl.Parent = card

    local pill = Instance.new("TextLabel")
    pill.Size = UDim2.new(0, 82, 0, 16)
    pill.Position = UDim2.new(1, -88, 0, 6)
    pill.BackgroundColor3 = statusColor
    pill.BorderSizePixel = 0
    pill.Font = Enum.Font.GothamBold
    pill.TextSize = 9
    pill.TextColor3 = UI.THEME.BG
    pill.Text = string.format("%.0f%% %s", uptime, statusText)
    pill.Parent = card
    UI.Corner(pill, 4)

    -- 4px Uptime Progress Bar
    local track = Instance.new("Frame")
    track.Size = UDim2.new(1, -56, 0, 4)
    track.Position = UDim2.new(0, 48, 0, 26)
    track.BackgroundColor3 = UI.THEME.BG
    track.BorderSizePixel = 0
    track.Parent = card
    UI.Corner(track, 2)

    local fill = Instance.new("Frame")
    fill.Size = UDim2.new(math.clamp(uptime / 100, 0, 1), 0, 1, 0)
    fill.BackgroundColor3 = statusColor
    fill.BorderSizePixel = 0
    fill.Parent = track
    UI.Corner(fill, 2)

    local avgStk = (entry.StackSamples > 0) and (entry.StackSum / entry.StackSamples) or 0
    local stkPart = ""
    if entry.StackSamples > 0 then
        local avgTxt = entry.HasDecimal and string.format("%.2f", avgStk) or string.format("%.1f", avgStk)
        local maxTxt = entry.HasDecimal and string.format("%.2f", entry.MaxStackNum) or string.format("%.0f", entry.MaxStackNum)
        stkPart = string.format(" • เฉลี่ย %s (สูงสุด %s)", avgTxt, maxTxt)
    end
    local det = Instance.new("TextLabel")
    det.Size = UDim2.new(1, -54, 0, 14)
    det.Position = UDim2.new(0, 48, 0, 35)
    det.BackgroundTransparency = 1
    det.Font = Enum.Font.Gotham
    det.TextSize = 9
    det.TextColor3 = UI.THEME.Muted
    det.TextXAlignment = Enum.TextXAlignment.Left
    det.TextTruncate = Enum.TextTruncate.AtEnd
    det.Text = string.format("หลุด: %d ครั้ง • ขาดนานสุด: %dวิ%s", entry.DropCount, entry.MaxGap, stkPart)
    det.Parent = card
    return card
end

function UI.RenderBuffMonitor()
    local bm = State.BuffMon
    if not bm then return end
    if State.Labels.BuffMonSummary then
        local hrRate = (bm.Ticks >= 10) and (bm.HoneyGained / bm.Ticks * 3600) or 0
        local avgBag = (bm.Ticks > 0) and (bm.BagSum / bm.Ticks) or 0
        local balPct = (bm.Ticks > 0) and (bm.HasBalloonTicks / bm.Ticks * 100) or 0
        local lastCrash = (#bm.CrashLog > 0) and bm.CrashLog[#bm.CrashLog] or "-"
        State.Labels.BuffMonSummary.Text = string.format(
            "สถานะ: %s | จับเวลาแล้ว: %s | บัพบนจอตอนนี้: %d บัพ\nHoney เพิ่ม: %s (~%s/ชม.) | กระเป๋า: %.1f%% (สูงสุด %.1f%%)\nมี Hive Balloon: %.0f%% | ตกฮวบ/ออกทุ่ง: %d ครั้ง (ล่าสุด: %s)",
            bm.Running and "● กำลังจับเวลาทุก 1 วิ" or "⏸ หยุดชั่วคราว",
            Monitor.FormatClock(bm.Ticks), bm.LastActiveCount,
            Core.FormatNum(bm.HoneyGained), Core.FormatNum(hrRate),
            avgBag, bm.BagMax, balPct, bm.CrashCount, lastCrash
        )
    end
    local host = State.Containers.BuffMonList
    if not host then return end
    UI.ClearContainer(host)
    local entries = Monitor.SortedEntries()
    if #entries == 0 then
        local empty = Instance.new("TextLabel")
        empty.Size = UDim2.new(1, 0, 0, 22)
        empty.BackgroundTransparency = 1
        empty.Font = Enum.Font.Gotham
        empty.TextSize = 10
        empty.TextColor3 = UI.THEME.Muted
        empty.TextXAlignment = Enum.TextXAlignment.Left
        empty.Text = "กำลังรอเก็บตัวอย่างบัพจากหน้าจอ (เปิดทิ้งไว้คู่ Atlas ได้เลย)..."
        empty.Parent = host
        return
    end
    for _, e in ipairs(entries) do
        UI.BuffMonitorRow(host, e, bm.Ticks)
    end
end

function UI.RenderAll(data)
    if not data then return end
    local acc, eq, amu, hive, ext, bn = data.Account, data.Equip, data.Amulets, data.Hive, data.Extras, data.BuffsNectars
    local lvTxt = (hive.AvgLevel > 0) and string.format("Lv.%d-%d (เฉลี่ย %.2f)", hive.MinLevel, hive.MaxLevel, hive.AvgLevel) or "อ่านเลเวลไม่ได้"

    State.Labels.Overview.Text = string.format(
        "ผู้เล่น: %s | Cache: %s | ไอคอนในเกมที่ดึงได้: %d รูป\nHoney: %s (รวม %s) | กระเป๋า: %.1f%%\nรัง #%s [%s]: %d/%d ตัว | %s | G:%d Mut:%d BQ:%d\nสร้อย: %d/7 | SSA: %s",
        acc.DisplayName, acc.CacheOK and "อ่านครบ" or "Fallback", State.IconCount,
        Core.FormatNum(acc.Honey), Core.FormatNum(acc.TotalHoney), acc.BagPct,
        hive.HiveSlot, hive.Source, hive.OccupiedBees, hive.TotalCells, lvTxt, hive.GiftedCount, hive.MutationCount, hive.BeequipWornCount,
        amu.FoundCount, amu.SSASummary
    )
    State.Labels.Diag.Text = table.concat(Audit.BuildDiagnosis(data), "\n")
    UI.RenderStats()

    -- Hive tab
    State.Labels.HiveSummary.Text = string.format(
        "เจ้าของ: %s | ช่องรัง #%s [%s]\nผึ้ง: %d/%d (ว่าง %d) | Gifted: %d | Mut: %d | ใส่ Beequip: %d\nสี: ฟ้า=%d แดง=%d ขาว=%d | Mythic=%d Event=%d\n%s",
        hive.Owner, hive.HiveSlot, hive.Source, hive.OccupiedBees, hive.TotalCells, hive.EmptyCells,
        hive.GiftedCount, hive.MutationCount, hive.BeequipWornCount,
        hive.ColorCounts.Blue, hive.ColorCounts.Red, hive.ColorCounts.White, hive.ColorCounts.Mythic, hive.ColorCounts.Event, lvTxt
    )
    State.Labels.HiveHist.Text = (#hive.LevelHistLines > 0) and table.concat(hive.LevelHistLines, " | ") or "-"
    UI.RenderBeeGrid()
    State.Labels.HiveMissing.Text = string.format("สายฟ้าขาด Gifted: %s\nสายแดงขาด Gifted: %s\nMutation: %s",
        #hive.MissingBlueGifted > 0 and table.concat(hive.MissingBlueGifted, ", ") or "ครบ!",
        #hive.MissingRedGifted > 0 and table.concat(hive.MissingRedGifted, ", ") or "ครบ!",
        #hive.MutationSummary > 0 and table.concat(hive.MutationSummary, ", ") or "-"
    )

    local slotList = State.Containers.HiveSlotsList
    UI.ClearContainer(slotList)
    for _, s in ipairs(hive.Slots) do
        local subParts = { s.Level > 0 and ("Lv." .. tostring(s.Level)) or "Lv.?" }
        if s.Gifted then table.insert(subParts, "⭐ Gifted") end
        if s.Mutation ~= "" then table.insert(subParts, "Mut: " .. s.Mutation) end
        if s.Beequip ~= "" then table.insert(subParts, "ใส่: " .. s.Beequip) end
        local bqIcon = (s.Beequip ~= "") and Core.ResolveIcon(s.Beequip, "beequip") or ""
        UI.RowCard(slotList, Core.ResolveIcon(s.Bee, "bee"), "#" .. s.Slot .. "  " .. s.Bee, table.concat(subParts, " • "), s.Gifted and "GIFTED" or "", UI.THEME.Amber, bqIcon, s.Beequip)
    end

    -- Gear tab (visual 2-column grid + visual Beequips + visual Craft targets)
    local gearGrid = State.Containers.GearGrid
    UI.ClearContainer(gearGrid)
    local gearItems = {
        { "ไม้เก็บ", eq.Collector }, { "หน้ากาก", eq.Hat },
        { "กระเป๋า", eq.Container }, { "รองเท้า", eq.Boots },
        { "เข็มขัด", eq.Belt }, { "การ์ดซ้าย", eq.LeftGuard },
        { "การ์ดขวา", eq.RightGuard }, { "เครื่องร่อน", eq.Parachute },
        { "สปริงเกอร์", eq.Sprinkler },
    }
    for _, gi in ipairs(gearItems) do
        UI.ItemTile(gearGrid, Core.ResolveIcon(gi[2], "gear"), gi[2], gi[1], "", UI.THEME.NeutralBtn)
    end

    local eqBqList = State.Containers.EquippedBqList
    UI.ClearContainer(eqBqList)
    if #eq.EquippedBeequips > 0 then
        for _, bq in ipairs(eq.EquippedBeequips) do
            local nm = (bq.Name and bq.Name ~= "") and bq.Name or bq.Desc
            local tag = (bq.Slot and bq.Slot ~= "") and ("ช่อง " .. bq.Slot) or "สวมใส่"
            UI.RowCard(eqBqList, Core.ResolveIcon(nm, "beequip"), nm, bq.Desc, tag, UI.THEME.Green)
        end
    else
        local empty = Instance.new("TextLabel")
        empty.Size = UDim2.new(1, 0, 0, 20)
        empty.BackgroundTransparency = 1
        empty.Font = Enum.Font.Gotham
        empty.TextSize = 10
        empty.TextColor3 = UI.THEME.Muted
        empty.TextXAlignment = Enum.TextXAlignment.Left
        empty.Text = "ยังไม่พบ Beequip ผูกบนตัวผึ้ง (กด 'คัดลอก Debug Keys' ส่งมาแมปคีย์ได้)"
        empty.Parent = eqBqList
    end

    local stBqGrid = State.Containers.StoredBqGrid
    UI.ClearContainer(stBqGrid)
    local stCount = math.min(36, #eq.StoredBeequips)
    for i = 1, stCount do
        local bq = eq.StoredBeequips[i]
        local nm = (bq.Name and bq.Name ~= "") and bq.Name or bq.Desc
        UI.ItemTile(stBqGrid, Core.ResolveIcon(nm, "beequip"), nm, "ในกล่อง", "", UI.THEME.NeutralBtn)
    end

    local craftList = State.Containers.CraftList
    UI.ClearContainer(craftList)
    for _, cr in ipairs(Audit.CheckCraftReadiness(eq, data.Inventory)) do
        local badgeTxt = cr.Owned and "มีแล้ว" or (string.find(cr.Text, "พร้อมคราฟต์", 1, true) and "พร้อม!" or "ยังไม่ครบ")
        local badgeCol = cr.Owned and UI.THEME.Green or (badgeTxt == "พร้อม!" and UI.THEME.Cyan or UI.THEME.Amber)
        UI.RowCard(craftList, Core.ResolveIcon(cr.Name, "gear"), cr.Name, cr.Text, badgeTxt, badgeCol)
    end

    -- Amulets tab (7 visual cards)
    State.Labels.AmuletsMeta.Text = string.format("พบ %d/7 ชนิด [%s] | คะแนน SSA: %s", amu.FoundCount, amu.Source, amu.SSASummary)
    local amuList = State.Containers.AmuletList
    UI.ClearContainer(amuList)
    for _, key in ipairs(Const.AMULET_ORDER) do
        local e = amu.ByType[key]
        local title = Const.AMULET_TITLES[key]
        if e then
            local iconKey = (e.Tier ~= "" and e.Tier) or key
            local imgId = Core.ResolveIcon(iconKey, "amulet")
            if imgId == "" then imgId = Core.ResolveIcon(key, "amulet") end
            local bodyParts = {}
            if #e.Passives > 0 then table.insert(bodyParts, "★ Passive: " .. table.concat(e.Passives, ", ")) end
            if #e.Stats > 0 then table.insert(bodyParts, table.concat(e.Stats, " • ")) else table.insert(bodyParts, "-") end
            local tCol = UI.THEME.Header
            if string.find(string.lower(e.Tier), "supreme", 1, true) then tCol = UI.THEME.Cyan
            elseif string.find(string.lower(e.Tier), "diamond", 1, true) then tCol = UI.THEME.HeaderBtn
            elseif string.find(string.lower(e.Tier), "gold", 1, true) then tCol = UI.THEME.Amber
            elseif string.find(string.lower(e.Tier), "bronze", 1, true) then tCol = UI.THEME.NeutralBtn end
            UI.RowCard(amuList, imgId, title, table.concat(bodyParts, "\n"), e.Tier ~= "" and e.Tier or "พบแล้ว", tCol)
        else
            UI.RowCard(amuList, Core.ResolveIcon(key, "amulet"), title, "ไม่พบข้อมูลสร้อยชนิดนี้", "ไม่มี", UI.THEME.NeutralBtn)
        end
    end

    UI.RenderInventory()

    -- Quests & Badges tab
    State.Labels.Drives.Text = string.format("Red: %d | Blue: %d | White: %d | Glitched: %d", ext.Drives.Red, ext.Drives.Blue, ext.Drives.White, ext.Drives.Glitched)
    State.Labels.Quests.Text = string.format("Polar: x%d | Science: %d | Bucko: %d | Riley: %d | Spirit: %d | Dapper: %d", ext.PolarPower, ext.ScienceEnhancement, ext.BuckoQuests, ext.RileyQuests, ext.SpiritQuests, ext.DapperQuests)
    State.Labels.Badges.Text = string.format("Grandmaster: %d | Master: %d | Ace: %d\nอื่นๆ: %s", ext.Badges.Grandmaster, ext.Badges.Master, ext.Badges.Ace, #ext.Badges.Other > 0 and table.concat(ext.Badges.Other, ", ") or "-")

    -- Buffs & System tab (real TileGrid icons!)
    local necLines = {}
    for _, nk in ipairs(Const.NECTAR_NAMES) do table.insert(necLines, string.format("• %s: %s", nk, bn.Nectars[nk] or "-")) end
    State.Labels.Nectars.Text = table.concat(necLines, "\n")
    State.Labels.Planters.Text = (#bn.Planters > 0) and table.concat(bn.Planters, "\n") or "-"
    local buffGrid = State.Containers.BuffGrid
    UI.ClearContainer(buffGrid)
    if bn.BuffItems and #bn.BuffItems > 0 then
        for _, bi in ipairs(bn.BuffItems) do
            UI.ItemTile(buffGrid, bi.Image, bi.Name, "", bi.Stack ~= "" and bi.Stack or "", UI.THEME.Header, bi.BgColor, bi.ImgColor)
        end
    else
        local none = Instance.new("TextLabel")
        none.Size = UDim2.new(1, 0, 0, 20)
        none.BackgroundTransparency = 1
        none.Font = Enum.Font.Gotham
        none.TextSize = 10
        none.TextColor3 = UI.THEME.Muted
        none.TextXAlignment = Enum.TextXAlignment.Left
        none.Text = "ไม่พบบัพสดใน TileGrid"
        none.Parent = buffGrid
    end

    if UI.FooterStatus then UI.FooterStatus.Text = State.LastLog end
end

function UI.Build()
    local uiParent = PlayerGui
    pcall(function()
        if type(gethui) == "function" then uiParent = gethui()
        elseif CoreGui then uiParent = CoreGui end
    end)

    local sg = Instance.new("ScreenGui")
    sg.Name = "BSS_ThaiInspector_UI"
    sg.ResetOnSpawn = false
    sg.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    local okParent = pcall(function() sg.Parent = uiParent end)
    if not okParent or not sg.Parent then sg.Parent = PlayerGui end
    State.Gui = sg

    -- Compact Atlas-styled floating bar when minimized
    local pill = Instance.new("TextButton")
    pill.Size = UDim2.new(0, 148, 0, 30)
    pill.Position = UDim2.new(0.72, 0, 0.88, 0)
    pill.BackgroundColor3 = UI.THEME.Header
    pill.BorderSizePixel = 0
    pill.Font = Enum.Font.GothamBold
    pill.TextSize = 11
    pill.TextColor3 = UI.THEME.Text
    pill.Text = "ผึ้งไทย Inspector v" .. Const.VERSION .. "  ▲"
    pill.Visible = false
    pill.Parent = sg
    UI.Corner(pill, 6)
    UI.Stroke(pill, UI.THEME.Border, 1)
    UI.MakeDraggable(pill, pill)
    State.MiniPill = pill
    local ps = Instance.new("UIScale")
    ps.Scale = State.UIScale
    ps.Parent = pill
    State.PillScale = ps

    -- Main Atlas v1.0 matte charcoal window
    local mf = Instance.new("Frame")
    mf.Name = "InspectorWindow"
    mf.Size = UDim2.new(0, 548, 0, 352)
    mf.Position = UDim2.new(0.5, -274, 0.5, -176)
    mf.BackgroundColor3 = UI.THEME.BG
    mf.BorderSizePixel = 0
    mf.ClipsDescendants = true
    mf.Parent = sg
    UI.Corner(mf, 6)
    UI.Stroke(mf, UI.THEME.Border, 1)
    State.MainFrame = mf
    local ms = Instance.new("UIScale")
    ms.Scale = State.UIScale
    ms.Parent = mf
    State.MainScale = ms

    -- Signature Atlas Navy-Blue Header (#25467A)
    local hdr = Instance.new("Frame")
    hdr.Size = UDim2.new(1, 0, 0, 34)
    hdr.BackgroundColor3 = UI.THEME.Header
    hdr.BorderSizePixel = 0
    hdr.Parent = mf
    UI.MakeDraggable(mf, hdr)

    local hdrLine = Instance.new("Frame")
    hdrLine.Size = UDim2.new(1, 0, 0, 1)
    hdrLine.Position = UDim2.new(0, 0, 1, -1)
    hdrLine.BackgroundColor3 = UI.THEME.Divider
    hdrLine.BorderSizePixel = 0
    hdrLine.Parent = hdr

    local title = Instance.new("TextLabel")
    title.Size = UDim2.new(1, -170, 1, 0)
    title.Position = UDim2.new(0, 12, 0, 0)
    title.BackgroundTransparency = 1
    title.Font = Enum.Font.GothamBold
    title.TextSize = 13
    title.TextColor3 = UI.THEME.Text
    title.TextXAlignment = Enum.TextXAlignment.Left
    title.Text = "ผึ้งไทย Inspector v" .. Const.VERSION
    title.Parent = hdr

    local badge = Instance.new("TextLabel")
    badge.Size = UDim2.new(0, 82, 0, 18)
    badge.Position = UDim2.new(1, -124, 0.5, -9)
    badge.BackgroundColor3 = UI.THEME.BG
    badge.BackgroundTransparency = 0.45
    badge.BorderSizePixel = 0
    badge.Font = Enum.Font.GothamBold
    badge.TextSize = 9
    badge.TextColor3 = UI.THEME.Text
    badge.Text = "ออฟไลน์ 100%"
    badge.Parent = hdr
    UI.Corner(badge, 4)

    -- Right-aligned white ▼ collapse button (Atlas v1.0 style)
    local minBtn = Instance.new("TextButton")
    minBtn.Size = UDim2.new(0, 34, 0, 34)
    minBtn.Position = UDim2.new(1, -36, 0, 0)
    minBtn.BackgroundTransparency = 1
    minBtn.Font = Enum.Font.GothamBold
    minBtn.TextSize = 14
    minBtn.TextColor3 = UI.THEME.Text
    minBtn.Text = "▼"
    minBtn.Parent = hdr
    Core.AddConn(minBtn.MouseButton1Click:Connect(function() mf.Visible = false pill.Visible = true end))
    Core.AddConn(pill.MouseButton1Click:Connect(function() mf.Visible = true pill.Visible = false end))

    -- Left Sidebar (#181A1D) + Top Search box + 1px divider
    local sideWrap = Instance.new("Frame")
    sideWrap.Size = UDim2.new(0, 136, 1, -56)
    sideWrap.Position = UDim2.new(0, 0, 0, 34)
    sideWrap.BackgroundColor3 = UI.THEME.Sidebar
    sideWrap.BorderSizePixel = 0
    sideWrap.Parent = mf

    local sideDivider = Instance.new("Frame")
    sideDivider.Size = UDim2.new(0, 1, 1, -56)
    sideDivider.Position = UDim2.new(0, 136, 0, 34)
    sideDivider.BackgroundColor3 = UI.THEME.Divider
    sideDivider.BorderSizePixel = 0
    sideDivider.Parent = mf

    local gSearch = Instance.new("TextBox")
    gSearch.Size = UDim2.new(1, -12, 0, 26)
    gSearch.Position = UDim2.new(0, 6, 0, 7)
    gSearch.BackgroundColor3 = UI.THEME.BG
    gSearch.BorderSizePixel = 0
    gSearch.Font = Enum.Font.Gotham
    gSearch.TextSize = 10
    gSearch.TextColor3 = UI.THEME.Text
    gSearch.PlaceholderText = "🔍 ค้นหา..."
    gSearch.PlaceholderColor3 = UI.THEME.Muted
    gSearch.Text = ""
    gSearch.ClearTextOnFocus = false
    gSearch.Parent = sideWrap
    UI.Corner(gSearch, 5)
    UI.Stroke(gSearch, UI.THEME.Divider, 1)
    Core.AddConn(gSearch:GetPropertyChangedSignal("Text"):Connect(function()
        State.GlobalFilter = gSearch.Text
        UI.RenderStats()
        UI.RenderInventory()
        UI.RenderBeeGrid()
    end))

    local sRule = Instance.new("Frame")
    sRule.Size = UDim2.new(1, -14, 0, 1)
    sRule.Position = UDim2.new(0, 7, 0, 39)
    sRule.BackgroundColor3 = UI.THEME.Divider
    sRule.BorderSizePixel = 0
    sRule.Parent = sideWrap

    local side = Instance.new("ScrollingFrame")
    side.Size = UDim2.new(1, 0, 1, -44)
    side.Position = UDim2.new(0, 0, 0, 44)
    side.BackgroundTransparency = 1
    side.BorderSizePixel = 0
    side.ScrollBarThickness = 2
    side.AutomaticCanvasSize = Enum.AutomaticSize.Y
    side.CanvasSize = UDim2.new(0, 0, 0, 0)
    side.Parent = sideWrap
    UI.Sidebar = side
    local slay = Instance.new("UIListLayout")
    slay.Padding = UDim.new(0, 3)
    slay.Parent = side
    local spad = Instance.new("UIPadding")
    spad.PaddingTop, spad.PaddingBottom, spad.PaddingLeft, spad.PaddingRight = UDim.new(0, 2), UDim.new(0, 6), UDim.new(0, 6), UDim.new(0, 6)
    spad.Parent = side

    -- Content Pane (#141517)
    local content = Instance.new("Frame")
    content.Size = UDim2.new(1, -137, 1, -56)
    content.Position = UDim2.new(0, 137, 0, 34)
    content.BackgroundColor3 = UI.THEME.BG
    content.BorderSizePixel = 0
    content.Parent = mf
    UI.Content = content

    -- Footer Status Bar
    local footBar = Instance.new("Frame")
    footBar.Size = UDim2.new(1, 0, 0, 22)
    footBar.Position = UDim2.new(0, 0, 1, -22)
    footBar.BackgroundColor3 = UI.THEME.Sidebar
    footBar.BorderSizePixel = 0
    footBar.Parent = mf
    local fRule = Instance.new("Frame")
    fRule.Size = UDim2.new(1, 0, 0, 1)
    fRule.BackgroundColor3 = UI.THEME.Divider
    fRule.BorderSizePixel = 0
    fRule.Parent = footBar
    local foot = Instance.new("TextLabel")
    foot.Size = UDim2.new(1, -16, 1, 0)
    foot.Position = UDim2.new(0, 10, 0, 0)
    foot.BackgroundTransparency = 1
    foot.Font = Enum.Font.Gotham
    foot.TextSize = 10
    foot.TextColor3 = UI.THEME.Muted
    foot.TextXAlignment = Enum.TextXAlignment.Left
    foot.Text = State.LastLog
    foot.Parent = footBar
    UI.FooterStatus = foot

    -- 8 Pages
    local pSummary = UI.CreatePage("สรุปรวม", "📋 สรุปรวม")
    local pStats = UI.CreatePage("ค่าสเตตัส", "📈 ค่าสเตตัส")
    local pHive = UI.CreatePage("รัง & ผึ้ง", "🐝 รัง & ผึ้ง")
    local pGear = UI.CreatePage("ของใส่ & BQ", "🎒 ของใส่")
    local pAmu = UI.CreatePage("สร้อยคอ", "🔮 สร้อยคอ")
    local pInv = UI.CreatePage("คลังของ", "📦 คลังของ")
    local pQuest = UI.CreatePage("เควส & ตรา", "🏆 เควส & ตรา")
    local pSys = UI.CreatePage("บัพสด", "⏱ จับเวลาวนบัพ")

    -- Page: สรุปรวม
    UI.Button(pSummary, "🔄 สแกนใหม่ทั้งหมด", UI.THEME.HeaderBtn, function()
        UI.RenderAll(Scan.RunAll(Core.FindPlayerByName(State.SelectedHiveOwner)))
    end)
    UI.Button(pSummary, "📂 สแกนลึก (เปิดอ่านเมนู + ดึงรูปในเกมครบ)", UI.THEME.NeutralBtn, function()
        task.spawn(function()
            if UI.FooterStatus then UI.FooterStatus.Text = "กำลังเปิดอ่านเมนูในเกมจริง & ดึงไอคอน rbxassetid://..." end
            UI.RenderAll(Scan.ReadInGameMenus())
        end)
    end)
    local copyRow = Instance.new("Frame")
    copyRow.Size = UDim2.new(1, 0, 0, 30)
    copyRow.BackgroundTransparency = 1
    copyRow.Parent = pSummary
    local cb1 = UI.Button(copyRow, "📋 คัดลอกสรุปสั้น", UI.THEME.Card, function()
        local d = State.Data or Scan.RunAll(Core.FindPlayerByName(State.SelectedHiveOwner))
        UI.RenderAll(d)
        Report.CopyToClipboard(Report.BuildShort(d))
    end)
    cb1.Size = UDim2.new(0.49, 0, 1, 0)
    local cb2 = UI.Button(copyRow, "📄 คัดลอกทั้งหมด (ส่ง AI)", UI.THEME.Green, function()
        local d = State.Data or Scan.RunAll(Core.FindPlayerByName(State.SelectedHiveOwner))
        UI.RenderAll(d)
        Report.CopyToClipboard(Report.BuildFull(d))
    end)
    cb2.Size = UDim2.new(0.49, 0, 1, 0)
    cb2.Position = UDim2.new(0.51, 0, 0, 0)

    UI.Button(pSummary, "🔎 คัดลอก Debug Keys (ส่องโครงสร้าง Cell & Toy)", UI.THEME.Card, function()
        Report.CopyToClipboard(Report.BuildDebugKeyDump())
    end)
    State.Labels.Overview = UI.Card(pSummary, "📌 ภาพรวมบัญชี")
    State.Labels.Diag = UI.Card(pSummary, "💡 วิเคราะห์ & ข้อแนะนำอัตโนมัติ")

    local repFrame = Instance.new("Frame")
    repFrame.Size = UDim2.new(1, 0, 0, 118)
    repFrame.BackgroundColor3 = UI.THEME.Sidebar
    repFrame.BorderSizePixel = 0
    repFrame.Parent = pSummary
    UI.Corner(repFrame, 6)
    UI.Stroke(repFrame, UI.THEME.Border, 1)
    local repBox = Instance.new("TextBox")
    repBox.Size = UDim2.new(1, -12, 1, -10)
    repBox.Position = UDim2.new(0, 6, 0, 5)
    repBox.BackgroundTransparency = 1
    repBox.Font = Enum.Font.Code
    repBox.TextSize = 10
    repBox.TextColor3 = UI.THEME.Text
    repBox.TextXAlignment = Enum.TextXAlignment.Left
    repBox.TextYAlignment = Enum.TextYAlignment.Top
    repBox.TextWrapped = true
    repBox.MultiLine = true
    repBox.ClearTextOnFocus = false
    repBox.Text = "กดปุ่มคัดลอกด้านบน — ข้อความจะแสดงที่นี่ด้วยเผื่อเลือกก๊อปเองบนมือถือ"
    repBox.Parent = repFrame
    State.ReportBox = repBox

    -- Page: ค่าสเตตัส
    local sSearch = Instance.new("TextBox")
    sSearch.Size = UDim2.new(1, 0, 0, 28)
    sSearch.BackgroundColor3 = UI.THEME.Sidebar
    sSearch.BorderSizePixel = 0
    sSearch.Font = Enum.Font.Gotham
    sSearch.TextSize = 10
    sSearch.TextColor3 = UI.THEME.Text
    sSearch.PlaceholderText = "🔍 ค้นหาสเตตัส (เช่น blue, convert, crit)..."
    sSearch.PlaceholderColor3 = UI.THEME.Muted
    sSearch.Text = ""
    sSearch.ClearTextOnFocus = false
    sSearch.Parent = pStats
    UI.Corner(sSearch, 6)
    UI.Stroke(sSearch, UI.THEME.Border, 1)
    Core.AddConn(sSearch:GetPropertyChangedSignal("Text"):Connect(function() State.StatFilter = sSearch.Text UI.RenderStats() end))
    State.Labels.StatsBody = UI.Card(pStats, "📈 ค่าสเตตัสทั้งหมด")

    -- Page: รัง & ผึ้ง (Visual Bee Species Grid + Visual Per-Slot List)
    local peekWrap = UI.Accordion(pHive, "ส่องรังผู้เล่นอื่นในเซิร์ฟเวอร์", false)
    local peekBtn = UI.Button(peekWrap, "เป้าหมาย: " .. State.SelectedHiveOwner .. " (แตะสลับ)", UI.THEME.NeutralBtn, function() end)
    Core.AddConn(peekBtn.MouseButton1Click:Connect(function()
        local list = { "ฉันเอง (LocalPlayer)" }
        for _, p in ipairs(Players:GetPlayers()) do if p ~= LocalPlayer then table.insert(list, p.Name) end end
        local idx = 1
        for i, nm in ipairs(list) do if nm == State.SelectedHiveOwner then idx = i break end end
        State.SelectedHiveOwner = list[(idx % #list) + 1]
        peekBtn.Text = "เป้าหมาย: " .. State.SelectedHiveOwner .. " (แตะสลับ)"
        UI.RenderAll(Scan.RunAll(Core.FindPlayerByName(State.SelectedHiveOwner)))
    end))
    State.Labels.HiveSummary = UI.Card(pHive, "🐝 สรุปรัง & สี/ระดับ")
    State.Labels.HiveHist = UI.Card(pHive, "📊 กระจายเลเวลผึ้ง (Level Histogram)")
    local beeAcc = UI.Accordion(pHive, "รูปชนิดผึ้งทั้งหมดในรัง (Visual Grid)", true)
    State.Containers.BeeGrid = UI.GridContainer(beeAcc, 44, 2)
    State.Labels.HiveMissing = UI.Card(pHive, "⭐ Gifted ที่ยังขาด & Mutation")
    local slotAcc = UI.Accordion(pHive, "รายละเอียดรายช่อง #C1,1..#C5,10 (+ รูปผึ้ง & Beequip)", false)
    State.Containers.HiveSlotsList = UI.ListContainer(slotAcc, 4)

    -- Page: ของใส่ & Beequip (Visual Gear Grid + Visual Beequips + Visual Craft)
    local gearAcc = UI.Accordion(pGear, "ของสวมใส่ทั้ง 9 ช่อง (รูปจริงในเกม)", true)
    State.Containers.GearGrid = UI.GridContainer(gearAcc, 44, 2)
    local eqBqAcc = UI.Accordion(pGear, "Beequip ที่ใส่อยู่บนผึ้ง", true)
    State.Containers.EquippedBqList = UI.ListContainer(eqBqAcc, 4)
    local stBqAcc = UI.Accordion(pGear, "Beequip ในกล่องเก็บ (Case/Storage)", false)
    State.Containers.StoredBqGrid = UI.GridContainer(stBqAcc, 44, 2)
    local craftAcc = UI.Accordion(pGear, "เช็กความพร้อมคราฟต์ของ Endgame", true)
    State.Containers.CraftList = UI.ListContainer(craftAcc, 4)

    -- Page: สร้อยคอ (7 Visual Amulet Cards)
    State.Labels.AmuletsMeta = UI.Card(pAmu, "🔮 สรุปสร้อยคอ & SSA")
    State.Containers.AmuletList = UI.ListContainer(pAmu, 5)

    -- Page: คลังของ (Searchable 2-column Visual Item Grid)
    local iSearch = Instance.new("TextBox")
    iSearch.Size = UDim2.new(1, 0, 0, 28)
    iSearch.BackgroundColor3 = UI.THEME.Sidebar
    iSearch.BorderSizePixel = 0
    iSearch.Font = Enum.Font.Gotham
    iSearch.TextSize = 10
    iSearch.TextColor3 = UI.THEME.Text
    iSearch.PlaceholderText = "🔍 ค้นหาไอเทม (เช่น wax, extract, glue)..."
    iSearch.PlaceholderColor3 = UI.THEME.Muted
    iSearch.Text = ""
    iSearch.ClearTextOnFocus = false
    iSearch.Parent = pInv
    UI.Corner(iSearch, 6)
    UI.Stroke(iSearch, UI.THEME.Border, 1)
    Core.AddConn(iSearch:GetPropertyChangedSignal("Text"):Connect(function() State.InvFilter = iSearch.Text UI.RenderInventory() end))
    State.Labels.InvMeta = UI.Card(pInv, "📦 ภาพรวมคลังของ")
    State.Containers.InvHost = UI.ListContainer(pInv, 5)

    -- Page: เควส & ตรา
    State.Labels.Drives = UI.Card(pQuest, "💾 Digital Bee / Robo Drives")
    State.Labels.Quests = UI.Card(pQuest, "📜 เควสสำคัญ")
    State.Labels.Badges = UI.Card(pQuest, "🏆 ตรา (Badges)")

    -- Page: ⏱ จับเวลาวนบัพ (Real-Time Buff Continuity Monitor + Real TileGrid Icons!)
    local monCtrl = Instance.new("Frame")
    monCtrl.Size = UDim2.new(1, 0, 0, 30)
    monCtrl.BackgroundTransparency = 1
    monCtrl.Parent = pSys
    local pauseBtn
    pauseBtn = UI.Button(monCtrl, "⏸ หยุดจับ", UI.THEME.HeaderBtn, function()
        State.BuffMon.Running = not State.BuffMon.Running
        pauseBtn.Text = State.BuffMon.Running and "⏸ หยุดจับ" or "▶ จับต่อ"
        pauseBtn.BackgroundColor3 = State.BuffMon.Running and UI.THEME.HeaderBtn or UI.THEME.Amber
        UI.RenderBuffMonitor()
    end)
    pauseBtn.Size = UDim2.new(0.49, 0, 1, 0)
    local resetBtn = UI.Button(monCtrl, "🔄 รีเซ็ตสถิติ", UI.THEME.NeutralBtn, function()
        Monitor.Reset()
    end)
    resetBtn.Size = UDim2.new(0.49, 0, 1, 0)
    resetBtn.Position = UDim2.new(0.51, 0, 0, 0)

    UI.Button(pSys, "📋 คัดลอกผลวนบัพ (ส่ง AI)", UI.THEME.Green, function()
        local txt = Report.BuildBuffContinuity()
        Report.CopyToClipboard(txt)
        UI.SwitchTab("สรุปรวม")
    end)

    State.Labels.BuffMonSummary = UI.Card(pSys, "⏱ สรุปความต่อเนื่องบัพสด (ทุก 1 วิ)")
    local monAcc = UI.Accordion(pSys, "วิเคราะห์ความต่อเนื่องรายบัพ (เรียงจากหลุดบ่อยก่อน)", true)
    State.Containers.BuffMonList = UI.ListContainer(monAcc, 4)

    local buffAcc = UI.Accordion(pSys, "ภาพรวมบัพสดบนจอตอนนี้ (TileGrid)", false)
    State.Containers.BuffGrid = UI.GridContainer(buffAcc, 42, 2)
    State.Labels.Nectars = UI.Card(pSys, "🍯 Nectar ทั้ง 5 ชนิด")
    State.Labels.Planters = UI.Card(pSys, "🪴 กระถางที่วางอยู่")
    local scaleBtn
    scaleBtn = UI.Button(pSys, "📐 ขนาด UI มือถือ: 1.00x (แตะสลับ)", UI.THEME.NeutralBtn, function()
        local opts = { 0.85, 1.0, 1.15 }
        local idx = 2
        for i, v in ipairs(opts) do if math.abs(State.UIScale - v) < 0.01 then idx = i break end end
        State.UIScale = opts[(idx % #opts) + 1]
        if State.MainScale then State.MainScale.Scale = State.UIScale end
        if State.PillScale then State.PillScale.Scale = State.UIScale end
        scaleBtn.Text = string.format("📐 ขนาด UI มือถือ: %.2fx (แตะสลับ)", State.UIScale)
    end)
    UI.Button(pSys, "🗑 ปิดสคริปต์ (Cleanup)", UI.THEME.Red, function()
        if type(env.BSS_ThaiHub_Cleanup) == "function" then env.BSS_ThaiHub_Cleanup() end
    end)
    UI.SwitchTab("สรุปรวม")
end

-- ===== Clean Shutdown =====
env.BSS_ThaiHub_Cleanup = function()
    State.Alive = false
    for _, c in ipairs(State.Connections) do pcall(function() c:Disconnect() end) end
    State.Connections = {}
    if State.Gui then pcall(function() State.Gui:Destroy() end) State.Gui = nil end
end

-- ===== Start =====
local okStart, errStart = pcall(function()
    UI.Build()
    UI.RenderAll(Scan.RunAll(LocalPlayer))
    Monitor.StartLoop()
end)
if not okStart then
    warn("[BSS_Inspector v" .. Const.VERSION .. "] Start error: " .. tostring(errStart))
end
