--[[
    Dual Launcher — กดทีเดียวเปิด 2 สคริปต์พร้อมกัน!
    1) Atlas v1.3.0 (ฟาร์มหลัก / Nectar / Planters / Combat)
    2) ผึ้งไทย Beesmas 2026 Pack v2.1 (Anomalies ทานตะวัน-ไผ่-กุหลาบ / รูน-สติกเกอร์ติดกำแพง / เควส-ของ Beesmas)
]]

local genv = (getgenv and getgenv()) or _G
genv.__BSS_DUAL_MODE = true

local StarterGui = game:GetService("StarterGui")
local function notify(title, text)
    pcall(function()
        StarterGui:SetCore("SendNotification", {
            Title = title,
            Text = text,
            Duration = 5,
        })
    end)
end

local function runRemote(label, urls)
    for _, url in ipairs(urls) do
        local okF, src = pcall(function()
            return game:HttpGet(url)
        end)
        if okF and type(src) == "string" and #src > 100 then
            local fn, errC = loadstring(src)
            if fn then
                local okR, errR = pcall(fn)
                if okR then
                    return true
                end
                warn("[DualLauncher] " .. label .. " runtime err: " .. tostring(errR))
                return false
            else
                warn("[DualLauncher] " .. label .. " compile err: " .. tostring(errC))
            end
        end
    end
    warn("[DualLauncher] " .. label .. " failed to download from all URLs")
    return false
end

notify("Dual Launcher", "กำลังเปิด 2 สคริปต์: Atlas v1.3.0 + Beesmas 2026 v2.1")

-- 1) Spawn Atlas v1.3.0 first (skip if already running)
if _G.loading then
    notify("Dual Launcher", "Atlas กำลังทำงานอยู่แล้ว — กำลังอัปเดต Beesmas 2026 v2.1")
else
    task.spawn(function()
        runRemote("Atlas v1.3.0", {
            "https://github.com/Chris12089/atlasbss/releases/download/v1.3.0/script.luau",
            "https://raw.githubusercontent.com/Chris12089/atlasbss/main/script.lua",
        })
    end)
end

-- 2) Wait 2.5s so Atlas UI initializes cleanly, then launch Beesmas 2026 Pack v2.1
task.spawn(function()
    if not _G.loading then
        task.wait(2.5)
    end
    local ok = runRemote("Beesmas 2026 v2.1", {
        "https://raw.githubusercontent.com/ccxok115-hash/bss-thai-inspector/main/beesmas2026.lua",
    })
    if ok then
        notify("Dual Launcher", "เปิดครบ 2 สคริปต์เรียบร้อย! (Atlas + Beesmas 26 v2.1)")
    end
end)
