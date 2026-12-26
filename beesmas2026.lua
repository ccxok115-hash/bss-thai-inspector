--[[
    ผึ้งไทย Beesmas 2026 Pack v2.2
    อัปเกรดครบทุกฟีเจอร์อัปเดต 2026-12-25:
      • Anomalies 3 แบบ: 🌻 Sunflower Beams / 🎋 Bamboo Shoots / 🌹 Rosebuds (Brambles)
      • ของติดกำแพงใหม่: 🧱 Wall Runes (กดเปิด/เปลี่ยนรูปรูน) + 🖼️ Hidden Wall Stickers
      • 🌸 Blooms & Petals + 🐜 Escaped Ants (Neonberry)
      • 🎁 Beesmas 2026: 17 NPC Quests + 13 Toys + 13 Gift Boxes + Snowflakes + 6 Dispensers
      • โหมดวิ่งคู่ Atlas v1.3.0 (Dual Mode) + ระบบเดิน 3 โหมด: Safe / WalkSpeed / Tween
]]

-- Cleanup previous instance cleanly
local genv = (getgenv and getgenv()) or _G
if type(genv.__BSS_BEESMAS2026_CLEANUP) == "function" then
    pcall(genv.__BSS_BEESMAS2026_CLEANUP)
end

-- Core services
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local PathfindingService = game:GetService("PathfindingService")
local TweenService = game:GetService("TweenService")
local HttpService = game:GetService("HttpService")
local UserInputService = game:GetService("UserInputService")
local CoreGui = game:GetService("CoreGui")

local LocalPlayer = Players.LocalPlayer

-- Module tables
local App = {
    Version = "2.2",
    Running = true,
    PausedByUser = false,
    Status = "พร้อมทำงาน",
    ActiveTween = nil,
    OrigWalkSpeed = nil,
    Connections = {},
    Stats = {
        QuestsClaimed = 0,
        QuestsAccepted = 0,
        ToysCollected = 0,
        GiftsOpened = 0,
        Snowflakes = 0,
        Dispensers = 0,
        TreatsFed = 0,
        Anomalies = 0,
        WallRunes = 0,
        WallStickers = 0,
        Blooms = 0,
        EscapedAnts = 0,
        StartTime = os.clock(),
    },
    LastSprinklerField = nil,
    ActiveQuestText = "กำลังรอสแกนเควส...",
    QuestEntries = {},
    ManualEntries = {},
    ConfigFile = "BSS_Beesmas2026_Pack_Config.json",
    Gui = nil,
    UI = {},
}

local BEESMAS_TOYS = {
    { Name = "Stockings", Label = "ถุงเท้า (Stockings)", Default = true, LootSec = 5 },
    { Name = "Beesmas Feast", Label = "โต๊ะอาหาร (Beesmas Feast)", Default = true, LootSec = 6 },
    { Name = "Honeyday Candles", Label = "เทียน (Honeyday Candles)", Default = true, LootSec = 5 },
    { Name = "Gingerbread House", Label = "บ้านขนมปังขิง (Gingerbread)", Default = true, LootSec = 5 },
    { Name = "Samovar", Label = "กาต้มน้ำ (Samovar)", Default = true, LootSec = 6 },
    { Name = "Snow Machine", Label = "เครื่องทำหิมะ (Snow Machine)", Default = true, LootSec = 12, Snow = true },
    { Name = "Onett's Lid Art", Label = "ศิลปะบนฝา (Onett's Lid Art)", Default = true, LootSec = 6 },
    { Name = "Honey Wreath", Label = "พวงมาลัยน้ำผึ้ง (Honey Wreath)", Default = true, LootSec = 5 },
    { Name = "Honey Bee Wreath", Label = "พวงมาลัย Honey Bee", Default = true, LootSec = 5 },
    { Name = "Winter Memory Match", Label = "จับคู่ฤดูหนาว (Winter MM)", Default = true, LootSec = 3 },
    { Name = "Galentines Shrine", Label = "ศาลวาเลนไทน์ (Galentines)", Default = true, LootSec = 4 },
    { Name = "Gummy Beacon", Label = "ประภาคารกัมมี่ (Gummy Beacon)", Default = false, LootSec = 4 },
    { Name = "Robo Party Cake", Label = "เค้กปาร์ตี้โรโบ (Robo Cake)", Default = false, LootSec = 4 },
}

local GIFT_BOXES = {
    "Corrugated Gift Box",
    "Azure Gift Box",
    "Festive6 Gift Box",
    "Flamingo Gift Box",
    "Forest Gift Box",
    "Lilac Gift Box",
    "Mondo8 Gift Box",
    "Mythic6 Gift Box",
    "Pectin Gift Box",
    "Pistachio Gift Box",
    "Puffy Gift Box",
    "Rainbow Gift Box",
    "Saffron Gift Box",
}

local DISPENSERS = {
    { Name = "Wealth Clock", Label = "Wealth Clock (นาฬิกา)", Default = true },
    { Name = "Glue Dispenser", Label = "Glue Dispenser (กาว)", Default = true },
    { Name = "Blueberry Dispenser", Label = "Blueberry Dispenser", Default = true },
    { Name = "Coconut Dispenser", Label = "Coconut Dispenser", Default = true },
    { Name = "Free Robo Pass Dispenser", Label = "Free Robo Pass", Default = true },
    { Name = "Free Ant Pass Dispenser", Label = "Free Ant Pass", Default = true },
}

local BEESMAS_NPCS = {
    { Key = "Bee Bear", Label = "Bee Bear", Prefix = "BeeBear26_", Model = "Bee Bear 2026", Default = true },
    { Key = "Mother Bear", Label = "Mother Bear", Quest = "MotherBearXmas26", Model = "Mother Bear", Default = true },
    { Key = "Black Bear", Label = "Black Bear", Quest = "BlackBearXmas26", Model = "Black Bear", Default = true },
    { Key = "Brown Bear", Label = "Brown Bear", Quest = "BrownBearXmas26", Model = "Brown Bear", Default = true },
    { Key = "Panda Bear", Label = "Panda Bear", Quest = "PandaBearXmas26", Model = "Panda Bear", Default = true },
    { Key = "Science Bear", Label = "Science Bear", Quest = "ScienceBearXmas26", Model = "Science Bear", Default = true },
    { Key = "Polar Bear", Label = "Polar Bear", Quest = "PolarBearXmas26", Model = "Polar Bear", Default = true },
    { Key = "Bucko Bee", Label = "Bucko Bee", Quest = "BuckoXmas26", Model = "Bucko Bee", Default = true },
    { Key = "Onett", Label = "Onett", Quest = "OnettXmas26", Model = "Onett", Default = true },
    { Key = "Riley Bee", Label = "Riley Bee", Quest = "RileyXmas26", Model = "Riley Bee", Default = true },
    { Key = "Dapper Bear", Label = "Dapper Bear", Quest = "DapperBearXmas26", Model = "Dapper Bear", Default = true },
    { Key = "Stick Bug", Label = "Stick Bug", Quest = "StickBugXmas26", Model = "Stick Bug", Default = true },
    { Key = "Robo Bear", Label = "Robo Bear", Quest = "RoboBearXmas26", Model = "Robo Bear", Default = false },
    { Key = "Spirit Bear", Label = "Spirit Bear", Quest = "SpiritBearXmas26", Model = "Spirit Bear", Default = true },
    { Key = "Gummy Bear", Label = "Gummy Bear", Quest = "GummyBearXmas26", Model = "Gummy Bear", Default = true },
    { Key = "Honey Bee", Label = "Honey Bee", Quest = "HoneyBeeXmas26", Model = "Honey Bee", Default = true },
    { Key = "B.B.M", Label = "B.B.M (Naughty List)", Quest = "B.B.M's Naughty List", Model = "B.B.M", Default = false },
}

local Cfg = {
    enabled = true,
    dualWithAtlas = true,
    autoQuests = true,
    autoClaimAccept = true,
    autoFarmTasks = true,
    autoToys = true,
    autoGifts = true,
    autoSnowflakes = true,
    autoDispensers = true,
    autoSprinkler = true,
    autoConvert = true,
    convertAt = 95,
    pauseWhenConverting = true,
    useGumdrops = true,
    autoFeedTreats = true,
    maxTreatsPerQuest = 250,
    -- New 2026-12-25 Update Systems
    autoSunflower = true,
    autoBamboo = true,
    autoRosebud = true,
    autoWallRunes = true,
    autoChangeRuneShape = true,
    autoWallStickers = true,
    autoBlooms = true,
    autoBloomsGlobal = false,
    autoEscapedAnts = true,
    autoUseRuneShards = false,
    -- Fields
    bestBlueField = "Pine Tree Forest",
    bestRedField = "Pepper Patch",
    bestWhiteField = "Coconut Field",
    -- Movement
    moveMode = "Safe", -- "Safe" | "WalkSpeed" | "Tween"
    useCannon = true,
    walkSpeed = 56,
    tweenSpeed = 75,
    -- Timing & Ranges
    loopDelay = 1.5,
    toyScanInterval = 25,
    wallScanInterval = 20,
    questScanInterval = 10,
    snowScanRange = 180,
    toys = {},
    dispensers = {},
    npcs = {},
}

for _, t in ipairs(BEESMAS_TOYS) do Cfg.toys[t.Name] = t.Default end
for _, d in ipairs(DISPENSERS) do Cfg.dispensers[d.Name] = d.Default end
for _, n in ipairs(BEESMAS_NPCS) do Cfg.npcs[n.Key] = n.Default end

local function loadConfig()
    if not (isfile and readfile) then return end
    local ok, raw = pcall(function()
        if isfile(App.ConfigFile) then
            return readfile(App.ConfigFile)
        end
        return nil
    end)
    if ok and type(raw) == "string" and #raw > 2 then
        local ok2, decoded = pcall(function() return HttpService:JSONDecode(raw) end)
        if ok2 and type(decoded) == "table" then
            for k, v in pairs(decoded) do
                if type(v) == "table" and type(Cfg[k]) == "table" then
                    for k2, v2 in pairs(v) do
                        Cfg[k][k2] = v2
                    end
                elseif Cfg[k] ~= nil then
                    Cfg[k] = v
                end
            end
        end
    end
    -- If launched from Dual_Atlas_Beesmas2026 launcher, keep Atlas coordination ON
    if genv.__BSS_DUAL_MODE == true then
        Cfg.dualWithAtlas = true
    end
end

local function saveConfig()
    if not writefile then return end
    pcall(function()
        writefile(App.ConfigFile, HttpService:JSONEncode(Cfg))
    end)
end

loadConfig()

-- Utility helpers
local function getChar()
    local char = LocalPlayer.Character
    if not char then return nil, nil, nil end
    local hum = char:FindFirstChildOfClass("Humanoid")
    local root = char:FindFirstChild("HumanoidRootPart")
    if not hum or not root or hum.Health <= 0 then return nil, nil, nil end
    return char, hum, root
end

local function getBagPct()
    local core = LocalPlayer:FindFirstChild("CoreStats")
    if not core then return 0 end
    local pollen = core:FindFirstChild("Pollen")
    local cap = core:FindFirstChild("Capacity")
    if not pollen or not cap or cap.Value <= 0 then return 0 end
    return (pollen.Value / cap.Value) * 100
end

local function setStatus(msg)
    App.Status = tostring(msg or "")
    if App.UI.StatusLabel then
        pcall(function()
            App.UI.StatusLabel.Text = "สถานะ: " .. App.Status
        end)
    end
end

local function dist3(a, b)
    return (a - b).Magnitude
end

local function hDist(a, b)
    local dx = a.X - b.X
    local dz = a.Z - b.Z
    return math.sqrt(dx * dx + dz * dz)
end

