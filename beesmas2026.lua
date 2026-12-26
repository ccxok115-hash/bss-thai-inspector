--[[
    ผึ้งไทย Beesmas 2026 Pack v1.0
    แพ็กตัวเสริมเควสคริสต์มาส & เก็บของ Beesmas 2026 (Standalone / ใช้คู่ Atlas v1.3.0 ได้)
    ระบบเดิน 3 โหมด: Safe (Pathfinding + ปืนใหญ่, ค่าเริ่มต้นปลอดภัย) / WalkSpeed / Tween
    รองรับ: มือถือ (Delta / Arceus / Codex) & PC · บันทึกการตั้งค่าอัตโนมัติในเครื่อง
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
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")
local UserInputService = game:GetService("UserInputService")
local CoreGui = game:GetService("CoreGui")

local LocalPlayer = Players.LocalPlayer

-- Module tables (keeps top-level locals tiny)
local App = {
    Version = "1.0",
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
    autoFeedTreats = false,
    maxTreatsPerQuest = 500,
    bestBlueField = "Pine Tree Forest",
    bestRedField = "Pepper Patch",
    bestWhiteField = "Coconut Field",
    moveMode = "Safe", -- "Safe" | "WalkSpeed" | "Tween"
    useCannon = true,
    walkSpeed = 56,
    tweenSpeed = 75,
    loopDelay = 2,
    toyScanInterval = 25,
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

local function copyToClipboard(text)
    if setclipboard then
        local ok = pcall(setclipboard, text)
        return ok
    elseif toclipboard then
        local ok = pcall(toclipboard, text)
        return ok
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

function Remotes.getEventsFolder()
    return ReplicatedStorage:FindFirstChild("Events")
end

function Remotes.fire(name, ...)
    local args = { ... }
    local evFolder = Remotes.getEventsFolder()
    if evFolder then
        local remote = evFolder:FindFirstChild(name)
        if remote then
            if remote:IsA("RemoteEvent") then
                local ok = pcall(function()
                    remote:FireServer(table.unpack(args))
                end)
                return ok
            elseif remote:IsA("RemoteFunction") then
                local ok, res = pcall(function()
                    return remote:InvokeServer(table.unpack(args))
                end)
                return ok, res
            end
        end
    end
    local okM, evMod = pcall(function()
        return require(ReplicatedStorage.Events)
    end)
    if okM and evMod and type(evMod.ClientCall) == "function" then
        local ok, res = pcall(function()
            return evMod.ClientCall(name, table.unpack(args))
        end)
        return ok, res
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
    local ok = pcall(function()
        local act = ReplicatedStorage.Activatables:FindFirstChild(kind)
        if not act then return end
        local mod = require(act)
        if type(mod.ButtonEffect) == "function" then
            mod.ButtonEffect(LocalPlayer, obj)
        end
    end)
    return ok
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
            pcall(function()
                hum.WalkSpeed = App.OrigWalkSpeed
            end)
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
    else
        if App.OrigWalkSpeed and hum.WalkSpeed ~= App.OrigWalkSpeed and Cfg.moveMode ~= "WalkSpeed" then
            pcall(function()
                hum.WalkSpeed = App.OrigWalkSpeed
            end)
        end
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

    -- Walk onto cannon platform
    Move.pathWalk(bestCannon.Pos, 9, 10)
    local _, h2, r2 = getChar()
    if not h2 or not r2 then return false end
    if hDist(r2.Position, bestCannon.Pos) > 15 then return false end

    local _, color = Remotes.buttonText("Toys", bestCannon.Obj)
    if color == "Red" then return false end
    Remotes.fire("ToyEvent", bestCannon.Name)
    task.wait(0.25)
    -- Double jump to open glider slightly toward target if airborne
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
            local wpEnd = math.min(deadline, os.clock() + 2.8)
            while os.clock() < wpEnd do
                if not App.Running or not Cfg.enabled or App.PausedByUser then return false end
                local _, h2, r2 = getChar()
                if not h2 or not r2 then return false end
                if dist3(r2.Position, targetPos) <= stopDist then return true end
                if dist3(r2.Position, wp.Position) <= 5.5 then break end
                if os.clock() - stuckT > 0.75 then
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

    -- Short direct fallback if close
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
    local conn
    conn = tween.Completed:Connect(function()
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
            if r2 then
                r2.AssemblyLinearVelocity = Vector3.zero
            end
        end)
        task.wait(0.05)
    end
    if conn then conn:Disconnect() end
    App.ActiveTween = nil
    pcall(function()
        local _, _, r3 = getChar()
        if r3 then r3.AssemblyLinearVelocity = Vector3.zero end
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
    setStatus("ฟาร์มเควสที่ " .. fieldName)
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
-- Beesmas Module (Toys, 13 Gift Boxes, Snowflakes, Dispensers)
-- ============================================================
local Beesmas = {
    LastToyScan = 0,
}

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
    if txt and col ~= "Red" then
        return true
    end
    if txt == nil then
        -- Fallback when activatable module isn't readable: rely on ToyTimes above
        return data ~= nil
    end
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
        local children = folder:GetChildren()
        for _, obj in ipairs(children) do
            if count >= maxCount or not App.Running or not Cfg.enabled or App.PausedByUser then
                break
            end
            local part = nil
            if obj:IsA("BasePart") then
                part = obj
            elseif obj:IsA("Model") then
                part = obj.PrimaryPart or obj:FindFirstChildWhichIsA("BasePart")
            end
            if part then
                local _, _, root = getChar()
                if root and dist3(root.Position, part.Position) <= (tonumber(Cfg.snowScanRange) or 180) then
                    setStatus("กำลังเก็บ Snowflake...")
                    local target = Vector3.new(part.Position.X, math.max(part.Position.Y - 2, part.Position.Y), part.Position.Z)
                    local ok = Move.GoTo(target, 6, true)
                    if ok then
                        count = count + 1
                        App.Stats.Snowflakes = App.Stats.Snowflakes + 1
                        task.wait(0.25)
                    end
                end
            end
        end
    end
    return count
end

function Beesmas.useToyAndLoot(toyName, toyObj, lootSec, isSnow)
    local plat = toyObj:FindFirstChild("Platform") or toyObj:FindFirstChildWhichIsA("BasePart")
    if not plat or not plat:IsA("BasePart") then return false end
    setStatus("กำลังไปเก็บ: " .. toyName)
    if not Move.GoTo(plat.Position, 8, false) then return false end
    Remotes.fire("ToyEvent", toyName)
    task.wait(0.3)
    Remotes.buttonEffect("Toys", toyObj)
    task.wait(0.5)
    if isSnow then
        Beesmas.collectSnowflakes(10)
        Farm.sweepTokens(plat.Position, 30, math.min(6, lootSec or 6))
    elseif (lootSec or 0) > 0 then
        Farm.sweepTokens(plat.Position, 26, lootSec)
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
-- Quests Module (Accept, Claim, Track, Auto-Run Beesmas 2026)
-- ============================================================
local Quests = {
    LastScan = 0,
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
    if npcName then
        return folder:FindFirstChild(npcName)
    end
    return nil
end

function Quests.talkToNpc(npcModel)
    if not npcModel then return false end
    local plat = npcModel:FindFirstChild("Platform") or npcModel:FindFirstChildWhichIsA("BasePart")
    if not plat or not plat:IsA("BasePart") then return false end
    if Move.GoTo(plat.Position, 9, false) then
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
    -- Also probe explicit known quest names
    if qMod and type(qMod.Get) == "function" then
        for _, n in ipairs(BEESMAS_NPCS) do
            if n.Quest and not seen[n.Quest] then
                local ok, qDef = pcall(function() return qMod:Get(n.Quest) end)
                if ok and type(qDef) == "table" then
                    out[n.Quest] = qDef
                end
            end
        end
        for idx = 1, 20 do
            local qn = "BeeBear26_" .. tostring(idx)
            if not seen[qn] then
                local ok, qDef = pcall(function() return qMod:Get(qn) end)
                if ok and type(qDef) == "table" then
                    out[qn] = qDef
                end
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
    local cap = math.min(needed, tonumber(Cfg.maxTreatsPerQuest) or 500, avail)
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
    setStatus("ป้อน Treat " .. tostring(cap) .. " อันให้ผึ้ง...")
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
    local activeSet = {}
    local completedSet = {}

    if type(data.Quests.Completed) == "table" then
        for _, qn in ipairs(data.Quests.Completed) do
            completedSet[qn] = true
        end
    end

    -- 1. Check active Beesmas quests for completion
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
                    setStatus("กำลังส่งเควส: " .. tostring(qDef.DisplayName or qName))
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

    -- 2. Accept any available Beesmas quests not yet active or completed
    for qName, qDef in pairs(defs) do
        if not App.Running or not Cfg.enabled then break end
        if not activeSet[qName] and not completedSet[qName] and Quests.isNpcEnabled(qDef.NPC, qName) then
            local okReq = true
            if type(qMod.CheckRequirements) == "function" and qDef.Requirements then
                local okR, resR = pcall(function() return qMod:CheckRequirements(qName, data) end)
                if okR then okReq = (resR == true) else okReq = false end
            end
            if okReq then
                setStatus("กำลังรับเควสใหม่: " .. tostring(qDef.DisplayName or qName))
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
            local okP, prog = pcall(function()
                return qMod:GetProgression(tasks, data, aq.StartValues, qName)
            end)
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
                                if ti.Zone then
                                    field = ti.Zone
                                elseif ti.Color == "Blue" then
                                    field = Cfg.bestBlueField
                                elseif ti.Color == "Red" then
                                    field = Cfg.bestRedField
                                elseif ti.Color == "White" then
                                    field = Cfg.bestWhiteField
                                else
                                    field = Cfg.bestBlueField
                                end
                                detail = tType .. " @ " .. tostring(field)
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
        App.ActiveQuestText = "ไม่มีเควส Beesmas ที่ค้างอยู่"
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
    elseif tType == "Defeat Monsters" and entry.Field then
        setStatus("ไปตีมอนเควสที่ " .. entry.Field)
        return Farm.farmInField(entry.Field, 10, false)
    elseif tType == "Collect Items" and ti.Item == "Snowflake" then
        return Beesmas.collectSnowflakes(10) > 0
    elseif tType == "Feed Treats" then
        local amt = tonumber(ti.Amount) or 100
        return Quests.feedTreats(amt)
    elseif tType == "Use Items" and ti.Item == "Treat" then
        local amt = tonumber(ti.Amount) or 100
        return Quests.feedTreats(amt)
    end
    return false
end

function Quests.buildReport()
    local lines = {
        "=== รายงาน Beesmas 2026 Pack v" .. App.Version .. " ===",
        "โหมดการเดิน: " .. Cfg.moveMode .. " | ปืนใหญ่: " .. tostring(Cfg.useCannon),
        string.format("ส่งเควส: %d | รับเควส: %d | Toys: %d | Gifts: %d | Snowflakes: %d",
            App.Stats.QuestsClaimed, App.Stats.QuestsAccepted, App.Stats.ToysCollected, App.Stats.GiftsOpened, App.Stats.Snowflakes),
        "",
        "--- รายการเควส Beesmas ที่เหลือ ---",
    }
    if #App.QuestEntries == 0 then
        table.insert(lines, "(ไม่มีเควสค้าง / ลองกดรับเควสใหม่)")
    else
        for _, l in ipairs(App.QuestEntries) do
            table.insert(lines, l)
        end
    end
    return table.concat(lines, "\n")
end

-- ============================================================
-- UI Module (Atlas v1.0 Dark Theme, Full Thai, 5 Tabs)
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
    b.TextSize = 12
    b.Font = Enum.Font.GothamBold
    b.Text = txt
    b.AutoButtonColor = true
    b.Parent = parent
    makeCorner(b, 6)
    b.MouseButton1Click:Connect(function()
        pcall(onClick)
    end)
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
    pill.Size = UDim2.new(0, 118, 0, 32)
    pill.Position = UDim2.new(0, 14, 0, 120)
    pill.BackgroundColor3 = C.Header
    pill.TextColor3 = C.Text
    pill.TextSize = 11
    pill.Font = Enum.Font.GothamBold
    pill.Text = "🎄 Beesmas 26"
    pill.Parent = sg
    makeCorner(pill, 16)
    makeStroke(pill, C.Accent)
    makeDraggable(pill, pill)

    -- Main window
    local win = Instance.new("Frame")
    win.Size = UDim2.new(0, 355, 0, 380)
    win.Position = UDim2.new(0.5, -177, 0.5, -190)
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

    pill.MouseButton1Click:Connect(function()
        win.Visible = not win.Visible
    end)
    hideBtn.MouseButton1Click:Connect(function()
        win.Visible = false
    end)

    -- Tab bar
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
        { Key = "quests", Label = "เควส" },
        { Key = "loot", Label = "เก็บของ" },
        { Key = "move", Label = "การเดิน" },
        { Key = "cfg", Label = "ตั้งค่า" },
    }
    local pages = {}
    local tabBtns = {}

    local function selectTab(k)
        for key, pg in pairs(pages) do
            pg.Visible = (key == k)
        end
        for key, bt in pairs(tabBtns) do
            bt.BackgroundColor3 = (key == k) and C.Accent or Color3.fromRGB(40, 44, 52)
        end
    end

    for _, td in ipairs(tabDefs) do
        local bt = Instance.new("TextButton")
        bt.Size = UDim2.new(0.19, 0, 0, 24)
        bt.Text = td.Label
        bt.TextColor3 = C.Text
        bt.TextSize = 10
        bt.Font = Enum.Font.GothamBold
        bt.Parent = tabBar
        makeCorner(bt, 5)
        tabBtns[td.Key] = bt
        pages[td.Key] = makeScrollPage(body)
        bt.MouseButton1Click:Connect(function()
            selectTab(td.Key)
        end)
    end

    -- TAB 1: หน้าหลัก
    local pHome = pages.home
    App.UI.StatusLabel = makeLabel(pHome, "สถานะ: " .. App.Status, 12, C.Green, true)
    App.UI.ModeLabel = makeLabel(pHome, "โหมดเดิน: " .. Cfg.moveMode, 11, C.Amber, true)
    App.UI.StatsLabel = makeLabel(pHome, "ส่งเควส: 0 | รับเควส: 0 | Toys: 0 | Gifts: 0 | Snow: 0", 11, C.Muted, false)

    makeToggle(pHome, "เปิดทำงานอัตโนมัติ (Master)", function() return Cfg.enabled end, function(v)
        Cfg.enabled = v
        if not v then
            Move.cancelActive()
            Move.restoreWalkSpeed()
            setStatus("หยุดทำงานชั่วคราว")
        else
            setStatus("เปิดทำงานแล้ว")
        end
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
    makeButton(pHome, "📋 คัดลอกรายงานเควส Beesmas", Color3.fromRGB(59, 68, 84), function()
        Quests.scanProgress()
        local ok = copyToClipboard(Quests.buildReport())
        setStatus(ok and "คัดลอกรายงานเควสเรียบร้อย!" or "อุปกรณ์ไม่รองรับ clipboard")
    end)
    makeButton(pHome, "⛔ ปิดสคริปต์ทั้งหมด", C.Red, function()
        if genv.__BSS_BEESMAS2026_CLEANUP then
            genv.__BSS_BEESMAS2026_CLEANUP()
        end
    end)

    -- TAB 2: เควส
    local pQ = pages.quests
    makeToggle(pQ, "ทำเควส Beesmas อัตโนมัติ", function() return Cfg.autoQuests end, function(v) Cfg.autoQuests = v end)
    makeToggle(pQ, "รับ & ส่งเควสอัตโนมัติ", function() return Cfg.autoClaimAccept end, function(v) Cfg.autoClaimAccept = v end)
    makeToggle(pQ, "ฟาร์มข้อ Pollen/Goo/Mob/Snowflake", function() return Cfg.autoFarmTasks end, function(v) Cfg.autoFarmTasks = v end)
    makeToggle(pQ, "ป้อน Treat อัตโนมัติ (เมื่อมีเควส Feed)", function() return Cfg.autoFeedTreats end, function(v) Cfg.autoFeedTreats = v end)
    makeStepper(pQ, "จำกัดป้อน Treat ต่อครั้ง", function() return Cfg.maxTreatsPerQuest end, function(v) Cfg.maxTreatsPerQuest = v end, 100, 100, 5000)

    App.UI.QuestSummary = makeLabel(pQ, "สรุปเควส: กำลังสแกน...", 11, C.Amber, true)
    App.UI.QuestBox = makeLabel(pQ, "-", 10, C.Muted, false)
    App.UI.QuestBox.Size = UDim2.new(1, 0, 0, 110)
    App.UI.QuestBox.TextYAlignment = Enum.TextYAlignment.Top

    makeLabel(pQ, "เลือก NPC เควสคริสต์มาส:", 11, C.Text, true)
    for _, n in ipairs(BEESMAS_NPCS) do
        local key = n.Key
        makeToggle(pQ, n.Label, function() return Cfg.npcs[key] end, function(v) Cfg.npcs[key] = v end)
    end

    -- TAB 3: เก็บของ
    local pL = pages.loot
    makeToggle(pL, "เก็บของ Beesmas อัตโนมัติ (Toys)", function() return Cfg.autoToys end, function(v) Cfg.autoToys = v end)
    makeToggle(pL, "เปิดกล่อง Gift Box อัตโนมัติ (13 กล่อง)", function() return Cfg.autoGifts end, function(v) Cfg.autoGifts = v end)
    makeToggle(pL, "เก็บ Snowflake อัตโนมัติ", function() return Cfg.autoSnowflakes end, function(v) Cfg.autoSnowflakes = v end)
    makeToggle(pL, "เก็บ Dispenser เสริม (Glue/Clock/Pass)", function() return Cfg.autoDispensers end, function(v) Cfg.autoDispensers = v end)

    makeLabel(pL, "ของ Beesmas (เลือกเปิด/ปิดแยกได้):", 11, C.Text, true)
    for _, t in ipairs(BEESMAS_TOYS) do
        local tName = t.Name
        makeToggle(pL, t.Label, function() return Cfg.toys[tName] end, function(v) Cfg.toys[tName] = v end)
    end

    makeLabel(pL, "ตู้ Dispenser เสริม:", 11, C.Text, true)
    for _, d in ipairs(DISPENSERS) do
        local dName = d.Name
        makeToggle(pL, d.Label, function() return Cfg.dispensers[dName] end, function(v) Cfg.dispensers[dName] = v end)
    end

    -- TAB 4: การเดิน
    local pM = pages.move
    makeLabel(pM, "⚠ WalkSpeed / Tween มีความเสี่ยงถูกตรวจจับ — ค่าเริ่มต้นตั้งเป็น Safe ให้แล้ว", 10, C.Amber, true)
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

    -- TAB 5: ตั้งค่า
    local pC = pages.cfg
    makeToggle(pC, "พักเมื่อใช้คู่ Atlas/กำลังแปลงน้ำผึ้ง", function() return Cfg.pauseWhenConverting end, function(v) Cfg.pauseWhenConverting = v end)
    makeToggle(pC, "วางสปริงเกอร์ตอนฟาร์มเควส", function() return Cfg.autoSprinkler end, function(v) Cfg.autoSprinkler = v end)
    makeToggle(pC, "กลับรังแปลงเมื่อกระเป๋าเต็ม", function() return Cfg.autoConvert end, function(v) Cfg.autoConvert = v end)
    makeToggle(pC, "ใช้ Gumdrops ช่วยเควส Goo", function() return Cfg.useGumdrops end, function(v) Cfg.useGumdrops = v end)
    makeStepper(pC, "กลับรังเมื่อกระเป๋า (%)", function() return Cfg.convertAt end, function(v) Cfg.convertAt = v end, 5, 50, 100)
    makeStepper(pC, "รอบเช็ก Toys (วินาที)", function() return Cfg.toyScanInterval end, function(v) Cfg.toyScanInterval = v end, 10, 15, 180)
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
            "ส่งเควส: %d | รับใหม่: %d | Toys: %d | Gifts: %d | Snow: %d",
            App.Stats.QuestsClaimed,
            App.Stats.QuestsAccepted,
            App.Stats.ToysCollected,
            App.Stats.GiftsOpened,
            App.Stats.Snowflakes
        )
    end
    if App.UI.QuestSummary then
        App.UI.QuestSummary.Text = "สรุปเควส: " .. App.ActiveQuestText
    end
    if App.UI.QuestBox then
        if #App.QuestEntries == 0 then
            App.UI.QuestBox.Text = "(ไม่พบเควส Beesmas ที่ค้าง — กด 'รับ+ส่งเควสทันที' หรือเช็ก NPC ในรายการด้านล่าง)"
        else
            local show = {}
            local lim = math.min(#App.QuestEntries, 8)
            for i = 1, lim do
                table.insert(show, App.QuestEntries[i])
            end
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
-- Main Startup & Worker Loop
-- ============================================================
local okInit, errInit = pcall(function()
    local _, hum = getChar()
    if hum then App.OrigWalkSpeed = hum.WalkSpeed end
    UI.build()
    Quests.scanProgress()
    UI.refreshHome()
    setStatus("พร้อมใช้งาน (" .. Cfg.moveMode .. ")")
end)

if not okInit then
    warn("[Beesmas2026Pack] Init failed: " .. tostring(errInit))
end

task.spawn(function()
    local lastToy = 0
    local lastQuest = 0
    while App.Running do
        local okLoop, errLoop = pcall(function()
            if not Cfg.enabled or App.PausedByUser then
                task.wait(1)
                return
            end

            local now = os.clock()

            -- Check pause if already converting at hive (friendly with Atlas v1.3.0)
            if Cfg.pauseWhenConverting then
                local hPos = Remotes.getHiveSpawnPos()
                local _, _, r = getChar()
                if hPos and r and dist3(r.Position, hPos) < 12 and getBagPct() > 5 then
                    setStatus("รอแปลงน้ำผึ้งเสร็จ...")
                    task.wait(1.5)
                    return
                end
            end

            -- 1. Periodic Beesmas Toys / Gift Boxes / Dispensers
            if (now - lastToy) >= (tonumber(Cfg.toyScanInterval) or 25) then
                lastToy = now
                if Cfg.autoToys then
                    Beesmas.collectAllToys(false)
                end
                if Cfg.autoGifts then
                    Beesmas.openAllGiftBoxes()
                end
                if Cfg.autoDispensers then
                    Beesmas.collectDispensers()
                end
            end

            -- 2. Periodic Snowflakes
            if Cfg.autoSnowflakes then
                Beesmas.collectSnowflakes(4)
            end

            -- 3. Periodic Beesmas Quests claim/accept & execute
            if Cfg.autoQuests and (now - lastQuest) >= (tonumber(Cfg.questScanInterval) or 10) then
                lastQuest = now
                if Cfg.autoClaimAccept then
                    Quests.ClaimAndAcceptAll()
                end
                local nextEntry = Quests.scanProgress()
                UI.refreshHome()
                if Cfg.autoFarmTasks and nextEntry then
                    Quests.stepTask(nextEntry)
                else
                    setStatus("รอเควส/ของรอบถัดไป (" .. App.ActiveQuestText .. ")")
                end
            else
                UI.refreshHome()
            end
        end)
        if not okLoop then
            warn("[Beesmas2026Pack] Loop error: " .. tostring(errLoop))
        end
        task.wait(math.max(1, tonumber(Cfg.loopDelay) or 2))
    end
end)