local function getObjPos(obj)
    if not obj then return nil end
    if obj:IsA("BasePart") then return obj.Position end
    if obj:IsA("Model") then
        local p = obj.PrimaryPart or obj:FindFirstChild("Platform") or obj:FindFirstChild("CorePart") or obj:FindFirstChild("Centre") or obj:FindFirstChildWhichIsA("BasePart")
        if p then return p.Position end
    end
    local p2 = obj:FindFirstChildWhichIsA("BasePart", true)
    if p2 then return p2.Position end
    return nil
end

local function copyToClipboard(text)
    if setclipboard then
        return pcall(setclipboard, text)
    elseif toclipboard then
        return pcall(toclipboard, text)
    end
    return false
end

local function getSafeGuiParent()
    if gethui then
        local ok, res = pcall(gethui)
        if ok and res then return res end
    end
    local okCore, resCore = pcall(function() return CoreGui end)
    if okCore and resCore then
        local probeOk = pcall(function()
            local f = Instance.new("Folder")
            f.Parent = resCore
            f:Destroy()
        end)
        if probeOk then return resCore end
    end
    return LocalPlayer:WaitForChild("PlayerGui")
end

-- ============================================================
-- Remotes Module (Verified BSS 2026 Events & Activatables)
-- ============================================================
local Remotes = {}

function Remotes.getCache()
    local ok, mod = pcall(function()
        return require(ReplicatedStorage:WaitForChild("ClientStatCache", 5))
    end)
    if ok and mod then
        if debug and debug.getupvalue and type(mod.Get) == "function" then
            local okU, up = pcall(debug.getupvalue, mod.Get, 1)
            if okU and type(up) == "table" and up.Eggs then
                return up
            end
        end
        local okG, got = pcall(function() return mod:Get() end)
        if okG and type(got) == "table" then
            return got
        end
    end
    return nil
end

function Remotes.fire(name, ...)
    local args = { ... }
    local evFolder = ReplicatedStorage:FindFirstChild("Events")
    if evFolder then
        local remote = evFolder:FindFirstChild(name)
        if remote then
            if remote:IsA("RemoteEvent") then
                return pcall(function()
                    remote:FireServer(table.unpack(args))
                end)
            elseif remote:IsA("RemoteFunction") then
                return pcall(function()
                    return remote:InvokeServer(table.unpack(args))
                end)
            end
        end
    end
    local okM, evMod = pcall(function()
        return require(ReplicatedStorage.Events)
    end)
    if okM and evMod and type(evMod.ClientCall) == "function" then
        return pcall(function()
            return evMod.ClientCall(name, table.unpack(args))
        end)
    end
    return false
end

function Remotes.buttonText(kind, obj)
    local ok, text, color = pcall(function()
        local act = ReplicatedStorage.Activatables:FindFirstChild(kind)
        if not act then return nil, nil end
        local mod = require(act)
        if type(mod.ButtonText) == "function" then
            return mod.ButtonText(LocalPlayer, obj)
        end
        return nil, nil
    end)
    if ok then return text, color end
    return nil, nil
end

function Remotes.buttonEffect(kind, obj)
    return pcall(function()
        local act = ReplicatedStorage.Activatables:FindFirstChild(kind)
        if not act then return end
        local mod = require(act)
        if type(mod.ButtonEffect) == "function" then
            mod.ButtonEffect(LocalPlayer, obj)
        end
    end)
end

function Remotes.getQuestsModule()
    local ok, mod = pcall(function()
        return require(ReplicatedStorage:FindFirstChild("Quests"))
    end)
    if ok and mod then return mod end
    return nil
end

function Remotes.getOsTime()
    local ok, val = pcall(function()
        local m = ReplicatedStorage:FindFirstChild("OsTime")
        if m then return require(m)() end
        return math.floor(workspace:GetServerTimeNow())
    end)
    if ok and type(val) == "number" then return math.floor(val) end
    return math.floor(os.time())
end

function Remotes.getTotalPlaytime(data)
    local ok, val = pcall(function()
        local st = ReplicatedStorage:FindFirstChild("StatTools")
        if st then
            return require(st).GetTotalPlaytime(data, true)
        end
        return nil
    end)
    if ok and type(val) == "number" then return val end
    return nil
end

function Remotes.getHiveSpawnPos()
    local sp = LocalPlayer:FindFirstChild("SpawnPos")
    if sp and sp.Value then
        return sp.Value.Position
    end
    local hives = workspace:FindFirstChild("Honeycombs")
    if hives then
        for _, h in ipairs(hives:GetChildren()) do
            local owner = h:FindFirstChild("Owner")
            if owner and owner.Value == LocalPlayer and h:FindFirstChild("SpawnPos") then
                return h.SpawnPos.Value.Position
            end
        end
    end
    return nil
end

-- ============================================================
-- Move Module (Safe Pathfinding + Cannon | WalkSpeed | Tween)
-- ============================================================
local Move = {}

function Move.cancelActive()
    if App.ActiveTween then
        pcall(function() App.ActiveTween:Cancel() end)
        App.ActiveTween = nil
    end
end

function Move.restoreWalkSpeed()
    local _, hum = getChar()
    if hum and App.OrigWalkSpeed and App.OrigWalkSpeed > 0 then
        if Cfg.moveMode ~= "WalkSpeed" or not App.Running or not Cfg.enabled then
            pcall(function() hum.WalkSpeed = App.OrigWalkSpeed end)
        end
    end
end

function Move.applyWalkSpeedIfOptIn()
    local _, hum = getChar()
    if not hum then return end
    if App.OrigWalkSpeed == nil then
        App.OrigWalkSpeed = hum.WalkSpeed
    end
    if Cfg.moveMode == "WalkSpeed" and Cfg.enabled and App.Running then
        pcall(function()
            hum.WalkSpeed = math.clamp(tonumber(Cfg.walkSpeed) or 56, 20, 90)
        end)
    elseif App.OrigWalkSpeed and hum.WalkSpeed ~= App.OrigWalkSpeed and Cfg.moveMode ~= "WalkSpeed" then
        pcall(function() hum.WalkSpeed = App.OrigWalkSpeed end)
    end
end

function Move.tryCannon(targetPos)
    if not Cfg.useCannon or Cfg.moveMode == "Tween" then return false end
    local _, hum, root = getChar()
    if not hum or not root then return false end
    if hDist(root.Position, targetPos) < 110 then return false end

    local toys = workspace:FindFirstChild("Toys")
    if not toys then return false end
    local cannonNames = { "Red Cannon", "Blue Cannon", "Yellow Cannon" }
    local bestCannon, bestDist = nil, 99999
    for _, cn in ipairs(cannonNames) do
        local c = toys:FindFirstChild(cn)
        local plat = c and c:FindFirstChild("Platform")
        if plat and plat:IsA("BasePart") then
            local d = dist3(root.Position, plat.Position)
            if d < bestDist then
                bestDist = d
                bestCannon = { Name = cn, Obj = c, Pos = plat.Position }
            end
        end
    end
    if not bestCannon or bestDist > 120 then return false end
    if hDist(bestCannon.Pos, targetPos) > hDist(root.Position, targetPos) - 35 then
        return false
    end

    Move.pathWalk(bestCannon.Pos, 9, 10)
    local _, h2, r2 = getChar()
    if not h2 or not r2 then return false end
    if hDist(r2.Position, bestCannon.Pos) > 15 then return false end

    local _, color = Remotes.buttonText("Toys", bestCannon.Obj)
    if color == "Red" then return false end
    Remotes.fire("ToyEvent", bestCannon.Name)
    task.wait(0.25)
    local tEnd = os.clock() + 1.1
    while os.clock() < tEnd and App.Running and Cfg.enabled do
        local _, h3, r3 = getChar()
        if not h3 or not r3 then break end
        h3:MoveTo(targetPos)
        task.wait(0.15)
    end
    return true
end

function Move.pathWalk(targetPos, stopDist, maxTime)
    stopDist = stopDist or 7
    maxTime = maxTime or 25
    local _, hum, root = getChar()
    if not hum or not root then return false end
    if dist3(root.Position, targetPos) <= stopDist then return true end

    Move.applyWalkSpeedIfOptIn()

    local path = PathfindingService:CreatePath({
        AgentRadius = 2.5,
        AgentHeight = 5,
        AgentCanJump = true,
        AgentCanClimb = true,
        WaypointSpacing = 6,
    })

    local okP = pcall(function()
        path:ComputeAsync(root.Position, targetPos)
    end)

    local deadline = os.clock() + maxTime
    if okP and path.Status == Enum.PathStatus.Success then
        local wps = path:GetWaypoints()
        for idx = 2, #wps do
            if not App.Running or not Cfg.enabled or App.PausedByUser then return false end
            if os.clock() > deadline then return false end
            local _, h, r = getChar()
            if not h or not r then return false end
            if dist3(r.Position, targetPos) <= stopDist then return true end

            Move.applyWalkSpeedIfOptIn()
            local wp = wps[idx]
            if wp.Action == Enum.PathWaypointAction.Jump then
                h.Jump = true
            end
            h:MoveTo(wp.Position)

            local lastPos = r.Position
            local stuckT = os.clock()
            local wpEnd = math.min(deadline, os.clock() + 2.6)
            while os.clock() < wpEnd do
                if not App.Running or not Cfg.enabled or App.PausedByUser then return false end
                local _, h2, r2 = getChar()
                if not h2 or not r2 then return false end
                if dist3(r2.Position, targetPos) <= stopDist then return true end
                if dist3(r2.Position, wp.Position) <= 5.5 then break end
                if os.clock() - stuckT > 0.7 then
                    if dist3(r2.Position, lastPos) < 1.5 then
                        h2.Jump = true
                    end
                    lastPos = r2.Position
                    stuckT = os.clock()
                end
                task.wait(0.08)
            end
        end
    end

    local _, hf, rf = getChar()
    if hf and rf and dist3(rf.Position, targetPos) <= stopDist + 28 then
        Move.applyWalkSpeedIfOptIn()
        hf:MoveTo(targetPos)
        local tEnd = math.min(deadline, os.clock() + 3.5)
        while os.clock() < tEnd and App.Running and Cfg.enabled and not App.PausedByUser do
            local _, h2, r2 = getChar()
            if not h2 or not r2 then return false end
            if dist3(r2.Position, targetPos) <= stopDist then return true end
            task.wait(0.1)
        end
    end

    local _, he, re = getChar()
    if he and re then
        return dist3(re.Position, targetPos) <= (stopDist + 6)
    end
    return false
end

function Move.tweenTo(targetPos, stopDist)
    stopDist = stopDist or 6
    local _, hum, root = getChar()
    if not hum or not root then return false end
    local goal = targetPos + Vector3.new(0, 3, 0)
    local d = dist3(root.Position, goal)
    if d <= stopDist then return true end

    Move.cancelActive()
    local spd = math.clamp(tonumber(Cfg.tweenSpeed) or 75, 25, 120)
    local dur = math.max(0.12, d / spd)
    local tween = TweenService:Create(
        root,
        TweenInfo.new(dur, Enum.EasingStyle.Linear),
        { CFrame = CFrame.new(goal) }
    )
    App.ActiveTween = tween
    tween:Play()

    local done = false
    local conn = tween.Completed:Connect(function()
        done = true
    end)

    local tEnd = os.clock() + dur + 1.0
    while not done and os.clock() < tEnd do
        if not App.Running or not Cfg.enabled or App.PausedByUser or Cfg.moveMode ~= "Tween" then
            Move.cancelActive()
            if conn then conn:Disconnect() end
            return false
        end
        pcall(function()
            local _, _, r2 = getChar()
            if r2 then r2.AssemblyLinearVelocity = Vector3.new(0, 0, 0) end
        end)
        task.wait(0.05)
    end
    if conn then conn:Disconnect() end
    App.ActiveTween = nil
    pcall(function()
        local _, _, r3 = getChar()
        if r3 then r3.AssemblyLinearVelocity = Vector3.new(0, 0, 0) end
    end)
    local _, _, re = getChar()
    if re then
        return dist3(re.Position, targetPos) <= (stopDist + 8)
    end
    return false
end

function Move.GoTo(targetPos, stopDist, skipCannon)
    if not App.Running or not Cfg.enabled or App.PausedByUser then return false end
    stopDist = stopDist or 7
    local _, hum, root = getChar()
    if not hum or not root then return false end
    if dist3(root.Position, targetPos) <= stopDist then return true end

    if Cfg.moveMode == "Tween" then
        return Move.tweenTo(targetPos, stopDist)
    end
    if not skipCannon and Cfg.useCannon then
        pcall(Move.tryCannon, targetPos)
    end
    return Move.pathWalk(targetPos, stopDist, 28)
end

-- ============================================================
-- Token Sweep & Farm Helper
-- ============================================================
local Farm = {}

function Farm.sweepTokens(origin, radius, duration)
    radius = radius or 28
    duration = duration or 4
    local endT = os.clock() + duration
    local colFolder = workspace:FindFirstChild("Collectibles")
    while os.clock() < endT and App.Running and Cfg.enabled and not App.PausedByUser do
        Remotes.fire("ToolCollect")
        local _, _, root = getChar()
        if not root or not colFolder then break end
        local bestPart, bestDist = nil, radius
        for _, obj in ipairs(colFolder:GetChildren()) do
            if obj:IsA("BasePart") and obj.Transparency < 0.9 then
                local dO = hDist(obj.Position, origin)
                if dO <= radius then
                    local dR = hDist(obj.Position, root.Position)
                    if dR < bestDist then
                        bestDist = dR
                        bestPart = obj
                    end
                end
            end
        end
        if bestPart then
            Move.GoTo(bestPart.Position, 4, true)
        else
            task.wait(0.25)
        end
    end
end

function Farm.convertIfFull()
    if not Cfg.autoConvert then return false end
    if getBagPct() < (tonumber(Cfg.convertAt) or 95) then return false end
    local hivePos = Remotes.getHiveSpawnPos()
    if not hivePos then return false end
    setStatus("กระเป๋าเต็ม กำลังกลับรังแปลงน้ำผึ้ง...")
    Move.GoTo(hivePos, 7, false)
    Remotes.fire("PlayerHiveCommand", "ToggleHoneyMaking")
    local endT = os.clock() + 35
    while os.clock() < endT and App.Running and Cfg.enabled and not App.PausedByUser do
        if getBagPct() <= 3 then break end
        task.wait(0.5)
    end
    return true
end

function Farm.farmInField(fieldName, seconds, useGoo)
    local fz = workspace:FindFirstChild("FlowerZones")
    local field = fz and fz:FindFirstChild(fieldName)
    if not field or not field:IsA("BasePart") then return false end
    seconds = seconds or 12
    setStatus("ฟาร์มที่ " .. fieldName)
    if not Move.GoTo(field.Position, 16, false) then return false end

    if Cfg.autoSprinkler and App.LastSprinklerField ~= fieldName then
        Remotes.fire("PlayerActivesCommand", { Name = "Sprinkler Builder" })
        App.LastSprinklerField = fieldName
        task.wait(0.3)
    end

    local endT = os.clock() + seconds
    local lastGoo = 0
    while os.clock() < endT and App.Running and Cfg.enabled and not App.PausedByUser do
        if getBagPct() >= (tonumber(Cfg.convertAt) or 95) then
            if Cfg.autoConvert then
                Farm.convertIfFull()
                Move.GoTo(field.Position, 16, false)
            else
                break
            end
        end
        if useGoo and Cfg.useGumdrops and (os.clock() - lastGoo > 3.5) then
            Remotes.fire("PlayerActivesCommand", { Name = "Gumdrops" })
            lastGoo = os.clock()
        end
        Remotes.fire("ToolCollect")
        Farm.sweepTokens(field.Position, math.min(34, math.max(20, field.Size.X * 0.42)), 2.5)
    end
    return true
end

-- ============================================================
-- Anomalies Module (2026-12-25: Sunflower / Bamboo / Rosebuds)
-- Verified from workspace.Happenings & decompiled Listeners
-- ============================================================
local Anomalies = {
    LastShardTime = 0,
    LastSeenFolder = nil,
}

function Anomalies.stepSunflower(folder)
    local goodIdx = tonumber(folder:GetAttribute("Good")) or 1
    local goodBeam = folder:FindFirstChild("Beam" .. tostring(goodIdx))
    if not goodBeam then return false end

    local goodPos = goodBeam:GetAttribute("Pos")
    if typeof(goodPos) ~= "Vector3" then
        goodPos = getObjPos(goodBeam)
    end
    if not goodPos then return false end
    local goodRad = tonumber(goodBeam:GetAttribute("Radius")) or 13.5

    -- Check nearby red beams to dodge
    local dodgeX, dodgeZ = 0, 0
    local redCount = 0
    for j = 1, 8 do
        if j ~= goodIdx then
            local rb = folder:FindFirstChild("Beam" .. tostring(j))
            if rb and rb:GetAttribute("On") ~= false then
                local rPos = rb:GetAttribute("Pos")
                if typeof(rPos) ~= "Vector3" then
                    rPos = getObjPos(rb)
                end
                if rPos then
                    local rRad = tonumber(rb:GetAttribute("Radius")) or 13.5
                    local d = hDist(goodPos, rPos)
                    if d < (rRad + 6) and d > 0.1 then
                        local vx = (goodPos.X - rPos.X) / d
                        local vz = (goodPos.Z - rPos.Z) / d
                        dodgeX = dodgeX + vx
                        dodgeZ = dodgeZ + vz
                        redCount = redCount + 1
                    end
                end
            end
        end
    end

    local targetPos = goodPos
    if redCount > 0 then
        local mag = math.sqrt(dodgeX * dodgeX + dodgeZ * dodgeZ)
        if mag > 0.05 then
            local shift = math.max(2, goodRad - 3.0)
            targetPos = Vector3.new(
                goodPos.X + (dodgeX / mag) * shift,
                goodPos.Y,
                goodPos.Z + (dodgeZ / mag) * shift
            )
        end
    end

    setStatus("🌻 Sunflower Beams: ยืนลำแสงขาว (หลบแดง)")
    Move.GoTo(targetPos, 4, true)
    Remotes.fire("ToolCollect")
    -- Sweep tokens only strictly inside safe good spotlight
    local colFolder = workspace:FindFirstChild("Collectibles")
    if colFolder then
        for _, obj in ipairs(colFolder:GetChildren()) do
            if obj:IsA("BasePart") and obj.Transparency < 0.9 then
                if hDist(obj.Position, goodPos) <= math.max(5, goodRad - 3.0) then
                    local tooClose = false
                    for j = 1, 8 do
                        if j ~= goodIdx then
                            local rb = folder:FindFirstChild("Beam" .. tostring(j))
                            if rb and rb:GetAttribute("On") ~= false then
                                local rPos = rb:GetAttribute("Pos")
                                if typeof(rPos) ~= "Vector3" then rPos = getObjPos(rb) end
                                if rPos and hDist(obj.Position, rPos) < ((tonumber(rb:GetAttribute("Radius")) or 12) + 2) then
                                    tooClose = true
                                    break
                                end
                            end
                        end
                    end
                    if not tooClose then
                        Move.GoTo(obj.Position, 3, true)
                        break
                    end
                end
            end
        end
    end
    task.wait(0.25)
    return true
end

function Anomalies.stepBamboo(folder)
    local _, hum, root = getChar()
    if not hum or not root then return false end

    local translucent = {}
    local solid = {}
    local prizeObj = nil

    for _, child in ipairs(folder:GetChildren()) do
        if child.Name == "BambooMinigameTimer" then
            prizeObj = child
        elseif child:GetAttribute("ShootID") ~= nil then
            local pos = getObjPos(child)
            if pos then
                local meter = tonumber(child:GetAttribute("Meter")) or 0
                local need = tonumber(child:GetAttribute("Need")) or 1
                local isSolid = child:GetAttribute("Solid") == true
                local szY = 4
                if child:IsA("BasePart") then szY = child.Size.Y end
                local entry = {
                    Obj = child,
                    ID = child:GetAttribute("ShootID"),
                    Pos = pos,
                    TopPos = Vector3.new(pos.X, pos.Y + (szY * 0.5) + 2.5, pos.Z),
                    Meter = meter,
                    Need = need,
                    Solid = isSolid,
                    Dist = hDist(root.Position, pos),
                }
                if not isSolid and meter < need then
                    table.insert(translucent, entry)
                elseif isSolid then
                    table.insert(solid, entry)
                end
            end
        end
    end

    if #translucent > 0 then
        table.sort(translucent, function(a, b) return a.Dist < b.Dist end)
        local pick = translucent[1]
        setStatus("🎋 Bamboo Shoots: ปลูกไผ่ (" .. tostring(math.floor(pick.Meter)) .. "/" .. tostring(math.floor(pick.Need)) .. ")")
        Move.GoTo(pick.Pos, 8, false)
        Remotes.fire("ToolCollect")
        task.wait(0.35)
        return true
    end

    if #solid > 0 then
        -- Sort ascending by height to climb parkour stalks cleanly
        table.sort(solid, function(a, b) return a.TopPos.Y < b.TopPos.Y end)
        setStatus("🎋 Bamboo Shoots: ปีนปล้องไผ่เก็บของรางวัล")
        for _, st in ipairs(solid) do
            if not App.Running or not Cfg.enabled or App.PausedByUser then break end
            if not folder.Parent then break end
            Move.GoTo(st.TopPos, 5, true)
            local _, hNow = getChar()
            if hNow then hNow.Jump = true end
            Remotes.fire("BambooMinigameEvent", "Land", st.ID)
            task.wait(0.25)
        end
        if prizeObj then
            local pPos = getObjPos(prizeObj)
            if pPos then
                Move.GoTo(pPos, 5, true)
            end
        end
        local highest = solid[#solid]
        Farm.sweepTokens(highest.TopPos, 20, 2.5)
        return true
    end

    return false
end

function Anomalies.stepRosebud(folder)
    local _, _, root = getChar()
    if not root then return false end
    local roseObj = folder:FindFirstChild("Rose")
    local rosePos = getObjPos(roseObj)

    local targets = {}
    for _, child in ipairs(folder:GetChildren()) do
        if child:GetAttribute("BrambleID") ~= nil then
            local meter = tonumber(child:GetAttribute("Meter")) or 0
            local need = tonumber(child:GetAttribute("Need")) or 1
            if meter < need then
                local pos = getObjPos(child)
                if pos then
                    local tenacious = child:GetAttribute("Tenacious") == true
                    local dRose = rosePos and hDist(pos, rosePos) or 999
                    table.insert(targets, {
                        Obj = child,
                        Pos = pos,
                        Tenacious = tenacious,
                        DistRose = dRose,
                        DistPlayer = hDist(root.Position, pos),
                    })
                end
            end
        end
    end

    if #targets == 0 then
        if rosePos then
            setStatus("🌹 Rosebud: กวาดรางวัลกลางดอกกุหลาบ")
            Move.GoTo(rosePos, 8, false)
            Farm.sweepTokens(rosePos, 24, 3)
            return true
        end
        return false
    end

    table.sort(targets, function(a, b)
        if a.Tenacious ~= b.Tenacious then
            return a.Tenacious
        end
        return a.DistRose < b.DistRose
    end)

    local pick = targets[1]
    -- Stand ~7.5 studs away so Bramble contact doesn't damage player
    local dx = root.Position.X - pick.Pos.X
    local dz = root.Position.Z - pick.Pos.Z
    local d = math.sqrt(dx * dx + dz * dz)
    if d < 0.2 then dx = 1; dz = 0; d = 1 end
    local safeRing = Vector3.new(pick.Pos.X + (dx / d) * 7.5, pick.Pos.Y, pick.Pos.Z + (dz / d) * 7.5)

    setStatus(pick.Tenacious and "🌹 Rosebud: เคลียร์ Tenacious Bramble!" or "🌹 Rosebud: เคลียร์ Bramble ใกล้ดอกกุหลาบ")
    Move.GoTo(safeRing, 4, true)
    Remotes.fire("ToolCollect")
    task.wait(0.35)
    return true
end

function Anomalies.step()
    local happ = workspace:FindFirstChild("Happenings")
    if happ then
        local sun = happ:FindFirstChild("SunflowerBeamsAnomaly")
        if sun and Cfg.autoSunflower then
            if Anomalies.LastSeenFolder ~= sun then
                Anomalies.LastSeenFolder = sun
                App.Stats.Anomalies = App.Stats.Anomalies + 1
            end
            return Anomalies.stepSunflower(sun)
        end
        local bam = happ:FindFirstChild("BambooMinigame")
        if bam and Cfg.autoBamboo then
            if Anomalies.LastSeenFolder ~= bam then
                Anomalies.LastSeenFolder = bam
                App.Stats.Anomalies = App.Stats.Anomalies + 1
            end
            return Anomalies.stepBamboo(bam)
        end
        local bra = happ:FindFirstChild("BrambleAnomaly")
        if bra and Cfg.autoRosebud then
            if Anomalies.LastSeenFolder ~= bra then
                Anomalies.LastSeenFolder = bra
                App.Stats.Anomalies = App.Stats.Anomalies + 1
            end
            return Anomalies.stepRosebud(bra)
        end
    end
    Anomalies.LastSeenFolder = nil

    -- Optional: use Rune Shards when in Sunflower/Bamboo/Rose field and no anomaly active
    if Cfg.autoUseRuneShards and (os.clock() - Anomalies.LastShardTime > 60) then
        local data = Remotes.getCache()
        local shards = (data and data.Eggs and data.Eggs.RuneShards) or 0
        if shards > 0 then
            local fz = workspace:FindFirstChild("FlowerZones")
            local targetField = fz and fz:FindFirstChild("Sunflower Field")
            local _, _, root = getChar()
            if targetField and root then
                Anomalies.LastShardTime = os.clock()
                setStatus("✨ กดใช้ Rune Shards ที่ Sunflower Field")
                Move.GoTo(targetField.Position, 16, false)
                Remotes.fire("PlayerActivesCommand", { Name = "Rune Shards" })
                task.wait(0.45)
                Remotes.fire("RuneShardsEvent", "Confirm", "Sunflower Field")
                task.wait(0.8)
                return true
            end
        end
    end
    return false
end

-- ============================================================
-- WallLoot Module (Wall Runes + Wall Stickers + Blooms + Ants)
-- ============================================================
local WallLoot = {
    LastScan = 0,
}

function WallLoot.checkWallRunes()
    if not Cfg.autoWallRunes then return 0 end
    local count = 0
    local folders = { workspace:FindFirstChild("PlayerRunes"), workspace:FindFirstChild("Runes") }
    for _, folder in ipairs(folders) do
        if folder then
            for _, rune in ipairs(folder:GetChildren()) do
                if not App.Running or not Cfg.enabled or App.PausedByUser then break end
                local txt, col = Remotes.buttonText("Runes", rune)
                if type(txt) == "string" and #txt > 0 and col ~= "Red" then
                    local isChange = string.find(string.lower(txt), "change", 1, true) ~= nil
                    if (not isChange) or Cfg.autoChangeRuneShape then
                        local pos = getObjPos(rune)
                        if pos then
                            setStatus(isChange and "🔄 เปลี่ยนรูปรูนติดกำแพง..." or "🧱 กำลังกดเปิดรูนติดกำแพง...")
                            if Move.GoTo(pos, 11, false) then
                                Remotes.buttonEffect("Runes", rune)
                                count = count + 1
                                App.Stats.WallRunes = App.Stats.WallRunes + 1
                                task.wait(0.6)
                            end
                        end
                    end
                end
            end
        end
    end
    return count
end

function WallLoot.collectWallStickers()
    if not Cfg.autoWallStickers then return 0 end
    local folder = workspace:FindFirstChild("HiddenStickers")
    if not folder then return 0 end
    local count = 0
    for _, part in ipairs(folder:GetChildren()) do
        if not App.Running or not Cfg.enabled or App.PausedByUser then break end
        if part:IsA("BasePart") then
            local cd = part:FindFirstChildOfClass("ClickDetector")
            local dec = part:FindFirstChildOfClass("Decal")
            local visible = (not dec) or (dec.Transparency < 0.95)
            local clickable = cd and cd.MaxActivationDistance > 0
            if visible and clickable then
                setStatus("🖼️ เก็บสติกเกอร์ติดกำแพง...")
                if Move.GoTo(part.Position, 34, false) then
                    local fired = false
                    if fireclickdetector then
                        local ok = pcall(fireclickdetector, cd)
                        if ok then
                            fired = true
                            count = count + 1
                            App.Stats.WallStickers = App.Stats.WallStickers + 1
                        end
                    end
                    -- Backup: invoke HiddenStickerEvent via ClickDetector connection upvalue ID
                    if (not fired) and getconnections and debug and debug.getupvalue then
                        pcall(function()
                            local conns = getconnections(cd.MouseClick)
                            if conns and conns[1] and type(conns[1].Function) == "function" then
                                local fn = conns[1].Function
                                local uv = 1
                                while uv <= 6 do
                                    local okU, val = pcall(debug.getupvalue, fn, uv)
                                    if not okU then break end
                                    if type(val) == "number" or (type(val) == "string" and #val > 0 and #val < 40) then
                                        local okR = Remotes.fire("HiddenStickerEvent", val)
                                        if okR then
                                            count = count + 1
                                            App.Stats.WallStickers = App.Stats.WallStickers + 1
                                            break
                                        end
                                    end
                                    uv = uv + 1
                                end
                            end
                        end)
                    end
                    task.wait(0.3)
                end
            end
        end
    end
    return count
end

function WallLoot.farmBlooms(forceGlobal)
    if not Cfg.autoBlooms and not forceGlobal then return false end
    local plants = workspace:FindFirstChild("PoppablePlants")
    local _, _, root = getChar()
    if not root then return false end

    local bestBloom, bestDist = nil, forceGlobal and 9999 or (Cfg.autoBloomsGlobal and 9999 or 130)
    if plants then
        for _, b in ipairs(plants:GetChildren()) do
            local pos = getObjPos(b)
            if pos then
                local d = hDist(root.Position, pos)
                if d < bestDist then
                    bestDist = d
                    bestBloom = pos
                end
            end
        end
    end

    local did = false
    if bestBloom then
        setStatus("🌸 ฟาร์ม Bloom & เก็บกลีบดอก...")
        if Move.GoTo(bestBloom, 6, true) then
            App.Stats.Blooms = App.Stats.Blooms + 1
            Farm.sweepTokens(bestBloom, 24, 3.5)
            did = true
        end
    end

    -- Chase nearby falling Petals in workspace.Particles
    local parts = workspace:FindFirstChild("Particles")
    if parts then
        local caught = 0
        for _, obj in ipairs(parts:GetChildren()) do
            if caught >= 4 then break end
            if string.find(string.lower(obj.Name), "petal", 1, true) then
                local pPos = getObjPos(obj)
                if pPos and hDist(root.Position, pPos) <= 75 then
                    setStatus("🌸 วิ่งรับกลีบ Bloom Petal...")
                    Move.GoTo(pPos, 4, true)
                    caught = caught + 1
                    did = true
                end
            end
        end
    end
    return did
end

function WallLoot.huntEscapedAnts()
    if not Cfg.autoEscapedAnts then return false end
    local mons = workspace:FindFirstChild("Monsters")
    if not mons then return false end
    for _, m in ipairs(mons:GetChildren()) do
        if string.find(m.Name, "Escaped", 1, true) then
            local pos = getObjPos(m)
            if pos then
                setStatus("🐜 ตี Escaped Ants เก็บ Neonberry!")
                if Move.GoTo(pos, 10, false) then
                    App.Stats.EscapedAnts = App.Stats.EscapedAnts + 1
                    Farm.sweepTokens(pos, 24, 5)
                    return true
                end
            end
        end
    end
    return false
end

function WallLoot.sweepAllWall()
    local r = WallLoot.checkWallRunes()
    local s = WallLoot.collectWallStickers()
    return r, s
end

-- ============================================================
-- Beesmas Module (Toys, 13 Gift Boxes, Snowflakes, Dispensers)
-- ============================================================
local Beesmas = {}

function Beesmas.isToyReady(toyName, toyObj, data)
    if not toyObj then return false end
    if data then
        local now = Remotes.getOsTime()
        local cdVal = toyObj:FindFirstChild("Cooldown")
        if cdVal and cdVal:IsA("NumberValue") and data.ToyTimes then
            local last = data.ToyTimes[toyName] or 0
            if (now - last) < cdVal.Value then
                return false
            end
        end
        local pcdVal = toyObj:FindFirstChild("PlaytimeCooldown")
        if pcdVal and pcdVal:IsA("NumberValue") and data.ToyPlaytimes then
            local pt = Remotes.getTotalPlaytime(data)
            if pt then
                local lastPt = data.ToyPlaytimes[toyName] or 0
                if (pt - lastPt) < pcdVal.Value then
                    return false
                end
            end
        end
    end
    local txt, col = Remotes.buttonText("Toys", toyObj)
    if txt and col ~= "Red" then return true end
    if txt == nil then return data ~= nil end
    return false
end

function Beesmas.collectSnowflakes(maxCount)
    maxCount = maxCount or 8
    local count = 0
    local sources = {}
    local parts = workspace:FindFirstChild("Particles")
    if parts and parts:FindFirstChild("Snowflakes") then
        table.insert(sources, parts.Snowflakes)
    end
    local wsSnow = workspace:FindFirstChild("Snowflakes")
    if wsSnow then
        table.insert(sources, wsSnow)
    end

    for _, folder in ipairs(sources) do
        for _, obj in ipairs(folder:GetChildren()) do
            if count >= maxCount or not App.Running or not Cfg.enabled or App.PausedByUser then
                break
            end
            local pos = getObjPos(obj)
            local char, _, root = getChar()
            if pos and root and hDist(root.Position, pos) <= (tonumber(Cfg.snowScanRange) or 180) then
                -- Project sky-spawning snowflake (Y + 100) straight down to ground level
                local groundPos = Vector3.new(pos.X, root.Position.Y, pos.Z)
                pcall(function()
                    local params = RaycastParams.new()
                    params.FilterType = Enum.RaycastFilterType.Exclude
                    if char then
                        params.FilterDescendantsInstances = { char, folder }
                    else
                        params.FilterDescendantsInstances = { folder }
                    end
                    local hit = workspace:Raycast(Vector3.new(pos.X, pos.Y + 2, pos.Z), Vector3.new(0, -180, 0), params)
                    if hit and hit.Position then
                        groundPos = Vector3.new(hit.Position.X, hit.Position.Y + 2, hit.Position.Z)
                    end
                end)
                setStatus("❄️ กำลังไปรอรับ Snowflake...")
                if Move.GoTo(groundPos, 5, true) then
                    Remotes.fire("ToolCollect")
                    task.wait(0.45)
                    count = count + 1
                    App.Stats.Snowflakes = App.Stats.Snowflakes + 1
                end
            end
        end
    end
    return count
end

function Beesmas.useToyAndLoot(toyName, toyObj, lootSec, isSnow)
    local pos = getObjPos(toyObj)
    if not pos then return false end
    setStatus("🎁 กำลังไปเก็บ: " .. toyName)
    if not Move.GoTo(pos, 8, false) then return false end
    Remotes.fire("ToyEvent", toyName)
    task.wait(0.3)
    Remotes.buttonEffect("Toys", toyObj)
    task.wait(0.5)
    if isSnow then
        Beesmas.collectSnowflakes(10)
        Farm.sweepTokens(pos, 30, math.min(6, lootSec or 6))
    elseif (lootSec or 0) > 0 then
        Farm.sweepTokens(pos, 26, lootSec)
    end
    return true
end

function Beesmas.collectAllToys(force)
    local toysFolder = workspace:FindFirstChild("Toys")
    if not toysFolder then return 0 end
    local data = Remotes.getCache()
    local done = 0
    for _, t in ipairs(BEESMAS_TOYS) do
        if not App.Running or not Cfg.enabled or App.PausedByUser then break end
        if force or Cfg.toys[t.Name] then
            local obj = toysFolder:FindFirstChild(t.Name)
            if obj and Beesmas.isToyReady(t.Name, obj, data) then
                if Beesmas.useToyAndLoot(t.Name, obj, t.LootSec, t.Snow) then
                    done = done + 1
                    App.Stats.ToysCollected = App.Stats.ToysCollected + 1
                end
            end
        end
    end
    return done
end

function Beesmas.openAllGiftBoxes()
    local toysFolder = workspace:FindFirstChild("Toys")
    if not toysFolder then return 0 end
    local data = Remotes.getCache()
    local done = 0
    for _, gName in ipairs(GIFT_BOXES) do
        if not App.Running or not Cfg.enabled or App.PausedByUser then break end
        local obj = toysFolder:FindFirstChild(gName)
        if obj then
            local opened = false
            if data and data.Flags then
                if data.Flags[gName] or data.Flags[gName .. "2026"] then
                    opened = true
                end
            end
            if not opened and Beesmas.isToyReady(gName, obj, data) then
                if Beesmas.useToyAndLoot(gName, obj, 5, false) then
                    done = done + 1
                    App.Stats.GiftsOpened = App.Stats.GiftsOpened + 1
                end
            end
        end
    end
    return done
end

function Beesmas.collectDispensers()
    local toysFolder = workspace:FindFirstChild("Toys")
    if not toysFolder then return 0 end
    local data = Remotes.getCache()
    local done = 0
    for _, d in ipairs(DISPENSERS) do
        if not App.Running or not Cfg.enabled or App.PausedByUser then break end
        if Cfg.dispensers[d.Name] then
            local obj = toysFolder:FindFirstChild(d.Name)
            if obj and Beesmas.isToyReady(d.Name, obj, data) then
                if Beesmas.useToyAndLoot(d.Name, obj, 2, false) then
                    done = done + 1
                    App.Stats.Dispensers = App.Stats.Dispensers + 1
                end
            end
        end
    end
    return done
end

-- ============================================================
-- Quests Module (17 NPCs + Upgraded Auto Tasks)
-- ============================================================
local Quests = {
    ManualTypes = {
        ["Discover Hive Combos"] = "จัด Hive Combos",
        ["Give Presents"] = "มอบกล่อง Present",
        ["Obtain To Give"] = "ส่งของ/สติกเกอร์ให้ NPC",
        ["Complete RBC Quests"] = "ทำเควส Robo Bear Challenge",
        ["Purchase Bee Bear's Catalog Items"] = "ซื้อของใน Catalog Bee Bear",
        ["Earn Badges"] = "เก็บตรา Badge",
    },
    MonsterFields = {
        ["Ladybug"] = "Mushroom Field",
        ["Rhino Beetle"] = "Blue Flower Field",
        ["Spider"] = "Spider Field",
        ["Mantis"] = "Pine Tree Forest",
        ["Scorpion"] = "Rose Field",
        ["Werewolf"] = "Cactus Field",
        ["Vicious Bee"] = "Pepper Patch",
    },
}

function Quests.isBeesmasQuestName(qName, qDef)
    if type(qDef) == "table" and qDef.Theme == "Xmas" then return true end
    if type(qName) ~= "string" then return false end
    if string.find(qName, "Xmas26", 1, true) then return true end
    if string.find(qName, "BeeBear26_", 1, true) then return true end
    if qName == "B.B.M's Naughty List" then return true end
    return false
end

function Quests.isNpcEnabled(npcName, qName)
    for _, n in ipairs(BEESMAS_NPCS) do
        if (npcName and string.find(npcName, n.Key, 1, true))
            or (n.Quest and qName == n.Quest)
            or (n.Prefix and type(qName) == "string" and string.sub(qName, 1, #n.Prefix) == n.Prefix)
        then
            return Cfg.npcs[n.Key] == true
        end
    end
    return true
end

function Quests.findNpcModel(npcName, qName)
    local folder = workspace:FindFirstChild("NPCs")
    if not folder then return nil end
    for _, n in ipairs(BEESMAS_NPCS) do
        if (npcName and string.find(npcName, n.Key, 1, true))
            or (n.Quest and qName == n.Quest)
            or (n.Prefix and type(qName) == "string" and string.sub(qName, 1, #n.Prefix) == n.Prefix)
        then
            local m = folder:FindFirstChild(n.Model)
            if m then return m end
        end
    end
    if npcName then return folder:FindFirstChild(npcName) end
    return nil
end

function Quests.talkToNpc(npcModel)
    if not npcModel then return false end
    local pos = getObjPos(npcModel)
    if not pos then return false end
    if Move.GoTo(pos, 9, false) then
        Remotes.buttonEffect("NPCs", npcModel)
        task.wait(0.4)
        return true
    end
    return false
end

function Quests.getAllBeesmasQuestDefs(qMod)
    local out = {}
    local seen = {}
    if qMod and type(qMod.GetAllQuests) == "function" then
        local ok, allQ = pcall(function() return qMod:GetAllQuests() end)
        if ok and type(allQ) == "table" then
            for qName, qDef in pairs(allQ) do
                if type(qDef) == "table" and Quests.isBeesmasQuestName(qName, qDef) then
                    out[qName] = qDef
                    seen[qName] = true
                end
            end
        end
    end
    if qMod and type(qMod.Get) == "function" then
        for _, n in ipairs(BEESMAS_NPCS) do
            if n.Quest and not seen[n.Quest] then
                local ok, qDef = pcall(function() return qMod:Get(n.Quest) end)
                if ok and type(qDef) == "table" then out[n.Quest] = qDef end
            end
        end
        for idx = 1, 20 do
            local qn = "BeeBear26_" .. tostring(idx)
            if not seen[qn] then
                local ok, qDef = pcall(function() return qMod:Get(qn) end)
                if ok and type(qDef) == "table" then out[qn] = qDef end
            end
        end
    end
    return out
end

function Quests.feedTreats(needed)
    if not Cfg.autoFeedTreats then return false end
    local data = Remotes.getCache()
    if not data or not data.Eggs or not data.Honeycomb then return false end
    local avail = data.Eggs.Treat or 0
    if avail <= 0 then return false end
    local cap = math.min(needed, tonumber(Cfg.maxTreatsPerQuest) or 250, avail)
    if cap <= 0 then return false end
    local targetCell = nil
    for colKey, colTbl in pairs(data.Honeycomb) do
        if type(colTbl) == "table" then
            for rowKey, cell in pairs(colTbl) do
                if type(cell) == "table" and cell.Type then
                    local c = tonumber(string.match(tostring(colKey), "%d+"))
                    local r = tonumber(string.match(tostring(rowKey), "%d+"))
                    if c and r then
                        targetCell = { c = c, r = r }
                        break
                    end
                end
            end
        end
        if targetCell then break end
    end
    if not targetCell then return false end
    setStatus("🍖 ป้อน Treat " .. tostring(cap) .. " อันให้ผึ้ง...")
    local ok = Remotes.fire("ConstructHiveCellFromEgg", targetCell.c, targetCell.r, "Treat", cap, false)
    if ok then
        App.Stats.TreatsFed = App.Stats.TreatsFed + cap
    end
    return ok
end

function Quests.ClaimAndAcceptAll()
    local data = Remotes.getCache()
    local qMod = Remotes.getQuestsModule()
    if not data or not qMod or not data.Quests then return 0, 0 end

    local defs = Quests.getAllBeesmasQuestDefs(qMod)
    local claimed, accepted = 0, 0
    local activeSet, completedSet = {}, {}

    if type(data.Quests.Completed) == "table" then
        for _, qn in ipairs(data.Quests.Completed) do completedSet[qn] = true end
    end

    if type(data.Quests.Active) == "table" then
        for _, aq in ipairs(data.Quests.Active) do
            local qName = aq.Name
            activeSet[qName] = true
            local qDef = defs[qName]
            if not qDef and type(qMod.Get) == "function" then
                local ok, d = pcall(function() return qMod:Get(qName) end)
                if ok then qDef = d end
            end
            if qDef and Quests.isBeesmasQuestName(qName, qDef) and Quests.isNpcEnabled(qDef.NPC, qName) then
                local canDone = false
                if type(qMod.CanComplete) == "function" then
                    local okC, res = pcall(function() return qMod:CanComplete(qName, data) end)
                    if okC and res == true then canDone = true end
                end
                if canDone then
                    setStatus("ส่งเควส: " .. tostring(qDef.DisplayName or qName))
                    Remotes.fire("CompleteQuest", qName)
                    task.wait(0.35)
                    local npcM = Quests.findNpcModel(qDef.NPC, qName)
                    if npcM then
                        Quests.talkToNpc(npcM)
                        Remotes.fire("CompleteQuest", qName)
                    end
                    claimed = claimed + 1
                    App.Stats.QuestsClaimed = App.Stats.QuestsClaimed + 1
                end
            end
        end
    end

    for qName, qDef in pairs(defs) do
        if not App.Running or not Cfg.enabled then break end
        if not activeSet[qName] and not completedSet[qName] and Quests.isNpcEnabled(qDef.NPC, qName) then
            local okReq = true
            if type(qMod.CheckRequirements) == "function" and qDef.Requirements then
                local okR, resR = pcall(function() return qMod:CheckRequirements(qName, data) end)
                if okR then okReq = (resR == true) else okReq = false end
            end
            if okReq then
                setStatus("รับเควสใหม่: " .. tostring(qDef.DisplayName or qName))
                local okG = Remotes.fire("GiveQuest", qName)
                task.wait(0.3)
                if not okG then
                    local npcM = Quests.findNpcModel(qDef.NPC, qName)
                    if npcM then
                        Quests.talkToNpc(npcM)
                        Remotes.fire("GiveQuest", qName)
                    end
                end
                accepted = accepted + 1
                App.Stats.QuestsAccepted = App.Stats.QuestsAccepted + 1
            end
        end
    end

    return claimed, accepted
end

function Quests.scanProgress()
    local data = Remotes.getCache()
    local qMod = Remotes.getQuestsModule()
    App.QuestEntries = {}
    App.ManualEntries = {}
    if not data or not qMod or not data.Quests or type(data.Quests.Active) ~= "table" then
        App.ActiveQuestText = "ไม่พบข้อมูลเควสในเกม"
        return nil
    end

    local firstRunnable = nil
    for _, aq in ipairs(data.Quests.Active) do
        local qName = aq.Name
        local okD, qDef = pcall(function() return qMod:Get(qName) end)
        if okD and type(qDef) == "table" and Quests.isBeesmasQuestName(qName, qDef) and Quests.isNpcEnabled(qDef.NPC, qName) then
            local title = tostring(qDef.DisplayName or qName)
            local tasks = qDef.Tasks
            if type(tasks) == "function" then
                local okT, rt = pcall(tasks, data)
                if okT then tasks = rt end
            end
            local okP, prog = false, nil
            if type(qMod.Progress) == "function" then
                okP, prog = pcall(function() return qMod:Progress(qName, data) end)
            end
            if (not okP) or type(prog) ~= "table" then
                okP, prog = pcall(function()
                    return qMod:GetProgression(tasks, data, aq.StartValues, qName)
                end)
            end
            if type(tasks) == "table" and okP and type(prog) == "table" then
                for i, tp in ipairs(prog) do
                    local pct = (type(tp) == "table" and tp[1]) or 0
                    local ti = tasks[i]
                    if ti and pct < 1 then
                        local tType = tostring(ti.Type or "?")
                        local pctTxt = string.format("%d%%", math.floor(pct * 100))
                        local manualLabel = Quests.ManualTypes[tType]
                        if manualLabel then
                            local line = string.format("✋ [%s] %s (%s)", title, manualLabel, pctTxt)
                            table.insert(App.ManualEntries, line)
                            table.insert(App.QuestEntries, line)
                        else
                            local field = nil
                            local detail = tType
                            if tType == "Collect Pollen" or tType == "Collect Goo" then
                                if ti.Zone then field = ti.Zone
                                elseif ti.Color == "Blue" then field = Cfg.bestBlueField
                                elseif ti.Color == "Red" then field = Cfg.bestRedField
                                elseif ti.Color == "White" then field = Cfg.bestWhiteField
                                else field = Cfg.bestBlueField end
                                detail = tType .. " @ " .. tostring(field)
                            elseif tType == "Make Honey" then
                                field = Cfg.bestBlueField
                                detail = "ผลิต Honey @ " .. field
                            elseif tType == "Collect Tokens" then
                                field = ti.Zone or Cfg.bestBlueField
                                detail = "เก็บโทเคน " .. tostring(ti.Tag or "")
                            elseif tType == "Have Total" and type(ti.Tag) == "table" and ti.Tag[1] == "Petals" then
                                detail = "เก็บ Bloom Petals"
                            elseif tType == "Defeat Monsters" and ti.MonsterType then
                                field = Quests.MonsterFields[ti.MonsterType]
                                detail = "ตี " .. tostring(ti.MonsterType)
                            elseif tType == "Collect Items" and ti.Item == "Snowflake" then
                                detail = "เก็บ Snowflake"
                            elseif tType == "Feed Treats" then
                                detail = "ป้อน Treat"
                            end
                            local line = string.format("▶ [%s] %s (%s)", title, detail, pctTxt)
                            table.insert(App.QuestEntries, line)
                            if not firstRunnable then
                                firstRunnable = {
                                    QuestName = qName,
                                    Title = title,
                                    Task = ti,
                                    Type = tType,
                                    Field = field,
                                    Progress = tp,
                                }
                            end
                        end
                    end
                end
            end
        end
    end

    if #App.QuestEntries == 0 then
        App.ActiveQuestText = "ไม่มีเควส Beesmas ค้าง"
    else
        App.ActiveQuestText = string.format("ค้าง %d ข้อ (ทำมือ %d ข้อ)", #App.QuestEntries, #App.ManualEntries)
    end
    return firstRunnable
end

function Quests.stepTask(entry)
    if not entry then return false end
    local tType = entry.Type
    local ti = entry.Task
    if tType == "Collect Pollen" and entry.Field then
        return Farm.farmInField(entry.Field, 14, false)
    elseif tType == "Collect Goo" and entry.Field then
        return Farm.farmInField(entry.Field, 14, true)
    elseif tType == "Make Honey" then
        Farm.farmInField(Cfg.bestBlueField, 14, false)
        return Farm.convertIfFull()
    elseif tType == "Collect Tokens" and entry.Field then
        return Farm.farmInField(entry.Field, 12, false)
    elseif tType == "Have Total" and type(ti.Tag) == "table" and ti.Tag[1] == "Petals" then
        return WallLoot.farmBlooms(true)
    elseif tType == "Defeat Monsters" and entry.Field then
        return Farm.farmInField(entry.Field, 10, false)
    elseif tType == "Collect Items" and ti.Item == "Snowflake" then
        return Beesmas.collectSnowflakes(10) > 0
    elseif tType == "Feed Treats" or (tType == "Use Items" and ti.Item == "Treat") then
        return Quests.feedTreats(tonumber(ti.Amount) or 100)
    end
    return false
end

function Quests.buildReport()
    local lines = {
        "=== รายงาน Beesmas 2026 Pack v" .. App.Version .. " ===",
        "โหมดเดิน: " .. Cfg.moveMode .. " | Dual Atlas: " .. tostring(Cfg.dualWithAtlas),
        string.format("เควส(ส่ง/รับ): %d/%d | Toys: %d | Gifts: %d | Snow: %d",
            App.Stats.QuestsClaimed, App.Stats.QuestsAccepted, App.Stats.ToysCollected, App.Stats.GiftsOpened, App.Stats.Snowflakes),
        string.format("Anomalies: %d | Runes: %d | WallStickers: %d | Blooms: %d | EscAnts: %d",
            App.Stats.Anomalies, App.Stats.WallRunes, App.Stats.WallStickers, App.Stats.Blooms, App.Stats.EscapedAnts),
        "",
        "--- รายการเควส Beesmas ---",
    }
    if #App.QuestEntries == 0 then
        table.insert(lines, "(ไม่มีเควสค้าง)")
    else
        for _, l in ipairs(App.QuestEntries) do table.insert(lines, l) end
    end
    return table.concat(lines, "\n")
end

-- ============================================================
-- UI Module (Atlas v1.0 Dark Theme, Full Thai, 6 Tabs)
-- ============================================================
local UI = {}
local C = {
    Header = Color3.fromRGB(37, 70, 122),
    Bg = Color3.fromRGB(20, 21, 23),
    Card = Color3.fromRGB(30, 32, 36),
    Border = Color3.fromRGB(54, 59, 68),
    Accent = Color3.fromRGB(47, 111, 237),
    Text = Color3.fromRGB(238, 242, 246),
    Muted = Color3.fromRGB(160, 168, 180),
    Green = Color3.fromRGB(34, 197, 94),
    Amber = Color3.fromRGB(245, 158, 11),
    Red = Color3.fromRGB(239, 68, 68),
}

local function makeCorner(parent, r)
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, r or 6)
    c.Parent = parent
    return c
end

local function makeStroke(parent, col)
    local s = Instance.new("UIStroke")
    s.Color = col or C.Border
    s.Thickness = 1
    s.Parent = parent
    return s
end

local function makeLabel(parent, txt, size, col, bold)
    local l = Instance.new("TextLabel")
    l.BackgroundTransparency = 1
    l.Text = txt
    l.TextColor3 = col or C.Text
    l.TextSize = size or 12
    l.Font = bold and Enum.Font.GothamBold or Enum.Font.Gotham
    l.TextXAlignment = Enum.TextXAlignment.Left
    l.TextWrapped = true
    l.Size = UDim2.new(1, 0, 0, (size or 12) + 8)
    l.Parent = parent
    return l
end

local function makeButton(parent, txt, bgCol, onClick)
    local b = Instance.new("TextButton")
    b.Size = UDim2.new(1, 0, 0, 30)
    b.BackgroundColor3 = bgCol or C.Accent
    b.TextColor3 = C.Text
    b.TextSize = 11
    b.Font = Enum.Font.GothamBold
    b.Text = txt
    b.AutoButtonColor = true
    b.Parent = parent
    makeCorner(b, 6)
    b.MouseButton1Click:Connect(function() pcall(onClick) end)
    return b
end

local function makeToggle(parent, labelTxt, getFn, setFn)
    local row = Instance.new("Frame")
    row.Size = UDim2.new(1, 0, 0, 26)
    row.BackgroundColor3 = C.Card
    row.Parent = parent
    makeCorner(row, 6)

    local lbl = Instance.new("TextLabel")
    lbl.BackgroundTransparency = 1
    lbl.Size = UDim2.new(1, -56, 1, 0)
    lbl.Position = UDim2.new(0, 8, 0, 0)
    lbl.Text = labelTxt
    lbl.TextColor3 = C.Text
    lbl.TextSize = 11
    lbl.Font = Enum.Font.Gotham
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.TextTruncate = Enum.TextTruncate.AtEnd
    lbl.Parent = row

    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(0, 44, 0, 20)
    btn.Position = UDim2.new(1, -50, 0.5, -10)
    btn.TextSize = 10
    btn.Font = Enum.Font.GothamBold
    btn.TextColor3 = C.Text
    btn.Parent = row
    makeCorner(btn, 10)

    local function sync()
        local on = getFn() == true
        btn.BackgroundColor3 = on and C.Green or Color3.fromRGB(65, 70, 80)
        btn.Text = on and "เปิด" or "ปิด"
    end
    sync()
    btn.MouseButton1Click:Connect(function()
        setFn(not (getFn() == true))
        saveConfig()
        sync()
    end)
    return row, sync
end

local function makeStepper(parent, labelTxt, getFn, setFn, step, minV, maxV)
    local row = Instance.new("Frame")
    row.Size = UDim2.new(1, 0, 0, 28)
    row.BackgroundColor3 = C.Card
    row.Parent = parent
    makeCorner(row, 6)

    local lbl = Instance.new("TextLabel")
    lbl.BackgroundTransparency = 1
    lbl.Size = UDim2.new(1, -110, 1, 0)
    lbl.Position = UDim2.new(0, 8, 0, 0)
    lbl.TextColor3 = C.Text
    lbl.TextSize = 11
    lbl.Font = Enum.Font.Gotham
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.Parent = row

    local function sync()
        lbl.Text = labelTxt .. ": " .. tostring(getFn())
    end
    sync()

    local minus = Instance.new("TextButton")
    minus.Size = UDim2.new(0, 38, 0, 22)
    minus.Position = UDim2.new(1, -86, 0.5, -11)
    minus.BackgroundColor3 = Color3.fromRGB(65, 70, 80)
    minus.TextColor3 = C.Text
    minus.Text = "-" .. tostring(step)
    minus.TextSize = 11
    minus.Font = Enum.Font.GothamBold
    minus.Parent = row
    makeCorner(minus, 5)

    local plus = Instance.new("TextButton")
    plus.Size = UDim2.new(0, 38, 0, 22)
    plus.Position = UDim2.new(1, -44, 0.5, -11)
    plus.BackgroundColor3 = C.Accent
    plus.TextColor3 = C.Text
    plus.Text = "+" .. tostring(step)
    plus.TextSize = 11
    plus.Font = Enum.Font.GothamBold
    plus.Parent = row
    makeCorner(plus, 5)

    minus.MouseButton1Click:Connect(function()
        setFn(math.clamp(getFn() - step, minV, maxV))
        saveConfig()
        sync()
    end)
    plus.MouseButton1Click:Connect(function()
        setFn(math.clamp(getFn() + step, minV, maxV))
        saveConfig()
        sync()
    end)
    return row
end

local function makeDraggable(handle, target)
    local dragging = false
    local dragStart, startPos
    local c1 = handle.InputBegan:Connect(function(inp)
        if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            dragStart = inp.Position
            startPos = target.Position
        end
    end)
    local c2 = UserInputService.InputChanged:Connect(function(inp)
        if dragging and (inp.UserInputType == Enum.UserInputType.MouseMovement or inp.UserInputType == Enum.UserInputType.Touch) then
            local delta = inp.Position - dragStart
            target.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
        end
    end)
    local c3 = UserInputService.InputEnded:Connect(function(inp)
        if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
            dragging = false
        end
    end)
    table.insert(App.Connections, c1)
    table.insert(App.Connections, c2)
    table.insert(App.Connections, c3)
end

local function makeScrollPage(parent)
    local sf = Instance.new("ScrollingFrame")
    sf.Size = UDim2.new(1, 0, 1, 0)
    sf.BackgroundTransparency = 1
    sf.ScrollBarThickness = 4
    sf.CanvasSize = UDim2.new(0, 0, 0, 0)
    sf.AutomaticCanvasSize = Enum.AutomaticSize.Y
    sf.Visible = false
    sf.Parent = parent

    local lay = Instance.new("UIListLayout")
    lay.Padding = UDim.new(0, 6)
    lay.SortOrder = Enum.SortOrder.LayoutOrder
    lay.Parent = sf

    local pad = Instance.new("UIPadding")
    pad.PaddingLeft = UDim.new(0, 6)
    pad.PaddingRight = UDim.new(0, 8)
    pad.PaddingTop = UDim.new(0, 6)
    pad.PaddingBottom = UDim.new(0, 10)
    pad.Parent = sf
    return sf
end

function UI.build()
    local sg = Instance.new("ScreenGui")
    sg.Name = "BSS_Beesmas2026_Pack"
    sg.ResetOnSpawn = false
    sg.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    sg.Parent = getSafeGuiParent()
    App.Gui = sg

    -- Draggable pill toggle
    local pill = Instance.new("TextButton")
    pill.Size = UDim2.new(0, 126, 0, 32)
    pill.Position = UDim2.new(0, 14, 0, 120)
    pill.BackgroundColor3 = C.Header
    pill.TextColor3 = C.Text
    pill.TextSize = 11
    pill.Font = Enum.Font.GothamBold
    pill.Text = "🎄 Beesmas 26 v2"
    pill.Parent = sg
    makeCorner(pill, 16)
    makeStroke(pill, C.Accent)
    makeDraggable(pill, pill)

    -- Main window
    local win = Instance.new("Frame")
    win.Size = UDim2.new(0, 368, 0, 400)
    win.Position = UDim2.new(0.5, -184, 0.5, -200)
    win.BackgroundColor3 = C.Bg
    win.ClipsDescendants = true
    win.Parent = sg
    makeCorner(win, 10)
    makeStroke(win, C.Border)

    local header = Instance.new("Frame")
    header.Size = UDim2.new(1, 0, 0, 36)
    header.BackgroundColor3 = C.Header
    header.Parent = win
    makeDraggable(header, win)

    local title = Instance.new("TextLabel")
    title.BackgroundTransparency = 1
    title.Size = UDim2.new(1, -68, 1, 0)
    title.Position = UDim2.new(0, 10, 0, 0)
    title.Text = "🎄 ผึ้งไทย Beesmas 2026 v" .. App.Version
    title.TextColor3 = C.Text
    title.TextSize = 13
    title.Font = Enum.Font.GothamBold
    title.TextXAlignment = Enum.TextXAlignment.Left
    title.Parent = header

    local hideBtn = Instance.new("TextButton")
    hideBtn.Size = UDim2.new(0, 28, 0, 24)
    hideBtn.Position = UDim2.new(1, -34, 0.5, -12)
    hideBtn.BackgroundColor3 = Color3.fromRGB(25, 45, 80)
    hideBtn.TextColor3 = C.Text
    hideBtn.Text = "—"
    hideBtn.TextSize = 14
    hideBtn.Font = Enum.Font.GothamBold
    hideBtn.Parent = header
    makeCorner(hideBtn, 6)

    pill.MouseButton1Click:Connect(function() win.Visible = not win.Visible end)
    hideBtn.MouseButton1Click:Connect(function() win.Visible = false end)

    -- 6-Tab bar
    local tabBar = Instance.new("Frame")
    tabBar.Size = UDim2.new(1, 0, 0, 30)
    tabBar.Position = UDim2.new(0, 0, 0, 36)
    tabBar.BackgroundColor3 = C.Card
    tabBar.Parent = win

    local tabLay = Instance.new("UIListLayout")
    tabLay.FillDirection = Enum.FillDirection.Horizontal
    tabLay.HorizontalAlignment = Enum.HorizontalAlignment.Center
    tabLay.VerticalAlignment = Enum.VerticalAlignment.Center
    tabLay.Padding = UDim.new(0, 2)
    tabLay.Parent = tabBar

    local body = Instance.new("Frame")
    body.Size = UDim2.new(1, 0, 1, -66)
    body.Position = UDim2.new(0, 0, 0, 66)
    body.BackgroundTransparency = 1
    body.Parent = win

    local tabDefs = {
        { Key = "home", Label = "หน้าหลัก" },
        { Key = "new26", Label = "ระบบใหม่" },
        { Key = "quests", Label = "เควส" },
        { Key = "loot", Label = "เก็บของ" },
        { Key = "move", Label = "การเดิน" },
        { Key = "cfg", Label = "ตั้งค่า" },
    }
    local pages, tabBtns = {}, {}

    local function selectTab(k)
        for key, pg in pairs(pages) do pg.Visible = (key == k) end
        for key, bt in pairs(tabBtns) do
            bt.BackgroundColor3 = (key == k) and C.Accent or Color3.fromRGB(40, 44, 52)
        end
    end

    for _, td in ipairs(tabDefs) do
        local bt = Instance.new("TextButton")
        bt.Size = UDim2.new(0.16, 0, 0, 24)
        bt.Text = td.Label
        bt.TextColor3 = C.Text
        bt.TextSize = 9
        bt.Font = Enum.Font.GothamBold
        bt.Parent = tabBar
        makeCorner(bt, 5)
        tabBtns[td.Key] = bt
        pages[td.Key] = makeScrollPage(body)
        bt.MouseButton1Click:Connect(function() selectTab(td.Key) end)
    end

    -- TAB 1: หน้าหลัก
    local pHome = pages.home
    App.UI.StatusLabel = makeLabel(pHome, "สถานะ: " .. App.Status, 12, C.Green, true)
    App.UI.ModeLabel = makeLabel(pHome, "โหมดเดิน: " .. Cfg.moveMode, 11, C.Amber, true)
    App.UI.StatsLabel = makeLabel(pHome, "เควส: 0/0 | Toys: 0 | Gifts: 0 | Snow: 0", 10, C.Muted, false)
    App.UI.NewStatsLabel = makeLabel(pHome, "Anomaly: 0 | รูนกำแพง: 0 | สติกเกอร์: 0 | Bloom: 0", 10, C.Muted, false)

    makeToggle(pHome, "เปิดทำงานอัตโนมัติ (Master)", function() return Cfg.enabled end, function(v)
        Cfg.enabled = v
        if not v then
            Move.cancelActive()
            Move.restoreWalkSpeed()
            setStatus("หยุดชั่วคราว")
        else
            setStatus("เปิดทำงานแล้ว")
        end
    end)

    makeToggle(pHome, "โหมดคู่ Atlas v1.3.0 (ไม่แย่งฟาร์มหลัก)", function() return Cfg.dualWithAtlas end, function(v) Cfg.dualWithAtlas = v end)

    makeButton(pHome, "🧱 กวาดสติกเกอร์ + กดรูนติดกำแพงทันที", Color3.fromRGB(14, 165, 233), function()
        task.spawn(function()
            local r, s = WallLoot.sweepAllWall()
            setStatus(string.format("กดรูน %d | สติกเกอร์กำแพง %d", r, s))
            UI.refreshHome()
        end)
    end)
    makeButton(pHome, "🎁 รับ + ส่งเควส Beesmas ทันที", C.Accent, function()
        task.spawn(function()
            local c, a = Quests.ClaimAndAcceptAll()
            Quests.scanProgress()
            setStatus(string.format("ส่งเควส %d | รับใหม่ %d", c, a))
            UI.refreshHome()
        end)
    end)
    makeButton(pHome, "🎄 เก็บของ Beesmas ทันที (Toys + Snowflakes)", C.Green, function()
        task.spawn(function()
            local n = Beesmas.collectAllToys(false)
            local s = Beesmas.collectSnowflakes(8)
            setStatus(string.format("เก็บ Toy %d | Snowflake %d", n, s))
            UI.refreshHome()
        end)
    end)
    makeButton(pHome, "📦 เปิดกล่อง Gift Box ทันที (13 กล่อง)", Color3.fromRGB(168, 85, 247), function()
        task.spawn(function()
            local g = Beesmas.openAllGiftBoxes()
            setStatus("เปิดกล่อง Gift Box ได้ " .. tostring(g) .. " กล่อง")
            UI.refreshHome()
        end)
    end)
    makeButton(pHome, "📋 คัดลอกรายงานทั้งหมด", Color3.fromRGB(59, 68, 84), function()
        Quests.scanProgress()
        local ok = copyToClipboard(Quests.buildReport())
        setStatus(ok and "คัดลอกรายงานเรียบร้อย!" or "อุปกรณ์ไม่รองรับ clipboard")
    end)
    makeButton(pHome, "⛔ ปิดสคริปต์ทั้งหมด", C.Red, function()
        if genv.__BSS_BEESMAS2026_CLEANUP then genv.__BSS_BEESMAS2026_CLEANUP() end
    end)

    -- TAB 2: ระบบใหม่ (2026-12-25)
    local pN = pages.new26
    makeLabel(pN, "Anomalies (อัปเดต 2026-12-25 — ให้ความสำคัญสูงสุด):", 11, C.Amber, true)
    makeToggle(pN, "🌻 Auto ทานตะวัน (Sunflower Beams)", function() return Cfg.autoSunflower end, function(v) Cfg.autoSunflower = v end)
    makeToggle(pN, "🎋 Auto ไผ่ (Bamboo Shoots + ปีนรางวัล)", function() return Cfg.autoBamboo end, function(v) Cfg.autoBamboo = v end)
    makeToggle(pN, "🌹 Auto กุหลาบ (Rosebuds / Brambles)", function() return Cfg.autoRosebud end, function(v) Cfg.autoRosebud = v end)

    makeLabel(pN, "ของติดกำแพง & ฟีเจอร์ใหม่ทั้งหมด:", 11, C.Amber, true)
    makeToggle(pN, "🧱 Auto กดรูนติดกำแพง (Wall Runes)", function() return Cfg.autoWallRunes end, function(v) Cfg.autoWallRunes = v end)
    makeToggle(pN, "🔄 เปลี่ยนรูปรูนเมื่อเงียบ (Change Shape)", function() return Cfg.autoChangeRuneShape end, function(v) Cfg.autoChangeRuneShape = v end)
    makeToggle(pN, "🖼️ Auto เก็บสติกเกอร์ติดกำแพง (Wall Stickers)", function() return Cfg.autoWallStickers end, function(v) Cfg.autoWallStickers = v end)
    makeToggle(pN, "🌸 Auto ฟาร์ม Bloom & รับกลีบ Petal", function() return Cfg.autoBlooms end, function(v) Cfg.autoBlooms = v end)
    makeToggle(pN, "🌍 เดินข้ามสนามไปหา Bloom ทุกที่", function() return Cfg.autoBloomsGlobal end, function(v) Cfg.autoBloomsGlobal = v end)
    makeToggle(pN, "🐜 Auto ตี Escaped Ants (Neonberry)", function() return Cfg.autoEscapedAnts end, function(v) Cfg.autoEscapedAnts = v end)
    makeToggle(pN, "✨ กดใช้ Rune Shards อัตโนมัติ (ใช้ของ)", function() return Cfg.autoUseRuneShards end, function(v) Cfg.autoUseRuneShards = v end)

    makeButton(pN, "🧱 กวาดสติกเกอร์ + รูนกำแพงทันที", C.Accent, function()
        task.spawn(function()
            local r, s = WallLoot.sweepAllWall()
            setStatus(string.format("รูน %d | สติกเกอร์ %d", r, s))
            UI.refreshHome()
        end)
    end)
    makeButton(pN, "🌸 ฟาร์ม Bloom รอบตัวทันที", C.Green, function()
        task.spawn(function()
            local ok = WallLoot.farmBlooms(true)
            setStatus(ok and "ฟาร์ม Bloom เสร็จ!" or "ไม่พบ Bloom ในแผนที่ตอนนี้")
            UI.refreshHome()
        end)
    end)

    -- TAB 3: เควส
    local pQ = pages.quests
    makeToggle(pQ, "ทำเควส Beesmas อัตโนมัติ", function() return Cfg.autoQuests end, function(v) Cfg.autoQuests = v end)
    makeToggle(pQ, "รับ & ส่งเควสอัตโนมัติ", function() return Cfg.autoClaimAccept end, function(v) Cfg.autoClaimAccept = v end)
    makeToggle(pQ, "ฟาร์มข้อ Pollen/Goo/Mob/Honey/Snow/Bloom", function() return Cfg.autoFarmTasks end, function(v) Cfg.autoFarmTasks = v end)
    makeToggle(pQ, "ป้อน Treat อัตโนมัติ (Feed Treats)", function() return Cfg.autoFeedTreats end, function(v) Cfg.autoFeedTreats = v end)
    makeStepper(pQ, "จำกัดป้อน Treat ต่อครั้ง", function() return Cfg.maxTreatsPerQuest end, function(v) Cfg.maxTreatsPerQuest = v end, 50, 50, 5000)

    App.UI.QuestSummary = makeLabel(pQ, "สรุปเควส: กำลังสแกน...", 11, C.Amber, true)
    App.UI.QuestBox = makeLabel(pQ, "-", 10, C.Muted, false)
    App.UI.QuestBox.Size = UDim2.new(1, 0, 0, 110)
    App.UI.QuestBox.TextYAlignment = Enum.TextYAlignment.Top

    makeLabel(pQ, "เลือก NPC เควสคริสต์มาส (17 ตัว):", 11, C.Text, true)
    for _, n in ipairs(BEESMAS_NPCS) do
        local key = n.Key
        makeToggle(pQ, n.Label, function() return Cfg.npcs[key] end, function(v) Cfg.npcs[key] = v end)
    end

    -- TAB 4: เก็บของ
    local pL = pages.loot
    makeToggle(pL, "เก็บของ Beesmas อัตโนมัติ (Toys)", function() return Cfg.autoToys end, function(v) Cfg.autoToys = v end)
    makeToggle(pL, "เปิดกล่อง Gift Box อัตโนมัติ (13 กล่อง)", function() return Cfg.autoGifts end, function(v) Cfg.autoGifts = v end)
    makeToggle(pL, "เก็บ Snowflake อัตโนมัติ", function() return Cfg.autoSnowflakes end, function(v) Cfg.autoSnowflakes = v end)
    makeToggle(pL, "เก็บ Dispenser เสริม (Glue/Clock/Pass)", function() return Cfg.autoDispensers end, function(v) Cfg.autoDispensers = v end)

    makeLabel(pL, "ของ Beesmas (13 ชิ้น):", 11, C.Text, true)
    for _, t in ipairs(BEESMAS_TOYS) do
        local tName = t.Name
        makeToggle(pL, t.Label, function() return Cfg.toys[tName] end, function(v) Cfg.toys[tName] = v end)
    end

    makeLabel(pL, "ตู้ Dispenser เสริม:", 11, C.Text, true)
    for _, d in ipairs(DISPENSERS) do
        local dName = d.Name
        makeToggle(pL, d.Label, function() return Cfg.dispensers[dName] end, function(v) Cfg.dispensers[dName] = v end)
    end

    -- TAB 5: การเดิน
    local pM = pages.move
    makeLabel(pM, "⚠ WalkSpeed / Tween มีความเสี่ยงถูกตรวจจับ — ค่าเริ่มต้น Safe", 10, C.Amber, true)
    local modeBtns = {}
    local function syncModeBtns()
        for m, b in pairs(modeBtns) do
            b.BackgroundColor3 = (Cfg.moveMode == m) and C.Accent or Color3.fromRGB(48, 52, 60)
        end
        if App.UI.ModeLabel then
            App.UI.ModeLabel.Text = "โหมดเดิน: " .. Cfg.moveMode .. (Cfg.moveMode == "Safe" and " (ปลอดภัย)" or " (เสี่ยงตรวจจับ)")
        end
    end
    for _, info in ipairs({
        { Key = "Safe", Text = "🛡 Safe: Pathfinding + ปืนใหญ่ (แนะนำ)" },
        { Key = "WalkSpeed", Text = "⚡ WalkSpeed: วิ่งเร็ว (เปิดเอง)" },
        { Key = "Tween", Text = "🚀 Tween: ลอยตรงไปยังจุด (เปิดเอง)" },
    }) do
        local mKey = info.Key
        modeBtns[mKey] = makeButton(pM, info.Text, Color3.fromRGB(48, 52, 60), function()
            Cfg.moveMode = mKey
            Move.cancelActive()
            Move.restoreWalkSpeed()
            saveConfig()
            syncModeBtns()
        end)
    end
    syncModeBtns()

    makeToggle(pM, "ใช้ปืนใหญ่ (Red/Blue/Yellow Cannon)", function() return Cfg.useCannon end, function(v) Cfg.useCannon = v end)
    makeStepper(pM, "ความเร็ว WalkSpeed", function() return Cfg.walkSpeed end, function(v)
        Cfg.walkSpeed = v
        Move.applyWalkSpeedIfOptIn()
    end, 4, 24, 90)
    makeStepper(pM, "ความเร็ว Tween", function() return Cfg.tweenSpeed end, function(v) Cfg.tweenSpeed = v end, 5, 30, 120)
    makeStepper(pM, "ระยะเก็บ Snowflake (studs)", function() return Cfg.snowScanRange end, function(v) Cfg.snowScanRange = v end, 20, 60, 320)

    -- TAB 6: ตั้งค่า
    local pC = pages.cfg
    makeToggle(pC, "พักเมื่อกำลังแปลงน้ำผึ้ง (Dual Friendly)", function() return Cfg.pauseWhenConverting end, function(v) Cfg.pauseWhenConverting = v end)
    makeToggle(pC, "วางสปริงเกอร์ตอนฟาร์มเควส", function() return Cfg.autoSprinkler end, function(v) Cfg.autoSprinkler = v end)
    makeToggle(pC, "กลับรังแปลงเมื่อกระเป๋าเต็ม", function() return Cfg.autoConvert end, function(v) Cfg.autoConvert = v end)
    makeToggle(pC, "ใช้ Gumdrops ช่วยเควส Goo", function() return Cfg.useGumdrops end, function(v) Cfg.useGumdrops = v end)
    makeStepper(pC, "กลับรังเมื่อกระเป๋า (%)", function() return Cfg.convertAt end, function(v) Cfg.convertAt = v end, 5, 50, 100)
    makeStepper(pC, "รอบเช็ก Toys (วินาที)", function() return Cfg.toyScanInterval end, function(v) Cfg.toyScanInterval = v end, 10, 15, 180)
    makeStepper(pC, "รอบกวาดกำแพง/รูน/สติกเกอร์ (วิ)", function() return Cfg.wallScanInterval end, function(v) Cfg.wallScanInterval = v end, 5, 10, 120)
    makeStepper(pC, "รอบเช็ก Quests (วินาที)", function() return Cfg.questScanInterval end, function(v) Cfg.questScanInterval = v end, 5, 5, 60)

    makeButton(pC, "💾 บันทึกการตั้งค่า", C.Green, function()
        saveConfig()
        setStatus("บันทึกการตั้งค่าแล้ว!")
    end)

    selectTab("home")
end

function UI.refreshHome()
    if App.UI.StatsLabel then
        App.UI.StatsLabel.Text = string.format(
            "เควส(ส่ง/รับ): %d/%d | Toys: %d | Gifts: %d | Snow: %d",
            App.Stats.QuestsClaimed, App.Stats.QuestsAccepted,
            App.Stats.ToysCollected, App.Stats.GiftsOpened, App.Stats.Snowflakes
        )
    end
    if App.UI.NewStatsLabel then
        App.UI.NewStatsLabel.Text = string.format(
            "Anomaly: %d | รูนกำแพง: %d | สติกเกอร์: %d | Bloom: %d | Ants: %d",
            App.Stats.Anomalies, App.Stats.WallRunes, App.Stats.WallStickers,
            App.Stats.Blooms, App.Stats.EscapedAnts
        )
    end
    if App.UI.QuestSummary then
        App.UI.QuestSummary.Text = "สรุปเควส: " .. App.ActiveQuestText
    end
    if App.UI.QuestBox then
        if #App.QuestEntries == 0 then
            App.UI.QuestBox.Text = "(ไม่มีเควส Beesmas ที่ค้าง — กด 'รับ+ส่งเควสทันที' หรือเช็ก NPC)"
        else
            local show = {}
            local lim = math.min(#App.QuestEntries, 8)
            for i = 1, lim do table.insert(show, App.QuestEntries[i]) end
            App.UI.QuestBox.Text = table.concat(show, "\n")
        end
    end
end

-- ============================================================
-- Cleanup Hook
-- ============================================================
genv.__BSS_BEESMAS2026_CLEANUP = function()
    App.Running = false
    Cfg.enabled = false
    Move.cancelActive()
    Move.restoreWalkSpeed()
    for _, c in ipairs(App.Connections) do
        pcall(function() c:Disconnect() end)
    end
    App.Connections = {}
    if App.Gui then
        pcall(function() App.Gui:Destroy() end)
        App.Gui = nil
    end
    genv.__BSS_BEESMAS2026_CLEANUP = nil
end

-- ============================================================
-- Main Startup & Priority Worker Loop
-- ============================================================
local okInit, errInit = pcall(function()
    local _, hum = getChar()
    if hum then App.OrigWalkSpeed = hum.WalkSpeed end
    UI.build()
    Quests.scanProgress()
    UI.refreshHome()
    setStatus("พร้อมใช้งาน v" .. App.Version .. " (" .. Cfg.moveMode .. ")")
end)

if not okInit then
    warn("[Beesmas2026Pack v2] Init failed: " .. tostring(errInit))
end

task.spawn(function()
    local lastToy, lastWall, lastQuest = 0, 0, 0
    while App.Running do
        local okLoop, errLoop = pcall(function()
            if not Cfg.enabled or App.PausedByUser then
                task.wait(1)
                return
            end

            -- 0. Highest priority: Active 2026-12-25 Anomalies (Sunflower / Bamboo / Rosebuds)
            if Anomalies.step() then
                UI.refreshHome()
                return
            end

            -- Pause gently if converting at hive (friendly with Atlas v1.3.0)
            if Cfg.pauseWhenConverting then
                local hPos = Remotes.getHiveSpawnPos()
                local _, _, r = getChar()
                if hPos and r and dist3(r.Position, hPos) < 12 and getBagPct() > 5 then
                    setStatus("รอแปลงน้ำผึ้งเสร็จ...")
                    task.wait(1.2)
                    return
                end
            end

            local now = os.clock()

            -- 1. Periodic Wall Runes + Hidden Wall Stickers + Escaped Ants
            if (now - lastWall) >= (tonumber(Cfg.wallScanInterval) or 20) then
                lastWall = now
                WallLoot.checkWallRunes()
                WallLoot.collectWallStickers()
                WallLoot.huntEscapedAnts()
            end

            -- 2. Periodic Beesmas Toys / 13 Gift Boxes / Dispensers
            if (now - lastToy) >= (tonumber(Cfg.toyScanInterval) or 25) then
                lastToy = now
                if Cfg.autoToys then Beesmas.collectAllToys(false) end
                if Cfg.autoGifts then Beesmas.openAllGiftBoxes() end
                if Cfg.autoDispensers then Beesmas.collectDispensers() end
            end

            -- 3. Snowflakes & Blooms nearby
            if Cfg.autoSnowflakes then Beesmas.collectSnowflakes(4) end
            if Cfg.autoBlooms then WallLoot.farmBlooms(false) end

            -- 4. Periodic Beesmas Quests Claim/Accept & Step
            if Cfg.autoQuests and (now - lastQuest) >= (tonumber(Cfg.questScanInterval) or 10) then
                lastQuest = now
                if Cfg.autoClaimAccept then Quests.ClaimAndAcceptAll() end
                local nextEntry = Quests.scanProgress()
                UI.refreshHome()
                if Cfg.autoFarmTasks and nextEntry then
                    -- In dual mode, yield generic pollen tasks only if there's nothing urgent? No — run targeted quest tasks!
                    Quests.stepTask(nextEntry)
                elseif Cfg.dualWithAtlas then
                    setStatus("คู่ Atlas: ว่างงาน (ปล่อย Atlas ฟาร์มหลัก)")
                else
                    setStatus("รอเควส/ของรอบถัดไป (" .. App.ActiveQuestText .. ")")
                end
            else
                UI.refreshHome()
            end
        end)
        if not okLoop then
            warn("[Beesmas2026Pack v2] Loop error: " .. tostring(errLoop))
        end
        task.wait(math.max(0.8, tonumber(Cfg.loopDelay) or 1.5))
    end
end)
