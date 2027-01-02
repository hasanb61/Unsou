local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local VIM = game:GetService("VirtualInputManager")
local VirtualUser = game:GetService("VirtualUser")
local RunService = game:GetService("RunService")
local TeleportService = game:GetService("TeleportService")
local HttpService = game:GetService("HttpService")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer

-- true: Undyne/Outertale/Hyperdust/FS Emerald bitince safe noktaya gitme, odada kal
local SKIP_SAFE_ON_WALK = true

local function tween(obj, props, duration)
    TweenService:Create(
        obj,
        TweenInfo.new(duration or 0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
        props
    ):Play()
end

--==================================================
-- PAPYRUS SILME (Workspace.Portals icindeki)
-- Script ilk calistirildiginda BIR KERE calisir
--==================================================

task.spawn(function()
    local ok, err = pcall(function()
        local portals = workspace:WaitForChild("Portals", 10)

        if portals then
            for _, child in ipairs(portals:GetChildren()) do
                if child.Name == "Papyrus" then
                    child:Destroy()
                end
            end
        end
    end)

    if not ok then
        warn("[Papyrus silme] " .. tostring(err))
    end
end)

--==================================================
-- PORTALS
--==================================================

local undynePortal = CFrame.new(-2425.594482421875, 533.9141235351562, -588.2127685546875)
local outertalePortal = CFrame.new(-2383.7333984375, 533.9141235351562, -578.871337890625)
local hyperdustPortal = CFrame.new(-2403.167236328125, 533.9141235351562, -572.8255004882812)
local bobPortal = CFrame.new(-8357.2255859375, 1256.5865478515625, -860.2608642578125)
local offHeadPortal = CFrame.new(-2443.704345703125, 533.9141235351562, -443.5326843261719)
local fsEmeraldPortal = CFrame.new(-2386.22806640625, 533.9140625, -744.7925415039062)

local susportalPortal = CFrame.new(
    -427.47149658203125, 63.88474655151367, -1284.06689453125,
    -0.97381407, 2.72724563e-08, 0.227345869,
    4.99589348e-08, 1, 9.40340641e-08,
    -0.227345869, 1.02929654e-07, -0.97381407
)

local safePosition = CFrame.new(-1053.02294921875, 900.66650390625, -1764.2423095703125)
local watercoolerSafePosition = CFrame.new(2845.40, 548.79, -408.05)
local xpCapsuleNpcPosition = CFrame.new(-2473.444091796875, 763.4141235351562, -587.9708251953125)
local watercoolerBossPosition = CFrame.new(-2007.04, 113.05, 169.73)

--==================================================
-- ESKI GUI'LERI TEMIZLE
--==================================================

pcall(function()
    for _, guiName in ipairs({
        "BossFarmUltimateGui",
        "EliteBossHub",
        "BossFarmGui"
    }) do
        local gui1 = player.PlayerGui:FindFirstChild(guiName)
        if gui1 then
            gui1:Destroy()
        end

        local gui2 = game.CoreGui:FindFirstChild(guiName)
        if gui2 then
            gui2:Destroy()
        end
    end
end)

--==================================================
-- FARM CONFIG
-- prefixMatch = true: model adi bossName ile BASLIYORSA eslesir
-- fsCombat = true: FS Emerald'a ozel savas dongusu
--==================================================

local farmConfigs = {
    Undyne = {
        displayName = "UNDYNE ULTRA",
        bossName = "UndyneULTRA",
        portal = undynePortal,
        special = true,
        heal = false,
        walk = true
    },

    Outertale = {
        displayName = "OUTERTALE SANS",
        bossName = "OuterSans",
        portal = outertalePortal,
        special = true,
        heal = false,
        walk = true
    },

    Hyperdust = {
        displayName = "HYPER DUST",
        bossName = "HyperDT Sans",
        portal = hyperdustPortal,
        special = true,
        heal = false,
        walk = true
    },

    FSEmerald = {
        displayName = "FS EMERALD PAPYRUS",
        bossName = "FS Emerald Papyr",
        prefixMatch = true,
        portal = fsEmeraldPortal,
        special = true,
        heal = false,
        walk = true,
        fsCombat = true
    },

    Bob = {
        displayName = "BOB",
        bossName = "Bob",
        portal = bobPortal,
        special = true,
        heal = false
    },

    OffHead = {
        displayName = "OFF HEAD",
        bossName = "OOF Head",
        portal = offHeadPortal,
        special = true,
        offHeadDeathBySlot = true,
        heal = false
    },

    Susportal = {
        displayName = "SUSPORTAL",
        bossName = "Imposter",
        portal = susportalPortal,
        special = true,
        heal = true
    },

    Watercooler = {
        displayName = "WATERCOOLER",
        bossName = "Watercooler",
        otherWorld = true,
        bossPosition = watercoolerBossPosition,
        heal = false
    }
}

--==================================================
-- STATE
--==================================================

local activeFarm = nil
local autoLevel = false
local farmNeedsTeleport = true
local watercoolerNeedsReentry = false

local activeTouchCount = 0
local userTouchingScreen = false

local totalKills = 0

local kills = {
    Undyne = 0,
    Outertale = 0,
    Hyperdust = 0,
    FSEmerald = 0,
    Bob = 0,
    OffHead = 0,
    Susportal = 0,
    Watercooler = 0
}

local farmStartTime = nil
local totalFarmTime = 0
local statusLabel = nil
local otherWorldStatusLabel = nil
local currentStatus = "Idle"
local heldMousePosition = nil
local releaseHeldMouse
local getWatercoolerAimPosition

local function setStatus(message)
    currentStatus = message

    if statusLabel then
        statusLabel.Text = currentStatus
    end

    if otherWorldStatusLabel then
        otherWorldStatusLabel.Text = currentStatus
    end
end

--==================================================
-- LOG + RESET ISTATISTIGI
--==================================================

local Log = {lines = {}, history = {}, bosses = {}, kills = 0, deaths = 0, capsules = 0,
    mark = 0, paused = 0, startedAt = nil, full = false, dirty = true,
    order = {"Susportal", "Undyne Ultra", "Off Head", "Bob", "Hyperdust", "Outertale", "Rush"}}

do
    local function stat(name)
        local stats = player:FindFirstChild("leaderstats")
        local value = stats and stats:FindFirstChild(name)
        return value and tonumber(value.Value) or 0
    end
    Log.stat = stat

    function Log.duration(seconds)
        seconds = math.floor(seconds)
        if seconds >= 3600 then
            return string.format("%d sa %d dk", seconds // 3600, (seconds % 3600) // 60)
        elseif seconds < 60 then
            return seconds .. " sn"
        end
        return string.format("%d dk %d sn", seconds // 60, seconds % 60)
    end

    function Log.elapsed()
        return Log.startedAt and (os.clock() - Log.startedAt) or Log.paused
    end

    function Log.add(text, color)
        if color then
            text = '<font color="' .. color .. '">' .. text .. '</font>'
        end
        table.insert(Log.lines, 1, '<font color="#6b708a">' .. os.date("%H:%M:%S") .. '</font>  ' .. text)
        Log.lines[151] = nil
        Log.dirty = true
    end

    function Log.slot(n, note)
        local character = player.Character
        local tool = character and character:FindFirstChildOfClass("Tool")
        Log.add(n .. ((n == 2 or n == 7) and "'ye bastı" or "'e bastı") .. (tool and " (" .. tool.Name .. ")" or "") .. (note or ""), "#8b90ac")
    end

    function Log.kill(name, seconds)
        Log.add("✔ " .. name .. " öldü" .. (seconds and string.format(" (%d sn)", math.floor(seconds)) or ""), "#34d399")
        if not Log.startedAt then return end
        Log.kills += 1
        local key = string.sub(name, 1, 5) == "Rush " and "Rush" or name
        local entry = Log.bosses[key] or {n = 0, fight = 0, total = 0}
        local now = Log.elapsed()
        entry.n += 1
        entry.fight += seconds or 0
        entry.total += math.max(0, now - Log.mark) -- yol + bekleme + fight
        Log.mark = now
        Log.bosses[key] = entry
    end

    function Log.capsule(before, after)
        Log.add("🧪 XP Capsule L kırdı: LV " .. before .. " → " .. after, "#22d3ee")
        if Log.startedAt then
            Log.capsules += 1
            Log.mark = Log.elapsed()
        end
    end

    function Log.bossLine(key)
        local entry = Log.bosses[key]
        if not entry or entry.n == 0 then return nil end
        return string.format("%s  ×%d  •  fight ort. %d sn  •  toplam %s",
            key, entry.n, math.floor(entry.fight / entry.n + 0.5), Log.duration(entry.total))
    end

    local lastReset = nil
    local previous = nil -- son TAM turun suresi
    local best = nil -- en hizli TAM tur
    local cycle = nil -- yarida kalan tur

    function Log.best() return best end
    function Log.previous() return previous end

    local function clearTour()
        Log.bosses, Log.kills, Log.deaths, Log.capsules, Log.mark = {}, 0, 0, 0, 0
    end

    local function useCycle()
        Log.bosses = cycle.bosses or {}
        Log.kills = cycle.kills or 0
        Log.deaths = cycle.deaths or 0
        Log.capsules = cycle.capsules or 0
        Log.mark = cycle.mark or cycle.elapsed or 0
        Log.paused = cycle.elapsed or 0
        Log.full = cycle.full
    end

    -- istatistik dosyada durur, script yeniden calisinca geri gelir
    local FILE = "EliteHub_stats_" .. player.Name .. ".json"

    pcall(function()
        if isfile(FILE) then
            local data = game:GetService("HttpService"):JSONDecode(readfile(FILE))
            Log.history = data.history or {}
            previous = data.previous
            best = data.best or data.previous
            cycle = data.cycle
            if cycle then useCycle() end
        end
    end)

    local function save()
        local ok, err = pcall(function()
            if Log.startedAt then
                cycle = {reset = lastReset, elapsed = Log.elapsed(), full = Log.full, kills = Log.kills,
                    deaths = Log.deaths, capsules = Log.capsules, bosses = Log.bosses, mark = Log.mark}
            end
            writefile(FILE, game:GetService("HttpService"):JSONEncode({history = Log.history, previous = previous, best = best, cycle = cycle}))
        end)
        if not ok then
            warn("[Log kayit] " .. tostring(err))
        end
    end

    function Log.cycleStart()
        lastReset = stat("Reset")
        if cycle and cycle.reset == lastReset then
            useCycle()
            Log.startedAt = os.clock() - Log.paused
        else
            clearTour()
            Log.startedAt = os.clock()
            Log.full = stat("LV") < 305 -- ortadan baslayan tur "yarim" sayilir
        end
        Log.add("▶ Auto Reset açıldı (LV " .. stat("LV") .. ")", "#8b5cf6")
    end

    function Log.cycleStop()
        if Log.startedAt then
            save()
            Log.paused = Log.elapsed()
            Log.startedAt = nil
            Log.add("⏸ Auto Reset kapandı", "#8b5cf6")
        end
    end

    local function finishCycle(resetNumber)
        local seconds = Log.elapsed()
        local line = "Reset " .. resetNumber .. ": " .. Log.duration(seconds) .. ", " .. Log.kills .. " boss, " .. Log.deaths .. " ölüm"
        if not Log.full then
            line ..= " (yarım tur)"
        else
            if previous then
                local diff = seconds - previous
                line ..= ", öncekinden " .. Log.duration(math.abs(diff)) .. (diff < 0 and " hızlı" or " yavaş")
            end
            previous = seconds
            if not best or seconds < best then best = seconds end
        end
        table.insert(Log.history, 1, line)
        Log.history[51] = nil
        Log.add("━━━━━━━━━━━━━━━━", "#fbbf24")
        for i = #Log.order, 1, -1 do
            local bossText = Log.bossLine(Log.order[i])
            if bossText then Log.add("   " .. bossText, "#fbbf24") end
        end
        Log.add("🏆 RESET ATILDI! " .. line, "#fbbf24")
        clearTour()
        Log.startedAt, Log.full = os.clock(), true
        lastReset = resetNumber
        save()
    end

    task.spawn(function()
        local ticks = 0
        while true do
            task.wait(1)
            if Log.startedAt then
                local now = stat("Reset")
                if lastReset and now > lastReset then
                    finishCycle(now)
                end
                lastReset = now
                ticks += 1
                if ticks % 5 == 0 then
                    save()
                end
            end
        end
    end)

    -- olum sayaci (reset atilinca olan yeniden dogma sayilmaz)
    local function watch(character)
        local humanoid = character:WaitForChild("Humanoid", 15)
        if not humanoid then return end
        humanoid.Died:Connect(function()
            if not Log.startedAt then return end
            local before = stat("Reset")
            task.wait(2)
            if Log.startedAt and stat("Reset") == before and stat("LV") > 1 then
                Log.deaths += 1
                Log.add("💀 Öldün", "#ff6b6b")
            end
        end)
    end
    pcall(function()
        player.CharacterAdded:Connect(watch)
        if player.Character then task.spawn(watch, player.Character) end
    end)
end

local function pauseFarmTimer()
    if activeFarm and farmStartTime then
        totalFarmTime += tick() - farmStartTime
        farmStartTime = nil
    end
end

local function resumeFarmTimer()
    if activeFarm and not farmStartTime then
        farmStartTime = tick()
    end
end

--==================================================
-- ANTI AFK
--==================================================

player.Idled:Connect(function()
    local camera = workspace.CurrentCamera

    if not camera then
        return
    end

    local succeeded, err = pcall(function()
        VirtualUser:Button2Down(Vector2.new(0, 0), camera.CFrame)
        task.wait(1)
        VirtualUser:Button2Up(Vector2.new(0, 0), camera.CFrame)
    end)

    if not succeeded then
        warn("Anti-AFK input failed: " .. tostring(err))
    end
end)

--==================================================
-- TUS VE MOUSE FONKSIYONLARI
--==================================================

local function pressKey(key)
    pcall(function()
        VIM:SendKeyEvent(true, key, false, game)
        task.wait(0.05)
        VIM:SendKeyEvent(false, key, false, game)
    end)
end

local function holdCenterMouse()
    if heldMousePosition then
        return true
    end

    if userTouchingScreen then
        return false
    end

    local camera = workspace.CurrentCamera

    if not camera then
        return false
    end

    local viewport = camera.ViewportSize
    local position = Vector2.new(viewport.X / 2, viewport.Y / 2)

    local succeeded, err = pcall(function()
        VIM:SendMouseButtonEvent(position.X, position.Y, 0, true, game, 1)
    end)

    if not succeeded then
        warn("Could not hold center mouse button: " .. tostring(err))
        return false
    end

    heldMousePosition = position
    return true
end

releaseHeldMouse = function()
    if not heldMousePosition then
        return true
    end

    local position = heldMousePosition
    local succeeded, err = pcall(function()
        VIM:SendMouseButtonEvent(position.X, position.Y, 0, false, game, 1)
    end)

    if not succeeded then
        warn("Could not release held mouse button: " .. tostring(err))
        return false
    end

    heldMousePosition = nil
    return true
end

local function restoreHeldMouse()
    if heldMousePosition then
        local position = heldMousePosition

        pcall(function()
            VIM:SendMouseButtonEvent(position.X, position.Y, 0, true, game, 1)
        end)
    end
end

local function releaseHeldInputs()
    return releaseHeldMouse()
end

-- elde hangi slot var
local function heldSlot()
    local c = player.Character
    local t = c and c:FindFirstChildOfClass("Tool")
    local h = t and t:FindFirstChild("Hotbar")
    return h and tonumber(h.Value)
end

local function equipSword()
    -- zaten 1 eldeyse basma (ikinci basis silahi birakiyor)
    if heldSlot() == 1 then
        return
    end

    pressKey(Enum.KeyCode.One)
end

--==================================================
-- OZEL YETENEK (5 TUSU)
--==================================================

local function useSpecialAbility()
    pcall(function()
        VIM:SendKeyEvent(true, Enum.KeyCode.Five, false, game)
        task.wait(0.05)
        VIM:SendKeyEvent(false, Enum.KeyCode.Five, false, game)

        task.wait(0.2)

        local viewportSize = workspace.CurrentCamera.ViewportSize
        local clickX = viewportSize.X / 2
        local clickY = viewportSize.Y / 2

        VIM:SendMouseButtonEvent(clickX, clickY, 0, true, game, 1)
        task.wait(0.05)
        VIM:SendMouseButtonEvent(clickX, clickY, 0, false, game, 1)

        task.wait(0.8)
    end)
end

--==================================================
-- BOSS MODELI BULMA
--==================================================

local function nameMatches(objName, target, prefix)
    if objName == target then
        return true
    end

    if prefix then
        return string.lower(string.sub(objName, 1, #target)) == string.lower(target)
    end

    return false
end

local function findBossModel(bossName, prefix)
    local activeBosses = workspace:FindFirstChild("ActiveBosses")

    if not activeBosses then
        return nil
    end

    for _, slot in ipairs(activeBosses:GetChildren()) do
        local bossesFolder = slot:FindFirstChild("Bosses")

        if bossesFolder then
            for _, obj in ipairs(bossesFolder:GetDescendants()) do
                if obj:IsA("Model") and nameMatches(obj.Name, bossName, prefix) then
                    return obj
                end
            end
        end
    end

    return nil
end

local function findClosestBossModel(bossName, fromPosition)
    local activeBosses = workspace:FindFirstChild("ActiveBosses")

    if not activeBosses then
        return nil
    end

    local closestBoss = nil
    local closestDistance = math.huge

    for _, slot in ipairs(activeBosses:GetChildren()) do
        local bossesFolder = slot:FindFirstChild("Bosses")

        if bossesFolder then
            for _, object in ipairs(bossesFolder:GetDescendants()) do
                if object:IsA("Model") and object.Name == bossName then
                    local distance = (object:GetPivot().Position - fromPosition).Magnitude

                    if distance < closestDistance then
                        closestBoss = object
                        closestDistance = distance
                    end
                end
            end
        end
    end

    return closestBoss
end

local function getWatercoolerPartPosition(boss, partNames)
    for _, partName in ipairs(partNames) do
        local target = boss:FindFirstChild(partName, true)

        if target then
            if target:IsA("BasePart") then
                return target.Position
            elseif target:IsA("Attachment") then
                return target.WorldPosition
            elseif target:IsA("Vector3Value") then
                return target.Value
            elseif target:IsA("CFrameValue") then
                return target.Value.Position
            elseif target:IsA("ObjectValue") and target.Value then
                local value = target.Value

                if value:IsA("BasePart") then
                    return value.Position
                elseif value:IsA("Attachment") then
                    return value.WorldPosition
                elseif value:IsA("Vector3Value") then
                    return value.Value
                elseif value:IsA("CFrameValue") then
                    return value.Value.Position
                elseif value:IsA("Model") then
                    return value:GetPivot().Position
                end
            end
        end
    end

    return boss:GetPivot().Position
end

getWatercoolerAimPosition = function(boss)
    return getWatercoolerPartPosition(boss, {"TargetTo", "Head", "Hitbox", "Torso"})
end

local function isBossModelActive(boss)
    if not boss then
        return false
    end

    local activeBosses = workspace:FindFirstChild("ActiveBosses")
    local ancestor = boss

    while ancestor and ancestor.Parent ~= activeBosses do
        ancestor = ancestor.Parent
    end

    return ancestor ~= nil
        and activeBosses ~= nil
        and ancestor.Parent == activeBosses
end

--==================================================
-- OFF HEAD SLOT BULMA
--==================================================

local function findOffHeadSlot()
    local activeBosses = workspace:FindFirstChild("ActiveBosses")

    if not activeBosses then
        return nil
    end

    for _, slot in ipairs(activeBosses:GetChildren()) do
        local bossesFolder = slot:FindFirstChild("Bosses")

        if bossesFolder then
            for _, obj in ipairs(bossesFolder:GetDescendants()) do
                local n = string.lower(tostring(obj.Name))

                if n == "oof head" or n == "oofhead" or n == "oof_head" then
                    return slot
                end
            end
        end
    end

    return nil
end

local function offHeadSlotExists(slot)
    if not slot then
        return false
    end

    local activeBosses = workspace:FindFirstChild("ActiveBosses")

    if not activeBosses then
        return false
    end

    return slot.Parent == activeBosses
end

--==================================================
-- MOBIL DOKUNMA
--==================================================

UIS.TouchStarted:Connect(function()
    activeTouchCount += 1
    userTouchingScreen = true
end)

UIS.TouchEnded:Connect(function()
    activeTouchCount = math.max(0, activeTouchCount - 1)

    if activeTouchCount == 0 then
        userTouchingScreen = false
    end
end)

--==================================================
-- EKRAN ORTASINA TIKLAMA
--==================================================

local function centerClick()
    if userTouchingScreen then
        return
    end

    pcall(function()
        local viewport = workspace.CurrentCamera.ViewportSize
        local x = viewport.X / 2
        local y = viewport.Y / 2

        VIM:SendMouseButtonEvent(x, y, 0, true, game, 1)
        VIM:SendMouseButtonEvent(x, y, 0, false, game, 1)
    end)
end

--==================================================
-- CAN
--==================================================

local function getHealthPercent()
    local result = nil

    pcall(function()
        local hpDigits = player.PlayerGui.PlayerMain.Dark.StatHUD.Health.Digits

        if hpDigits and hpDigits:IsA("TextLabel") then
            local currentStr, maxStr = hpDigits.Text:match("(%d+)[%s/]+(%d+)")

            if currentStr and maxStr then
                local currentHp = tonumber(currentStr)
                local maxHp = tonumber(maxStr)

                if currentHp and maxHp and maxHp > 0 then
                    result = (currentHp / maxHp) * 100
                end
            end
        end
    end)

    return result
end

--==================================================
-- AUTO HEAL
--==================================================

local healing = false
local slotBusy = false -- 2 / 7 kullanilirken heal araya girmesin
local hubNextHeal3 = 0
local hubNextHeal4 = 0

local function doHeal(n)
    if healing then return end
    healing = true
    local ok, err = pcall(function()
        local key = n == 4 and Enum.KeyCode.Four or Enum.KeyCode.Three
        local function selected()
            local c = player.Character
            local t = c and c:FindFirstChildOfClass("Tool")
            local h = t and t:FindFirstChild("Hotbar")
            return h and tonumber(h.Value) == n
        end
        if not selected() then pressKey(key) end
        local deadline = os.clock() + 0.8
        repeat
            if selected() then
                centerClick()
                if n == 3 then hubNextHeal3 = os.clock() + 120
                else hubNextHeal4 = os.clock() + 5 end
                task.wait(0.3)
                break
            end
            task.wait(0.03)
        until os.clock() > deadline
        local c = player.Character
        local t = c and c:FindFirstChildOfClass("Tool")
        local h = t and t:FindFirstChild("Hotbar")
        if h and tonumber(h.Value) == n then pressKey(Enum.KeyCode.One) end
        restoreHeldMouse()
    end)
    healing = false
    if not ok then warn("[Heal] " .. tostring(err)) end
end

task.spawn(function()
    while true do
        task.wait(0.2)
        if activeFarm and not healing and not slotBusy then
            local hp = getHealthPercent()
            if hp and hp <= 30 and os.clock() >= hubNextHeal4 then
                doHeal(4)
            elseif hp and hp <= 50 and os.clock() >= hubNextHeal3 then
                doHeal(3)
            end
        end
    end
end)

-- 7: manuel farmda kullanilmaz (sadece Reset Rush)
local function useSeventhOnce()
    slotBusy = true

    local ok, err = pcall(function()
        local previous = heldSlot()

        pressKey(Enum.KeyCode.Seven)
        task.wait(0.2)

        if heldSlot() == 7 then
            centerClick()
            task.wait(0.8)
        end

        -- onceki silaha don
        local keys = {
            Enum.KeyCode.One, Enum.KeyCode.Two, Enum.KeyCode.Three,
            Enum.KeyCode.Four, Enum.KeyCode.Five, Enum.KeyCode.Six
        }

        if previous and keys[previous] and previous ~= 1 then
            if heldSlot() ~= previous then
                pressKey(keys[previous])
            end
        else
            equipSword()
        end
    end)

    slotBusy = false

    if not ok then
        warn("[Slot 7] " .. tostring(err))
    end
end

--==================================================
-- LEVEL
--==================================================

local function getLevel()
    local result = 0

    pcall(function()
        local leaderstats = player:FindFirstChild("leaderstats")

        if leaderstats then
            local lv = leaderstats:FindFirstChild("LV")

            if lv then
                result = tonumber(lv.Value) or 0
            end
        end
    end)

    return result
end

--==================================================
-- AUTO LEVEL ICIN BOSS SECIMI
--==================================================

local function getBossForLevel(level)
    if level >= 5500 then
        return "Outertale"
    elseif level >= 4900 then
        return "Hyperdust"
    elseif level >= 3985 then
        return "Bob"
    elseif level >= 3250 then
        return "OffHead"
    elseif level >= 1600 then
        return "Undyne"
    elseif level >= 305 then
        return "Susportal"
    end

    return nil
end

--==================================================
-- MODERN GUI (v2.0)
--==================================================

do

local Theme = {
    bg = Color3.fromRGB(12, 13, 21),
    sidebar = Color3.fromRGB(17, 18, 29),
    card = Color3.fromRGB(23, 25, 39),
    cardOn = Color3.fromRGB(39, 31, 74),
    border = Color3.fromRGB(50, 53, 80),
    accent = Color3.fromRGB(139, 92, 246),
    accent2 = Color3.fromRGB(34, 211, 238),
    text = Color3.fromRGB(243, 244, 250),
    muted = Color3.fromRGB(139, 144, 172),
    green = Color3.fromRGB(52, 211, 153),
    idle = Color3.fromRGB(107, 112, 138),
    off = Color3.fromRGB(54, 57, 84)
}

local WINDOW_W, WINDOW_H = 540, 350

local function create(className, props)
    local obj = Instance.new(className)

    for key, value in pairs(props) do
        if key ~= "Parent" then
            obj[key] = value
        end
    end

    obj.Parent = props.Parent
    return obj
end

local function corner(parent, radius)
    return create("UICorner", {CornerRadius = UDim.new(0, radius or 10), Parent = parent})
end

local function stroke(parent, color, transparency, thickness)
    return create("UIStroke", {
        Color = color or Theme.border,
        Transparency = transparency or 0,
        Thickness = thickness or 1,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
        Parent = parent
    })
end

local function accentGradient(parent, rotation)
    return create("UIGradient", {
        Color = ColorSequence.new(Theme.accent, Theme.accent2),
        Rotation = rotation or 0,
        Parent = parent
    })
end

local function box(parent, props)
    local base = {
        BackgroundColor3 = Theme.card,
        BorderSizePixel = 0,
        Parent = parent
    }

    for key, value in pairs(props) do
        base[key] = value
    end

    return create("Frame", base)
end

local function label(parent, props)
    local base = {
        BackgroundTransparency = 1,
        TextColor3 = Theme.text,
        TextSize = 12,
        Font = Enum.Font.GothamMedium,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
        Parent = parent
    }

    for key, value in pairs(props) do
        base[key] = value
    end

    return create("TextLabel", base)
end

local function button(parent, props)
    local base = {
        BackgroundColor3 = Theme.card,
        BorderSizePixel = 0,
        AutoButtonColor = false,
        TextColor3 = Theme.text,
        TextSize = 11,
        Font = Enum.Font.GothamBold,
        Text = "",
        Parent = parent
    }

    for key, value in pairs(props) do
        base[key] = value
    end

    return create("TextButton", base)
end

local function animateButton(target, getColor)
    local scale = create("UIScale", {Parent = target})

    target.MouseEnter:Connect(function()
        tween(target, {BackgroundColor3 = getColor():Lerp(Theme.accent, 0.16)}, 0.12)
    end)

    target.MouseLeave:Connect(function()
        tween(target, {BackgroundColor3 = getColor()}, 0.15)
        tween(scale, {Scale = 1}, 0.12)
    end)

    target.MouseButton1Down:Connect(function()
        tween(scale, {Scale = 0.96}, 0.08)
    end)

    target.MouseButton1Up:Connect(function()
        tween(scale, {Scale = 1}, 0.12)
    end)
end

local function scrollList(parent, props)
    local base = {
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ScrollBarThickness = 3,
        ScrollBarImageColor3 = Theme.accent,
        CanvasSize = UDim2.new(0, 0, 0, 0),
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        ScrollingDirection = Enum.ScrollingDirection.Y,
        Parent = parent
    }

    for key, value in pairs(props) do
        base[key] = value
    end

    local scroll = create("ScrollingFrame", base)

    create("UIPadding", {
        PaddingTop = UDim.new(0, 1),
        PaddingBottom = UDim.new(0, 1),
        PaddingLeft = UDim.new(0, 1),
        PaddingRight = UDim.new(0, 5),
        Parent = scroll
    })

    return scroll
end

local function toggleCard(parent, titleText, subText, props)
    local card = button(parent, props or {})
    corner(card, 10)
    local cardStroke = stroke(card, Theme.border, 0.3)

    label(card, {
        Text = titleText,
        TextSize = 11,
        Font = Enum.Font.GothamBold,
        Position = UDim2.new(0, 11, 0.5, -15),
        Size = UDim2.new(1, -54, 0, 15)
    })

    local subLabel = label(card, {
        Text = subText,
        TextSize = 10,
        TextColor3 = Theme.muted,
        Position = UDim2.new(0, 11, 0.5, 1),
        Size = UDim2.new(1, -54, 0, 13)
    })

    local track = box(card, {
        Size = UDim2.new(0, 32, 0, 18),
        Position = UDim2.new(1, -40, 0.5, -9),
        BackgroundColor3 = Theme.off
    })
    corner(track, 9)

    local knob = box(track, {
        Size = UDim2.new(0, 14, 0, 14),
        Position = UDim2.new(0, 2, 0, 2),
        BackgroundColor3 = Theme.text
    })
    corner(knob, 7)

    local isOn = false

    local function currentColor()
        return isOn and Theme.cardOn or Theme.card
    end

    animateButton(card, currentColor)

    local function set(value)
        isOn = value
        tween(card, {BackgroundColor3 = currentColor()}, 0.2)
        tween(cardStroke, {
            Color = isOn and Theme.accent or Theme.border,
            Transparency = isOn and 0 or 0.3
        }, 0.2)
        tween(track, {BackgroundColor3 = isOn and Theme.accent or Theme.off}, 0.2)
        tween(knob, {Position = UDim2.new(0, isOn and 16 or 2, 0, 2)}, 0.2)
    end

    return {button = card, set = set, subtitle = subLabel}
end

local statusDots = {}

local function statusDot(parent, position)
    local dot = box(parent, {
        Size = UDim2.new(0, 8, 0, 8),
        Position = position,
        BackgroundColor3 = Theme.idle
    })
    corner(dot, 4)

    TweenService:Create(
        dot,
        TweenInfo.new(0.9, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
        {BackgroundTransparency = 0.6}
    ):Play()

    table.insert(statusDots, dot)
    return dot
end

local function statusBar(parent)
    local bar = box(parent, {
        Size = UDim2.new(1, 0, 0, 30),
        Position = UDim2.new(0, 0, 1, -30)
    })
    corner(bar, 9)
    stroke(bar, Theme.border, 0.4)
    statusDot(bar, UDim2.new(0, 11, 0.5, -4))

    return label(bar, {
        Text = currentStatus,
        TextSize = 10,
        Position = UDim2.new(0, 27, 0, 0),
        Size = UDim2.new(1, -36, 1, 0)
    })
end

local function makeDraggable(handle, target)
    local dragging = false
    local dragInput, dragStart, startPosition

    handle.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch then

            dragging = true
            dragStart = input.Position
            startPosition = target.Position

            input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then
                    dragging = false
                end
            end)
        end
    end)

    handle.InputChanged:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseMovement
            or input.UserInputType == Enum.UserInputType.Touch then
            dragInput = input
        end
    end)

    UIS.InputChanged:Connect(function(input)
        if dragging and input == dragInput then
            local delta = input.Position - dragStart

            target.Position = UDim2.new(
                startPosition.X.Scale,
                startPosition.X.Offset + delta.X,
                startPosition.Y.Scale,
                startPosition.Y.Offset + delta.Y
            )
        end
    end)
end

--==================================================
-- ANA PENCERE
--==================================================

local screenGui = create("ScreenGui", {
    Name = "BossFarmUltimateGui",
    ResetOnSpawn = false,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
    DisplayOrder = 20,
    Parent = player.PlayerGui
})

local window = box(screenGui, {
    Name = "Window",
    Size = UDim2.new(0, WINDOW_W, 0, WINDOW_H),
    Position = UDim2.new(0, 12, 0.5, 0),
    AnchorPoint = Vector2.new(0, 0.5),
    BackgroundColor3 = Theme.bg,
    Active = true
})
corner(window, 18)

local windowScale = create("UIScale", {Parent = window})

local function getFitScale()
    local camera = workspace.CurrentCamera

    if not camera then
        return 1
    end

    local viewport = camera.ViewportSize
    local fitWidth = (viewport.X / 2 - 24) / WINDOW_W
    local fitHeight = (viewport.Y - 40) / WINDOW_H

    return math.clamp(math.min(fitWidth, fitHeight), 0.45, 1)
end

local windowStroke = stroke(window, Color3.new(1, 1, 1), 0.1, 1.5)

local borderGradient = create("UIGradient", {
    Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Theme.accent),
        ColorSequenceKeypoint.new(0.35, Theme.border),
        ColorSequenceKeypoint.new(0.65, Theme.border),
        ColorSequenceKeypoint.new(1, Theme.accent2)
    }),
    Parent = windowStroke
})

TweenService:Create(
    borderGradient,
    TweenInfo.new(6, Enum.EasingStyle.Linear, Enum.EasingDirection.InOut, -1),
    {Rotation = 360}
):Play()

--==================================================
-- UST BAR
--==================================================

local topBar = create("Frame", {
    Size = UDim2.new(1, 0, 0, 46),
    BackgroundTransparency = 1,
    Active = true,
    Parent = window
})

local logo = box(topBar, {
    Size = UDim2.new(0, 28, 0, 28),
    Position = UDim2.new(0, 12, 0, 10),
    BackgroundColor3 = Color3.new(1, 1, 1)
})
corner(logo, 9)
accentGradient(logo, 45)

label(logo, {
    Text = "E",
    TextSize = 16,
    Font = Enum.Font.GothamBlack,
    TextXAlignment = Enum.TextXAlignment.Center,
    Size = UDim2.new(1, 0, 1, 0)
})

label(topBar, {
    Text = "ELITE HUB",
    TextSize = 14,
    Font = Enum.Font.GothamBlack,
    Position = UDim2.new(0, 49, 0, 9),
    Size = UDim2.new(0, 120, 0, 17)
})

label(topBar, {
    Text = "Boss Farm  •  v2.2",
    TextSize = 10,
    TextColor3 = Theme.muted,
    Position = UDim2.new(0, 49, 0, 26),
    Size = UDim2.new(0, 140, 0, 12)
})

local levelPill = label(topBar, {
    Text = "LV 0",
    TextSize = 11,
    Font = Enum.Font.GothamBold,
    TextColor3 = Theme.accent2,
    TextXAlignment = Enum.TextXAlignment.Center,
    BackgroundTransparency = 0,
    BackgroundColor3 = Theme.card,
    BorderSizePixel = 0,
    Position = UDim2.new(1, -138, 0, 11),
    Size = UDim2.new(0, 90, 0, 26)
})
corner(levelPill, 13)
stroke(levelPill, Theme.border, 0.3)

local minimizeButton = button(topBar, {
    Text = "—",
    Size = UDim2.new(0, 28, 0, 26),
    Position = UDim2.new(1, -40, 0, 11)
})
corner(minimizeButton, 9)
animateButton(minimizeButton, function()
    return Theme.card
end)

makeDraggable(topBar, window)

--==================================================
-- SOL MENU
--==================================================

local sidebar = box(window, {
    Size = UDim2.new(0, 126, 1, -54),
    Position = UDim2.new(0, 8, 0, 46),
    BackgroundColor3 = Theme.sidebar
})
corner(sidebar, 12)

local indicator = box(sidebar, {
    Size = UDim2.new(1, -12, 0, 34),
    Position = UDim2.new(0, 6, 0, 6),
    BackgroundColor3 = Color3.new(1, 1, 1),
    BackgroundTransparency = 0.2
})
corner(indicator, 9)
accentGradient(indicator, 0)

local content = create("Frame", {
    Size = UDim2.new(1, -150, 1, -54),
    Position = UDim2.new(0, 142, 0, 46),
    BackgroundTransparency = 1,
    Parent = window
})

local tabOrder = {
    {name = "farm", text = "⚔️  Auto Farm"},
    {name = "log", text = "📜  Log"},
    {name = "settings", text = "📊  İstatistik"},
    {name = "servers", text = "🌐  Sunucular"}
}

local tabButtons = {}
local tabPositions = {}
local pages = {}

for index, tab in ipairs(tabOrder) do
    local y = 6 + (index - 1) * 39

    local tabButton = button(sidebar, {
        Text = tab.text,
        Size = UDim2.new(1, -12, 0, 34),
        Position = UDim2.new(0, 6, 0, y),
        BackgroundTransparency = 1,
        TextColor3 = Theme.muted,
        TextXAlignment = Enum.TextXAlignment.Left,
        ZIndex = 2
    })

    create("UIPadding", {PaddingLeft = UDim.new(0, 9), Parent = tabButton})

    tabButtons[tab.name] = tabButton
    tabPositions[tab.name] = y

    pages[tab.name] = create("Frame", {
        Size = UDim2.new(1, 0, 1, 0),
        BackgroundTransparency = 1,
        Visible = false,
        Parent = content
    })
end

local sideStatus = box(sidebar, {
    Size = UDim2.new(1, -12, 0, 78),
    Position = UDim2.new(0, 6, 1, -84)
})
corner(sideStatus, 10)
stroke(sideStatus, Theme.border, 0.4)
statusDot(sideStatus, UDim2.new(0, 10, 0, 13))

local sbStatus = label(sideStatus, {
    Text = "IDLE",
    TextSize = 11,
    Font = Enum.Font.GothamBold,
    Position = UDim2.new(0, 25, 0, 9),
    Size = UDim2.new(1, -30, 0, 16)
})

local sbFarm = label(sideStatus, {
    Text = "Farm kapalı",
    TextSize = 9,
    TextColor3 = Theme.muted,
    Position = UDim2.new(0, 10, 0, 30),
    Size = UDim2.new(1, -16, 0, 14)
})

local sbTime = label(sideStatus, {
    Text = "00:00:00",
    TextSize = 16,
    Font = Enum.Font.GothamBlack,
    TextColor3 = Theme.accent2,
    Position = UDim2.new(0, 10, 0, 49),
    Size = UDim2.new(1, -16, 0, 20)
})

--==================================================
-- AUTO FARM SAYFASI
--==================================================

local bossOrder = {
    "Susportal",
    "Undyne",
    "OffHead",
    "Bob",
    "Hyperdust",
    "Outertale",
    "FSEmerald"
}

local bossRequirements = {
    Susportal = "LV 305+",
    Undyne = "LV 1600+",
    OffHead = "LV 3250+",
    Bob = "LV 3985+",
    Hyperdust = "LV 4900+",
    Outertale = "LV 5500+",
    FSEmerald = "Özel dövüş"
}

local bossToggles = {}

local farmList = scrollList(pages.farm, {Size = UDim2.new(1, 0, 1, -36)})

local resetToggle=toggleCard(farmList,"AUTO RESET","XP, boss ve Reset Rush dongusunu calistirir",{
    Size=UDim2.new(1,0,0,44)
})

local autoBar = box(resetToggle.button, {
    Size = UDim2.new(0, 3, 1, -18),
    Position = UDim2.new(0, 1, 0, 9),
    BackgroundColor3 = Color3.new(1, 1, 1)
})
corner(autoBar, 2)
accentGradient(autoBar, 90)

local bossGrid = create("Frame", {
    Size = UDim2.new(1, 0, 0, 194),
    Position = UDim2.new(0, 0, 0, 50),
    BackgroundTransparency = 1,
    Parent = farmList
})

create("UIGridLayout", {
    CellSize = UDim2.new(0.5, -4, 0, 44),
    CellPadding = UDim2.new(0, 6, 0, 6),
    SortOrder = Enum.SortOrder.LayoutOrder,
    Parent = bossGrid
})

for index, farmName in ipairs(bossOrder) do
    bossToggles[farmName] = toggleCard(
        bossGrid,
        farmConfigs[farmName].displayName,
        bossRequirements[farmName],
        {LayoutOrder = index}
    )
end

local npcTeleportButton = button(bossGrid, {
    Text = "📍 XP NPC'ye Işınlan",
    LayoutOrder = #bossOrder + 1
})
corner(npcTeleportButton, 10)
stroke(npcTeleportButton, Theme.accent2, 0.45)
animateButton(npcTeleportButton, function()
    return Theme.card
end)

statusLabel = statusBar(pages.farm)

--==================================================
-- LOG SAYFASI
--==================================================

do
    local function makeScroll(parent, top)
        local scroll = create("ScrollingFrame", {
            Size = UDim2.new(1, 0, 1, -top),
            Position = UDim2.new(0, 0, 0, top),
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            ScrollBarThickness = 3,
            CanvasSize = UDim2.new(0, 0, 0, 0),
            AutomaticCanvasSize = Enum.AutomaticSize.Y,
            Parent = parent
        })
        create("UIListLayout", {Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder, Parent = scroll})
        return scroll
    end

    local function textBlock(parent, order)
        return label(parent, {
            Text = "",
            RichText = true,
            TextSize = 10,
            TextWrapped = true,
            TextTruncate = Enum.TextTruncate.None,
            TextYAlignment = Enum.TextYAlignment.Top,
            Size = UDim2.new(1, -8, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            LayoutOrder = order
        })
    end

    local views = {}
    local buttons = {}

    local function show(name)
        for key, view in pairs(views) do
            view.Visible = key == name
            buttons[key].BackgroundColor3 = key == name and Theme.cardOn or Theme.card
        end
    end

    for index, item in ipairs({{"ozet", "📊 Özet"}, {"olay", "📜 Olaylar"}}) do
        local tab = button(pages.log, {
            Text = item[2],
            Size = UDim2.new(0.5, -3, 0, 24),
            Position = UDim2.new((index - 1) * 0.5, (index - 1) * 3, 0, 0)
        })
        corner(tab, 8)
        buttons[item[1]] = tab
        views[item[1]] = create("Frame", {
            Size = UDim2.new(1, 0, 1, -30),
            Position = UDim2.new(0, 0, 0, 30),
            BackgroundTransparency = 1,
            Parent = pages.log
        })
        tab.MouseButton1Click:Connect(function() show(item[1]) end)
    end

    -- OZET: 4 kart
    local cards = {}
    for index, item in ipairs({{"time", "BU TUR"}, {"kills", "BOSS"}, {"deaths", "ÖLÜM"}, {"capsules", "CAPSULE"}}) do
        local card = box(views.ozet, {
            Size = UDim2.new(0.25, -4, 0, 44),
            Position = UDim2.new((index - 1) * 0.25, (index > 1) and 2 or 0, 0, 0)
        })
        corner(card, 10)
        stroke(card, Theme.border, 0.4)
        label(card, {
            Text = item[2],
            TextSize = 9,
            Font = Enum.Font.GothamBold,
            TextColor3 = Theme.muted,
            Position = UDim2.new(0, 8, 0, 6),
            Size = UDim2.new(1, -12, 0, 11)
        })
        cards[item[1]] = label(card, {
            Text = "0",
            TextSize = 13,
            Font = Enum.Font.GothamBlack,
            Position = UDim2.new(0, 8, 0, 21),
            Size = UDim2.new(1, -10, 0, 17)
        })
    end

    -- LV ilerlemesi
    local progressText = label(views.ozet, {
        Text = "",
        TextSize = 10,
        TextColor3 = Theme.muted,
        Position = UDim2.new(0, 2, 0, 49),
        Size = UDim2.new(1, -4, 0, 13)
    })
    local track = box(views.ozet, {Size = UDim2.new(1, 0, 0, 5), Position = UDim2.new(0, 0, 0, 65)})
    corner(track, 3)
    local fill = box(track, {Size = UDim2.new(0, 0, 1, 0), BackgroundColor3 = Color3.new(1, 1, 1)})
    corner(fill, 3)
    accentGradient(fill, 0)

    -- boss listesi + resetler
    local list = makeScroll(views.ozet, 77)
    local bossRows = {}
    for index, key in ipairs(Log.order) do
        local row = box(list, {Size = UDim2.new(1, -8, 0, 34), LayoutOrder = index, Visible = false})
        corner(row, 8)
        local name = label(row, {
            Text = key,
            TextSize = 11,
            Font = Enum.Font.GothamBold,
            Position = UDim2.new(0, 9, 0, 4),
            Size = UDim2.new(0.6, 0, 0, 14)
        })
        local total = label(row, {
            Text = "",
            TextSize = 11,
            TextColor3 = Theme.accent2,
            TextXAlignment = Enum.TextXAlignment.Right,
            Position = UDim2.new(0.6, 0, 0, 4),
            Size = UDim2.new(0.4, -9, 0, 14)
        })
        local info = label(row, {
            Text = "",
            TextSize = 9,
            TextColor3 = Theme.muted,
            Position = UDim2.new(0, 9, 0, 19),
            Size = UDim2.new(1, -18, 0, 11)
        })
        bossRows[key] = {row = row, name = name, total = total, info = info}
    end
    local resets = textBlock(list, 50)

    -- OLAYLAR
    local lines = textBlock(makeScroll(views.olay, 0), 1)

    show("ozet")

    task.spawn(function()
        while screenGui.Parent do
            cards.time.Text = Log.duration(Log.elapsed())
            cards.kills.Text = tostring(Log.kills)
            cards.deaths.Text = tostring(Log.deaths)
            cards.capsules.Text = tostring(Log.capsules)

            local level, tp = Log.stat("LV"), Log.stat("TP")
            local text = "LV " .. level .. " / 6000  •  TP " .. tp .. " / 70"
            if not Log.startedAt then
                text ..= "  •  duraklatıldı"
            end
            progressText.Text = text
            fill.Size = UDim2.new(math.clamp(level / 6000, 0, 1), 0, 1, 0)

            for key, widget in pairs(bossRows) do
                local entry = Log.bosses[key]
                widget.row.Visible = entry ~= nil and entry.n > 0
                if widget.row.Visible then
                    widget.name.Text = key .. "  ×" .. entry.n
                    widget.total.Text = Log.duration(entry.total)
                    widget.info.Text = "fight ortalaması " .. math.floor(entry.fight / entry.n + 0.5) .. " sn"
                end
            end

            local rows = {}
            local best = Log.best()
            if best then
                table.insert(rows, '<font color="#fbbf24">⚡ En hızlı reset: ' .. Log.duration(best) .. '</font>')
            end
            if #Log.history > 0 then
                table.insert(rows, '<font color="#8b90ac">SON RESETLER</font>')
                for i = 1, math.min(8, #Log.history) do
                    table.insert(rows, Log.history[i])
                end
            end
            resets.Text = table.concat(rows, "\n")

            if Log.dirty then
                Log.dirty = false
                lines.Text = table.concat(Log.lines, "\n")
            end
            task.wait(1)
        end
    end)
end

--==================================================
-- ISTATISTIK SAYFASI
--==================================================

local statValueLabels = {}

local function statCard(key, titleText, x, y)
    local card = box(pages.settings, {
        Size = UDim2.new(0.5, -4, 0, 52),
        Position = UDim2.new(x, x > 0 and 4 or 0, 0, y)
    })
    corner(card, 11)
    stroke(card, Theme.border, 0.4)

    label(card, {
        Text = titleText,
        TextSize = 9,
        Font = Enum.Font.GothamBold,
        TextColor3 = Theme.muted,
        Position = UDim2.new(0, 11, 0, 8),
        Size = UDim2.new(1, -20, 0, 12)
    })

    local value = label(card, {
        Text = "0",
        TextScaled = true,
        Font = Enum.Font.GothamBlack,
        Position = UDim2.new(0, 11, 0, 23),
        Size = UDim2.new(1, -20, 0, 22)
    })

    create("UITextSizeConstraint", {MaxTextSize = 19, MinTextSize = 9, Parent = value})

    statValueLabels[key] = value
end

statCard("level", "LEVEL", 0, 0)
statCard("gold", "GOLD", 0.5, 0)
statCard("kills", "BOSS KILL", 0, 60)
statCard("time", "FARM SÜRESİ", 0.5, 60)

local killList = scrollList(pages.settings, {
    Size = UDim2.new(1, 0, 1, -120),
    Position = UDim2.new(0, 0, 0, 120)
})

create("UIListLayout", {
    Padding = UDim.new(0, 3),
    SortOrder = Enum.SortOrder.LayoutOrder,
    Parent = killList
})

local killRows = {}

local killOrder = {
    "Susportal",
    "Undyne",
    "OffHead",
    "Bob",
    "Hyperdust",
    "Outertale",
    "FSEmerald"
}

for index, farmName in ipairs(killOrder) do
    local row = create("Frame", {
        Size = UDim2.new(1, 0, 0, 18),
        BackgroundTransparency = 1,
        LayoutOrder = index,
        Parent = killList
    })

    label(row, {
        Text = farmConfigs[farmName].displayName,
        TextSize = 10,
        TextColor3 = Theme.muted,
        Size = UDim2.new(0, 120, 1, 0)
    })

    local track = box(row, {
        Size = UDim2.new(1, -166, 0, 6),
        Position = UDim2.new(0, 126, 0.5, -3)
    })
    corner(track, 3)

    local fill = box(track, {
        Size = UDim2.new(0, 0, 1, 0),
        BackgroundColor3 = Color3.new(1, 1, 1)
    })
    corner(fill, 3)
    accentGradient(fill, 0)

    local count = label(row, {
        Text = "0",
        TextSize = 11,
        Font = Enum.Font.GothamBold,
        TextXAlignment = Enum.TextXAlignment.Right,
        Position = UDim2.new(1, -34, 0, 0),
        Size = UDim2.new(0, 34, 1, 0)
    })

    killRows[farmName] = {fill = fill, count = count}
end

--==================================================
-- SUNUCULAR SAYFASI
--==================================================

local serversPage = pages.servers

label(serversPage, {
    Text = "Sunucular",
    TextSize = 13,
    Font = Enum.Font.GothamBold,
    Size = UDim2.new(1, -96, 0, 28)
})

local refreshButton = button(serversPage, {
    Text = "↻  Yenile",
    Size = UDim2.new(0, 84, 0, 26),
    Position = UDim2.new(1, -85, 0, 1)
})
corner(refreshButton, 9)
stroke(refreshButton, Theme.accent, 0.4)
animateButton(refreshButton, function()
    return Theme.card
end)

local serversScroll = scrollList(serversPage, {
    Size = UDim2.new(1, 0, 1, -34),
    Position = UDim2.new(0, 0, 0, 34)
})

create("UIListLayout", {
    Padding = UDim.new(0, 5),
    SortOrder = Enum.SortOrder.LayoutOrder,
    Parent = serversScroll
})

local function pingColor(ping)
    if not ping then
        return "#9a9aa8"
    elseif ping < 100 then
        return "#66e08a"
    elseif ping < 200 then
        return "#f2c94c"
    end

    return "#ff6b6b"
end

local function serverMessage(text, color)
    return label(serversScroll, {
        Text = text,
        TextColor3 = color or Theme.muted,
        TextWrapped = true,
        TextXAlignment = Enum.TextXAlignment.Center,
        Size = UDim2.new(1, 0, 0, 42)
    })
end

local serversLoadToken = 0

local function loadServersList()
    serversLoadToken = serversLoadToken + 1
    local thisLoadToken = serversLoadToken

    for _, child in ipairs(serversScroll:GetChildren()) do
        if child:IsA("Frame") or child:IsA("TextLabel") then
            child:Destroy()
        end
    end

    local loadingLabel = serverMessage("Sunucular yükleniyor...")

    task.spawn(function()
        local placeId = game.PlaceId
        local url = "https://games.roblox.com/v1/games/" .. tostring(placeId) .. "/servers/Public?sortOrder=Asc&limit=100"

        local success, response = pcall(function()
            local body = game:HttpGet(url)
            return HttpService:JSONDecode(body)
        end)

        if thisLoadToken ~= serversLoadToken then
            return
        end

        loadingLabel:Destroy()

        if not success or not response or type(response.data) ~= "table" then
            serverMessage(
                "Sunucu listesi alınamadı. HTTP isteği desteklenmiyor olabilir.",
                Color3.fromRGB(248, 113, 113)
            )
            return
        end

        if #response.data == 0 then
            serverMessage("Listelenecek sunucu bulunamadı.")
            return
        end

        for index, server in ipairs(response.data) do
            local isCurrentServer = server.id == game.JobId
            local playing = tonumber(server.playing) or 0
            local maxPlayers = tonumber(server.maxPlayers) or 0

            local item = box(serversScroll, {
                Name = "ServerRow_" .. tostring(index),
                Size = UDim2.new(1, 0, 0, 40),
                BackgroundColor3 = isCurrentServer
                    and Color3.fromRGB(20, 54, 47)
                    or Theme.card,
                LayoutOrder = index
            })
            corner(item, 9)
            stroke(item, isCurrentServer and Theme.green or Theme.border, 0.4)

            local pingValue = tonumber(server.ping)
            local pingText = pingValue
                and (tostring(math.floor(pingValue)) .. " ms")
                or "? ms"

            label(item, {
                RichText = true,
                TextSize = 11,
                Text = string.format(
                    '%d/%d oyuncu  •  <font color="%s">%s</font>',
                    playing,
                    maxPlayers,
                    pingColor(pingValue),
                    pingText
                ),
                Position = UDim2.new(0, 10, 0, 6),
                Size = UDim2.new(1, -104, 0, 18)
            })

            local track = box(item, {
                Size = UDim2.new(1, -108, 0, 4),
                Position = UDim2.new(0, 10, 0, 29),
                BackgroundColor3 = Theme.off
            })
            corner(track, 2)

            local fill = box(track, {
                Size = UDim2.new(maxPlayers > 0 and math.clamp(playing / maxPlayers, 0, 1) or 0, 0, 1, 0),
                BackgroundColor3 = Color3.new(1, 1, 1)
            })
            corner(fill, 2)
            accentGradient(fill, 0)

            local joinColor = isCurrentServer and Color3.fromRGB(38, 110, 85) or Theme.accent

            local joinButton = button(item, {
                Text = isCurrentServer and "Buradasın" or "Katıl",
                BackgroundColor3 = joinColor,
                Size = UDim2.new(0, 80, 0, 26),
                Position = UDim2.new(1, -88, 0.5, -13)
            })
            corner(joinButton, 8)

            if not isCurrentServer then
                local serverId = server.id

                animateButton(joinButton, function()
                    return joinColor
                end)

                joinButton.MouseButton1Click:Connect(function()
                    joinButton.Text = "Gidiliyor..."
                    joinButton.Active = false

                    local teleportSuccess = pcall(function()
                        TeleportService:TeleportToPlaceInstance(placeId, serverId, player)
                    end)

                    if not teleportSuccess and joinButton.Parent then
                        joinButton.Text = "Tekrar dene"
                        joinButton.Active = true
                    end
                end)
            else
                joinButton.Active = false
            end
        end
    end)
end

refreshButton.MouseButton1Click:Connect(loadServersList)

--==================================================
-- SAYFA DEGISTIRME
--==================================================

local function setActivePage(activePage)
    for name, page in pairs(pages) do
        local selected = name == activePage

        page.Visible = selected
        tabButtons[name].TextColor3 = selected and Theme.text or Theme.muted
    end

    tween(indicator, {Position = UDim2.new(0, 6, 0, tabPositions[activePage])}, 0.22)

    pages[activePage].Position = UDim2.new(0, 0, 0, 10)
    tween(pages[activePage], {Position = UDim2.new(0, 0, 0, 0)}, 0.22)
end

for name, tabButton in pairs(tabButtons) do
    tabButton.MouseButton1Click:Connect(function()
        setActivePage(name)

        if name == "servers" then
            loadServersList()
        end
    end)
end

setActivePage("farm")

--==================================================
-- BUTON DURUMU
--==================================================

local function setButtonState(farmName, isOn)
    local toggle = bossToggles[farmName]

    if toggle then
        toggle.set(isOn)
    end
end

local function resetBossButtons()
    for farmName in pairs(bossToggles) do
        setButtonState(farmName, false)
    end
end

--==================================================
-- FARMI ACMA/KAPAMA
--==================================================

local stopIntegratedReset

local function selectFarm(farmName)
    if stopIntegratedReset then stopIntegratedReset() end
    if activeFarm and farmStartTime then
        pauseFarmTimer()
    end

    releaseHeldInputs()
    activeFarm = farmName
    farmNeedsTeleport = true
    resumeFarmTimer()
    setStatus(farmConfigs[farmName].displayName .. " selected; waiting to teleport")

    resetBossButtons()
    setButtonState(farmName, true)
end

local function stopFarm(message)
    releaseHeldInputs()
    pauseFarmTimer()
    activeFarm = nil
    farmStartTime = nil
    farmNeedsTeleport = true
    setStatus(message)
    resetBossButtons()
end

local function activateFarm(farmName)
    autoLevel = false

    if activeFarm == farmName then
        watercoolerNeedsReentry = false
        stopFarm("Farm stopped")
        return
    end

    selectFarm(farmName)
end

for farmName, toggle in pairs(bossToggles) do
    toggle.button.MouseButton1Click:Connect(function()
        local succeeded, err = pcall(function()
            activateFarm(farmName)
        end)

        if not succeeded then
            warn(farmName .. " button failed: " .. tostring(err))
            setStatus("Button error: " .. tostring(err))
        end
    end)
end

--==================================================
-- XP NPC ISINLANMA
--==================================================

npcTeleportButton.MouseButton1Click:Connect(function()
    if stopIntegratedReset then stopIntegratedReset() end
    autoLevel = false
    stopFarm("Teleporting to the XP NPC")

    local succeeded, err = pcall(function()
        local character = player.Character

        if not character then
            character = player.CharacterAdded:Wait()
        end

        local root = character:WaitForChild("HumanoidRootPart", 10)

        if not root then
            error("HumanoidRootPart was not found")
        end

        root.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
        root.CFrame = xpCapsuleNpcPosition
    end)

    if not succeeded then
        warn("NPC teleport failed: " .. tostring(err))
        setStatus("NPC teleport failed")
        npcTeleportButton.Text = "❌ Işınlanma hatası"

        task.wait(2)

        npcTeleportButton.Text = "📍 XP NPC'ye Işınlan"
    else
        setStatus("Arrived at the XP NPC")
    end
end)

--==================================================
-- KUCULTME (YUZEN MINI BAR)
--==================================================

local pill = box(screenGui, {
    Size = UDim2.new(0, 196, 0, 40),
    Position = UDim2.new(0, 12, 0, 60),
    BackgroundColor3 = Theme.bg,
    Active = true,
    Visible = false
})
corner(pill, 20)
stroke(pill, Theme.accent, 0.2, 1.5)
statusDot(pill, UDim2.new(0, 16, 0.5, -4))

local miniLabel = label(pill, {
    Text = "ELITE HUB  •  IDLE",
    TextSize = 11,
    Font = Enum.Font.GothamBold,
    Position = UDim2.new(0, 33, 0, 0),
    Size = UDim2.new(1, -72, 1, 0)
})

local openButton = button(pill, {
    Text = "+",
    TextSize = 18,
    Size = UDim2.new(0, 30, 0, 30),
    Position = UDim2.new(1, -35, 0, 5)
})
corner(openButton, 15)
animateButton(openButton, function()
    return Theme.card
end)

makeDraggable(pill, pill)

local minimized = false

minimizeButton.MouseButton1Click:Connect(function()
    minimized = true
    tween(windowScale, {Scale = getFitScale() * 0.85}, 0.12)

    task.delay(0.12, function()
        if minimized then
            window.Visible = false
            pill.Visible = true
        end
    end)
end)

openButton.MouseButton1Click:Connect(function()
    minimized = false
    pill.Visible = false
    window.Visible = true
    windowScale.Scale = getFitScale() * 0.85

    TweenService:Create(
        windowScale,
        TweenInfo.new(0.28, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
        {Scale = getFitScale()}
    ):Play()
end)

windowScale.Scale = getFitScale() * 0.85

TweenService:Create(
    windowScale,
    TweenInfo.new(0.4, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
    {Scale = getFitScale()}
):Play()

if workspace.CurrentCamera then
    workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(function()
        if not minimized then
            windowScale.Scale = getFitScale()
        end
    end)
end

--==================================================
-- FORMATLAR
--==================================================

local function formatTime(seconds)
    seconds = math.floor(seconds)

    local hours = math.floor(seconds / 3600)
    local minutes = math.floor((seconds % 3600) / 60)
    local secs = seconds % 60

    return string.format("%02d:%02d:%02d", hours, minutes, secs)
end

local function formatNumber(n)
    local s = string.format("%.0f", n)
    local reversed = string.reverse(s)
    reversed = string.gsub(reversed, "(%d%d%d)", "%1,")
    local result = string.reverse(reversed)
    result = string.gsub(result, "^,", "")
    return result
end

--==================================================
-- CANLI ISTATISTIKLER
--==================================================

task.spawn(function()
    while true do
        task.wait(0.25)

        local currentFarmTime = totalFarmTime

        if activeFarm and farmStartTime then
            currentFarmTime += tick() - farmStartTime
        end

        local level = getLevel()
        local gold = 0

        pcall(function()
            local leaderstats = player:FindFirstChild("leaderstats")

            if leaderstats then
                local goldValue = leaderstats:FindFirstChild("Gold")

                if goldValue then
                    gold = tonumber(goldValue.Value) or 0
                end
            end
        end)

        local running = activeFarm ~= nil

        for _, dot in ipairs(statusDots) do
            dot.BackgroundColor3 = running and Theme.green or Theme.idle
        end

        sbStatus.Text = running and "RUNNING" or "IDLE"
        sbFarm.Text = running and farmConfigs[activeFarm].displayName or "Farm kapalı"
        sbTime.Text = formatTime(currentFarmTime)
        miniLabel.Text = "ELITE HUB  •  " .. (running and "RUNNING" or "IDLE")
        levelPill.Text = "LV " .. formatNumber(level)

        statValueLabels.level.Text = formatNumber(level)
        statValueLabels.gold.Text = formatNumber(gold)
        statValueLabels.kills.Text = formatNumber(totalKills)
        statValueLabels.time.Text = formatTime(currentFarmTime)

        for farmName, requirement in pairs(bossRequirements) do
            bossToggles[farmName].subtitle.Text = requirement .. "  •  " .. kills[farmName] .. " kill"
        end

        local maxKills = 1

        for _, amount in pairs(kills) do
            maxKills = math.max(maxKills, amount)
        end

        for farmName, row in pairs(killRows) do
            row.count.Text = tostring(kills[farmName])
            row.fill.Size = UDim2.new(kills[farmName] / maxKills, 0, 1, 0)
        end
    end
end)

--==================================================
-- AUTO LEVEL dongusu asagidaki ortak motoru kullanir.

--==================================================
-- AUTO SPIN SEKMESI (+ MANUEL SPIN BUTONU)
--==================================================

local function buildAutoSpin()
    local DEGIS = {
        noelle = true, flowey = true, froggit = true, gerson = true, flower = true,
        mettaton = true, asgore = true, undyne = true, papyrus = true
    }
    local ISTENEN = {chara = true, sans = true, gaster = true}
    local MAKS_SPIN = 100
    local BEKLEME = 5

    -- Sol menu butonu ve sayfa
    local y = 6 + #tabOrder * 39

    local tabButton = button(sidebar, {
        Text = "🎲  Auto Spin",
        Size = UDim2.new(1, -12, 0, 34),
        Position = UDim2.new(0, 6, 0, y),
        BackgroundTransparency = 1,
        TextColor3 = Theme.muted,
        TextXAlignment = Enum.TextXAlignment.Left,
        ZIndex = 2
    })
    create("UIPadding", {PaddingLeft = UDim.new(0, 9), Parent = tabButton})

    local page = create("Frame", {
        Size = UDim2.new(1, 0, 1, 0),
        BackgroundTransparency = 1,
        Visible = false,
        Parent = content
    })

    tabButtons.autoSpin = tabButton
    tabPositions.autoSpin = y
    pages.autoSpin = page

    tabButton.MouseButton1Click:Connect(function()
        setActivePage("autoSpin")
    end)

    local toggle = toggleCard(page, "🎲 AUTO SPIN", "Chara / Sans / Gaster gelince durur", {
        Size = UDim2.new(1, 0, 0, 52)
    })

    local card = box(page, {
        Size = UDim2.new(1, 0, 0, 116),
        Position = UDim2.new(0, 0, 0, 60)
    })
    corner(card, 12)
    stroke(card, Theme.border, 0.3)

    local skillLabel = label(card, {
        Text = "Skill: -",
        TextSize = 17,
        Font = Enum.Font.GothamBlack,
        TextColor3 = Theme.accent2,
        Position = UDim2.new(0, 14, 0, 12),
        Size = UDim2.new(1, -28, 0, 22)
    })

    local countLabel = label(card, {
        Text = "Spin: 0 / " .. MAKS_SPIN,
        TextSize = 11,
        TextColor3 = Theme.muted,
        Position = UDim2.new(0, 14, 0, 40),
        Size = UDim2.new(1, -28, 0, 16)
    })

    local messageLabel = label(card, {
        Text = "Hazır",
        TextSize = 10,
        TextWrapped = true,
        TextYAlignment = Enum.TextYAlignment.Top,
        Position = UDim2.new(0, 14, 0, 66),
        Size = UDim2.new(1, -28, 0, 40)
    })

    local manualSpinButton = button(page, {
        Text = "🎲  Tek Spin At",
        Size = UDim2.new(1, 0, 0, 34),
        Position = UDim2.new(0, 0, 0, 184)
    })
    corner(manualSpinButton, 10)
    stroke(manualSpinButton, Theme.accent2, 0.45)
    animateButton(manualSpinButton, function()
        return Theme.card
    end)

    -- "Skill:xxx" adli tek objeyi bulur (menu yazilarini saymaz)
    local function findSkill()
        local found = {}

        local function scan(root)
            if not root then
                return
            end

            for _, obj in ipairs(root:GetDescendants()) do
                local name = string.match(string.lower(obj.Name), "^skill:%s*(.-)%s*$")

                if name and not obj:IsDescendantOf(player.PlayerGui) then
                    table.insert(found, {obj = obj, name = name})
                end
            end
        end

        scan(player)
        scan(player.Character)

        if #found == 1 then
            return found[1].obj, found[1].name, 1
        end

        return nil, nil, #found
    end

    local running = false
    local manualBusy = false
    local myId = 0

    local function finish(message)
        running = false
        toggle.set(false)
        messageLabel.Text = message
    end

    manualSpinButton.MouseButton1Click:Connect(function()
        if running or manualBusy then
            return
        end

        manualBusy = true
        manualSpinButton.Text = "Spin atılıyor..."
        messageLabel.Text = "Tek spin gönderiliyor..."

        task.spawn(function()
            local ok, err = pcall(function()
                local remote = game:GetService("ReplicatedStorage"):WaitForChild("SkillSpin", 5)
                if not remote then
                    messageLabel.Text = "SkillSpin remote bulunamadı"
                    return
                end

                local obj, skill, count = findSkill()
                if not obj then
                    messageLabel.Text = "Tek bir Skill: objesi bulamadım (bulunan: " .. count .. ")"
                    return
                end

                remote:FireServer()
                task.wait(0.45)

                local _, newSkill = findSkill()
                skillLabel.Text = "Skill: " .. (newSkill or skill or "-")
                messageLabel.Text = "Tek spin atıldı"
            end)

            if not ok then
                warn("Manual spin failed: " .. tostring(err))
                messageLabel.Text = "Hata: " .. tostring(err)
            end

            manualBusy = false
            manualSpinButton.Text = "🎲  Tek Spin At"
        end)
    end)
local spawnTpButton = button(page, {
        Text = "📍  Spawn Location'a Işınlan",
        Size = UDim2.new(1, 0, 0, 34),
        Position = UDim2.new(0, 0, 0, 224)
    })
    corner(spawnTpButton, 10)
    stroke(spawnTpButton, Theme.accent2, 0.45)
    animateButton(spawnTpButton, function()
        return Theme.card
    end)

    spawnTpButton.MouseButton1Click:Connect(function()
        local succeeded, err = pcall(function()
            local character = player.Character or player.CharacterAdded:Wait()
            local root = character:WaitForChild("HumanoidRootPart", 10)

            if not root then
                error("HumanoidRootPart bulunamadı")
            end

            root.AssemblyLinearVelocity = Vector3.zero
            root.CFrame = CFrame.new(938, 1467, 3476)
        end)

        if succeeded then
            messageLabel.Text = "Spawn Location'a ışınlanıldı"
        else
            warn("Spawn teleport failed: " .. tostring(err))
            messageLabel.Text = "Işınlanma hatası: " .. tostring(err)
        end
    end)
    local function spinLoop(id)
        local remote = game:GetService("ReplicatedStorage"):WaitForChild("SkillSpin", 5)

        if not remote then
            return "SkillSpin remote bulunamadı"
        end

        local function alive()
            return _G.OtoSpinId == id and screenGui.Parent ~= nil
        end

        local obj, skill, count = findSkill()

        if not obj then
            return "Tek bir Skill: objesi bulamadım (bulunan: " .. count .. ")"
        end

        local spins = 0
        local unchanged = 0

        while alive() do
            skillLabel.Text = "Skill: " .. skill
            countLabel.Text = "Spin: " .. spins .. " / " .. MAKS_SPIN

            if ISTENEN[skill] then
                return "GELDİ: " .. skill .. " 🎉"
            end

            if not DEGIS[skill] then
                return "Listede olmayan skill: " .. skill .. ", durdum"
            end

            if spins >= MAKS_SPIN then
                return MAKS_SPIN .. " spin bitti, istediğin gelmedi"
            end

            if activeFarm or autoLevel then
                return "Farm açıldı, spin durdu"
            end

            remote:FireServer()
            spins += 1

            local startedAt = tick()
            local changed = false

            repeat
                task.wait(0.1)
                local newObj, newSkill = findSkill()
                changed = newObj ~= nil and (newObj ~= obj or newSkill ~= skill)
            until changed or not alive() or tick() - startedAt > BEKLEME

            task.wait(0.3)

            local newObj, newSkill = findSkill()

            if not newObj then
                return "Skill objesi kayboldu, durdum"
            end

            if newObj ~= obj or newSkill ~= skill then
                obj, skill, unchanged = newObj, newSkill, 0
            else
                unchanged += 1

                if unchanged >= 3 then
                    skillLabel.Text = "Skill: " .. skill
                    return "Skill değişmiyor, durdum"
                end
            end

            skillLabel.Text = "Skill: " .. skill
            countLabel.Text = "Spin: " .. spins .. " / " .. MAKS_SPIN
        end

        return "Durduruldu"
    end

    toggle.button.MouseButton1Click:Connect(function()
        if running then
            _G.OtoSpinId = (_G.OtoSpinId or 0) + 1
            finish("Durduruldu")
            return
        end

        if stopIntegratedReset then stopIntegratedReset() end
        autoLevel = false
        stopFarm("Auto Spin başladı")

        _G.OtoSpinId = (_G.OtoSpinId or 0) + 1
        myId = _G.OtoSpinId
        local id = myId

        running = true
        toggle.set(true)
        messageLabel.Text = "Spin atılıyor..."

        task.spawn(function()
            local succeeded, result = pcall(spinLoop, id)

            if id ~= myId or not running then
                return
            end

            if succeeded then
                finish(result)
            else
                warn("Auto Spin failed: " .. tostring(result))
                finish("Hata: " .. tostring(result))
            end
        end)
    end)

    task.spawn(function()
        while screenGui.Parent do
            if page.Visible and not running then
                local _, skill = findSkill()
                skillLabel.Text = "Skill: " .. (skill or "-")
            end

            task.wait(0.5)
        end
    end)
end

buildAutoSpin()


-- AUTO RESET, Elite Hub icinden yonetilir.
local hubStatus=setStatus
local function initializeIntegratedReset()
-- Unwavering Soul - Standalone Auto Reset Script
-- Loop: LV < 305 (XP Capsule L) -> LV 305..6000 (Boss Farm) -> LV 6000+ & TP 70+ (Reset Boss Rush)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local VIM = game:GetService("VirtualInputManager")
local VirtualUser = game:GetService("VirtualUser")

local player = Players.LocalPlayer

--==================================================
-- CONFIG
--==================================================

local TARGET_RESET_LV = 6000
local TARGET_RESET_TP = 70
local XP_PHASE_TARGET_LV = 305
local SECOND_WEAPON_INTERVAL = 20
local ATTACK_DISTANCE = 4.5
local HEAL_THRESHOLD_PERCENT = 50

local PORTALS = {
    Susportal = {
        displayName = "Susportal",
        bossName = "Imposter",
        cframe = CFrame.new(-427.471497, 63.884747, -1284.066895),
    },
    Undyne = {
        displayName = "Undyne Ultra",
        bossName = "UndyneULTRA",
        walk = true,
        cframe = CFrame.new(-2425.594482, 533.914124, -588.212769),
    },
    OffHead = {
        displayName = "Off Head",
        bossName = "OOF Head",
        cframe = CFrame.new(-2443.704346, 533.914124, -443.532684),
        offHeadDeathBySlot = true,
    },
    Bob = {
        displayName = "Bob",
        bossName = "Bob",
        cframe = CFrame.new(-8357.225586, 1256.586548, -860.260864),
    },
    Hyperdust = {
        displayName = "Hyperdust",
        bossName = "HyperDT Sans",
        walk = true,
        cframe = CFrame.new(-2403.167236, 533.914124, -572.825500),
    },
    Outertale = {
        displayName = "Outertale",
        bossName = "OuterSans",
        walk = true,
        cframe = CFrame.new(-2383.733398, 533.914124, -578.871338),
    },
}

local RESET_RUSH_PORTAL = CFrame.new(2568.133789, 279.970581, 131.539795)
local FURTHER_SANS_POS = CFrame.new(-2473.444092, 763.414124, -587.970825)

--==================================================
-- STATE
--==================================================

local running = false
local autoHealEnabled = true
local allowReset = false
local useSlot5Enabled = true
local useSlot2Enabled = true
local healing = false
local healReady = true
local nextHealAt = 0
local nextHeal4At = 0
local actionBusy = false
local sessionResets = 0
local lastKnownReset = nil

--==================================================
-- CLEANUP OLD GUI
--==================================================

pcall(function()
    for _, parent in ipairs({ player:FindFirstChild("PlayerGui"), game:GetService("CoreGui") }) do
        if parent then
            local old = parent:FindFirstChild("UnwaveringAutoResetGui")
            if old then
                old:Destroy()
            end
        end
    end
end)

--==================================================
-- HELPERS
--==================================================

local function getLeaderstat(name)
    local ls = player:FindFirstChild("leaderstats")
    local val = ls and ls:FindFirstChild(name)
    return val and tonumber(val.Value) or 0
end

local function getLevel()
    return getLeaderstat("LV")
end

local function getTP()
    return getLeaderstat("TP")
end

local function getResetCount()
    return getLeaderstat("Reset")
end

local function getCharParts()
    local char = player.Character
    if not char then
        return nil, nil, nil
    end
    local hrp = char:FindFirstChild("HumanoidRootPart")
    local hum = char:FindFirstChildOfClass("Humanoid")
    if not hrp or not hum or hum.Health <= 0 then
        return nil, nil, nil
    end
    return char, hrp, hum
end

local function waitForLivingChar()
    while running do
        local char, hrp, hum = getCharParts()
        if char and hrp and hum then
            return char, hrp, hum
        end
        task.wait(0.25)
    end
    return nil, nil, nil
end

local function teleportTo(cf)
    local _, hrp = getCharParts()
    if hrp then
        hrp.CFrame = cf
        hrp.AssemblyLinearVelocity = Vector3.zero
    end
end

-- portala yuruyerek git; false donerse isinlanilir
local function walkTo(cf)
    local _, root, hum = getCharParts()
    if not root then return false end

    local target = cf.Position
    local function flatDistance(r)
        return Vector3.new(target.X - r.Position.X, 0, target.Z - r.Position.Z).Magnitude
    end

    if flatDistance(root) > 200 then return false end

    local startedAt = os.clock()
    local lastPos, lastCheck = root.Position, os.clock()

    while running do
        _, root, hum = getCharParts()
        if not root then return false end

        local distance = flatDistance(root)
        -- vardi ya da portal karakteri arenaya aldi
        if distance < 3 or distance > 200 then return true end
        if os.clock() - startedAt > 25 then return false end

        hum:MoveTo(target)

        if os.clock() - lastCheck >= 1 then
            if (root.Position - lastPos).Magnitude < 1 then
                hum.Jump = true
            end
            lastPos, lastCheck = root.Position, os.clock()
        end

        task.wait(0.1)
    end

    return false
end

local function pressKey(keyCode)
    pcall(function()
        VIM:SendKeyEvent(true, keyCode, false, game)
        task.wait(0.05)
        VIM:SendKeyEvent(false, keyCode, false, game)
    end)
end

local function centerClick()
    pcall(function()
        local cam = workspace.CurrentCamera
        if not cam then
            return
        end
        local vp = cam.ViewportSize
        local x, y = vp.X / 2, vp.Y / 2
        VIM:SendMouseButtonEvent(x, y, 0, true, game, 1)
        task.wait(0.03)
        VIM:SendMouseButtonEvent(x, y, 0, false, game, 1)
    end)
end

local function activateCurrentTool()
    local char = player.Character
    if char then
        local tool = char:FindFirstChildOfClass("Tool")
        if tool then
            pcall(function()
                tool:Activate()
            end)
        end
    end
    centerClick()
end

local function equipSlot1()
    local c=player.Character
    local t=c and c:FindFirstChildOfClass("Tool")
    local slot=t and t:FindFirstChild("Hotbar")
    if slot and tonumber(slot.Value)==1 then return end
    pressKey(Enum.KeyCode.One)
end

local function useSlot5Special()
    if not useSlot5Enabled then
        return
    end
    pressKey(Enum.KeyCode.Five)
    task.wait(0.2)
    activateCurrentTool()
    task.wait(0.8)
    equipSlot1()
end

local function useSlot2Weapon()
    if not useSlot2Enabled or healing then
        return
    end
    pressKey(Enum.KeyCode.Two)
    task.wait(0.15)
    activateCurrentTool()
    task.wait(0.2)
    equipSlot1()
end

--==================================================
-- AUTO HEAL (SLOT 3)
--==================================================

-- Hotbar secimini dogrula. Ayni tusa ikinci kez basma.
local slotKeys={
    [1]=Enum.KeyCode.One,[2]=Enum.KeyCode.Two,[3]=Enum.KeyCode.Three,
    [4]=Enum.KeyCode.Four,[5]=Enum.KeyCode.Five,[6]=Enum.KeyCode.Six,[7]=Enum.KeyCode.Seven
}
local function selectedSlot(n)
    local c=player.Character
    local t=c and c:FindFirstChildOfClass("Tool")
    local h=t and t:FindFirstChild("Hotbar")
    return h and tonumber(h.Value)==n
end
local function selectSlot(n, keepGoing)
    if not slotKeys[n] or not keepGoing() then return false end
    if selectedSlot(n) then return true end
    pressKey(slotKeys[n])
    local deadline=os.clock()+0.75
    repeat
        if selectedSlot(n) then return true end
        task.wait(0.03)
    until not keepGoing() or os.clock()>=deadline
    local c,_,hum=getCharParts()
    local pack=player:FindFirstChildOfClass("Backpack")
    if c and hum and pack and keepGoing() then
        for _,t in ipairs(pack:GetChildren()) do
            local h=t:IsA("Tool") and t:FindFirstChild("Hotbar")
            if h and tonumber(h.Value)==n then
                hum:EquipTool(t)
                local untilAt=os.clock()+0.3
                repeat
                    if selectedSlot(n) then return true end
                    task.wait(0.03)
                until not keepGoing() or os.clock()>=untilAt
                break
            end
        end
    end
    return selectedSlot(n) and true or false
end
local function healthPercent()
    local _,_,hum=getCharParts()
    if hum and hum.MaxHealth>0 then return 100*hum.Health/hum.MaxHealth end
    return nil
end
local function motorActive()
    return running and screenGui.Parent~=nil
end
local function useItemSlot(n,keepGoing)
    if not selectSlot(n,keepGoing) or not keepGoing() or not selectedSlot(n) then return false end
    activateCurrentTool()
    return true
end
local function returnToSword(keepGoing)
    if keepGoing() then selectSlot(1,keepGoing) end
end

-- Heal is priority 4 at 30%, 3 at 50%. Cooldown for slot 3 follows the old script.
task.spawn(function()
    while screenGui.Parent do
        task.wait(0.2)
        if motorActive() and autoHealEnabled and not healing and not actionBusy then
            local hp=healthPercent()
            local n=nil
            if hp and hp<=30 and os.clock()>=nextHeal4At then n=4
            elseif hp and hp<=50 and os.clock()>=nextHealAt then n=3 end
            if n then
                healing=true
                local ok,used=pcall(function()
                    local result=useItemSlot(n,motorActive)
                    if result then task.wait(0.3) end
                    returnToSword(motorActive)
                    return result
                end)
                healing=false
                if ok and used then
                    Log.add(n.." ile can doldurdu")
                    if n==4 then nextHeal4At=os.clock()+5
                    else nextHealAt=os.clock()+120 end
                elseif not ok then
                    warn("[Heal] "..tostring(used))
                end
            end
        end
    end
end)

-- CODE (6): karakterde "C.O.D.E Boosts" yoksa ac (olum, reset, yeniden giris)
local function codeWanted()
    return screenGui.Parent~=nil and (running or activeFarm~=nil)
end
task.spawn(function()
    local seen,seenAt,nextTry=nil,0,0
    while screenGui.Parent do
        task.wait(0.5)
        local c,root,hum=getCharParts()
        if c~=seen then seen,seenAt,nextTry=c,os.clock(),0 end
        local pg=player:FindFirstChild("PlayerGui")
        local dlg=pg and pg:FindFirstChild("Dialogue")
        local cg=dlg and dlg:FindFirstChild("CanvasGroup")
        if codeWanted() and c and root and hum and hum.Health>0 and not (cg and cg.Visible)
            and not (running and getLevel()<XP_PHASE_TARGET_LV)
            and os.clock()-seenAt>=2 and os.clock()>=nextTry
            and not healing and not actionBusy and not slotBusy
            and not c:FindFirstChild("C.O.D.E Boosts") then
            local pack=player:FindFirstChildOfClass("Backpack")
            local tool=c:FindFirstChild("C.O.D.E") or (pack and pack:FindFirstChild("C.O.D.E"))
            local slot=tool and tool:FindFirstChild("Hotbar")
            if slot then
                actionBusy,slotBusy=true,true
                local ok,err=pcall(function()
                    if useItemSlot(tonumber(slot.Value),codeWanted) then
                        local untilAt=os.clock()+2
                        repeat task.wait(0.2) until c:FindFirstChild("C.O.D.E Boosts") or os.clock()>=untilAt
                    end
                    returnToSword(codeWanted)
                end)
                actionBusy,slotBusy=false,false
                if not ok then warn("[Code] "..tostring(err)) end
                if c:FindFirstChild("C.O.D.E Boosts") then
                    Log.add("6'ya bastı, C.O.D.E açıldı","#c4b5fd")
                else
                    nextTry=os.clock()+3
                end
            end
        end
    end
end)

-- Hub ile paylasilan durum
local toggleBtn={Text="BASLAT (OFF)"}
local function setStatus(msg)
    hubStatus("Auto Reset: "..msg)
end
--==================================================
-- PHASE 1: LV < 305 (XP CAPSULE L)
--==================================================

local function getXpCapsuleLCount()
    local ing = player:FindFirstChild("Ingredients")
    local cap = ing and ing:FindFirstChild("XP Capsule L")
    return cap and tonumber(cap.Value) or 0
end

local function craftXpCapsuleL()
    local ok = pcall(function()
        ReplicatedStorage.GameRemotes.Craft:FireServer("XP Capsule L", "Book of Experience")
    end)
    return ok
end

local function clickDialogueOption(optionText)
    local pg = player:FindFirstChild("PlayerGui")
    local dlg = pg and pg:FindFirstChild("Dialogue")
    local cg = dlg and dlg:FindFirstChild("CanvasGroup")
    local fOpts = cg and cg:FindFirstChild("fOpts")
    if not fOpts then
        return false
    end

    for _, btn in ipairs(fOpts:GetChildren()) do
        if btn:IsA("TextButton") and btn.Visible and btn.Text == optionText then
            if typeof(firesignal) == "function" then
                pcall(function()
                    firesignal(btn.MouseButton1Click)
                end)
            else
                local pos = btn.AbsolutePosition + (btn.AbsoluteSize / 2)
                VIM:SendMouseButtonEvent(pos.X, pos.Y, 0, true, game, 1)
                task.wait(0.04)
                VIM:SendMouseButtonEvent(pos.X, pos.Y, 0, false, game, 1)
            end
            return true
        end
    end
    return false
end

local xpFails = 0

local function useXpCapsuleLAtNpc()
    local furtherSans = workspace:FindFirstChild("QuestNPC") and workspace.QuestNPC:FindFirstChild("FurtherSans")
    local questP = furtherSans and furtherSans:FindFirstChild("QuestP")
    local proxP = questP and questP:FindFirstChild("ProxP")

    local function dialogueOpen()
        local pg = player:FindFirstChild("PlayerGui")
        local dlg = pg and pg:FindFirstChild("Dialogue")
        local cg = dlg and dlg:FindFirstChild("CanvasGroup")
        return cg ~= nil and cg.Visible
    end

    local function inCombat()
        local c = player.Character
        local v = c and c:FindFirstChild("OnCombat")
        return v ~= nil and v.Value
    end

    local function respawn(reason)
        Log.add("⚠ " .. reason .. ", karakter yeniden doğuruluyor", "#ff6b6b")
        local c = player.Character
        if c then
            c:BreakJoints()
        end
        task.wait(8)
    end

    local opened = dialogueOpen()

    if not opened then
        -- oyun seni savasta sayarsa NPC konusmayi acmaz
        local untilAt = os.clock() + 10
        while running and inCombat() and os.clock() < untilAt do
            setStatus("Savastan cikmasi bekleniyor...")
            task.wait(0.5)
        end
        if not running then return end
        if inCombat() then
            respawn("Savaşta görünüyorsun, NPC konuşmuyor")
            return
        end

        local targetCf = FURTHER_SANS_POS
        if furtherSans and furtherSans:FindFirstChild("Head") then
            targetCf = furtherSans.Head.CFrame * CFrame.new(0, 0, 4)
        end
        teleportTo(targetCf)
        task.wait(0.4)

        if proxP and typeof(fireproximityprompt) == "function" then
            pcall(function()
                fireproximityprompt(proxP)
            end)
        else
            pressKey(Enum.KeyCode.E)
        end
    end

    -- XP ancak konusma BITINCE verilir: kapanana kadar ilerlet
    local started = os.clock()
    local chose = false

    while running and os.clock() - started < 15 do
        if dialogueOpen() then
            opened = true
            if not chose and clickDialogueOption("Break Capsule L") then
                chose = true
                task.wait(0.5)
            elseif not chose and clickDialogueOption("About XP Capsules") then
                task.wait(0.5)
            else
                centerClick()
                task.wait(0.35)
            end
        else
            if opened or os.clock() - started > 3 then break end
            task.wait(0.2)
        end
    end

    if not running then return end

    if dialogueOpen() then
        Log.add("⚠ NPC konuşması takıldı, sıfırlanıyor", "#ff6b6b")
        pcall(function()
            firesignal(ReplicatedStorage.GameRemotes.DoDialogue.OnClientEvent)
        end)
        task.wait(1)
    end

    if opened then
        xpFails = 0
    else
        xpFails += 1
        if xpFails >= 3 then
            xpFails = 0
            respawn("NPC konuşması açılmadı")
        end
    end

    task.wait(0.5)
end

local function runXpCapsulePhase()
    while running and getLevel() < XP_PHASE_TARGET_LV do
        waitForLivingChar()
        if not running then
            return
        end

        if getXpCapsuleLCount() < 1 then
            local ing=player:FindFirstChild("Ingredients")
            local iro=ing and ing:FindFirstChild("Irozinc")
            if getLeaderstat("Gold")<500000 or not iro or tonumber(iro.Value)<1 then
                running=false
                toggleBtn.Text="BASLAT (OFF)"
                setStatus("Craft icin Gold / Irozinc yetersiz. Durduruldu.")
                return
            end
            setStatus("XP Capsule L craftlaniyor...")
            craftXpCapsuleL()
            task.wait(0.5)
            if getXpCapsuleLCount() >= 1 then
                Log.add("XP Capsule L craftladı", "#22d3ee")
            end
        end

        if getXpCapsuleLCount() >= 1 then
            setStatus(string.format("XP NPC'de Capsule L kullaniliyor (LV: %d/305)", getLevel()))
            local before = getLevel()
            useXpCapsuleLAtNpc()
            task.wait(0.6)
            if getLevel() > before then
                Log.capsule(before, getLevel())
            end
        else
            setStatus("XP Capsule L craftlanamadi, tekrar deneniyor...")
            task.wait(1.5)
        end
    end
end

--==================================================
-- BOSS DETECTION & COMBAT
--==================================================

local function getBossRoot(model)
    return model:FindFirstChild("HumanoidRootPart")
        or model:FindFirstChild("Torso")
        or model:FindFirstChild("UpperTorso")
        or model:FindFirstChild("Head")
        or model:FindFirstChildWhichIsA("BasePart")
end

local function isBossAlive(model)
    if not model or not model.Parent then
        return false
    end
    local hum = model:FindFirstChildOfClass("Humanoid")
    if hum then
        return hum.Health > 0
    end
    return true
end

local function findBossInActiveBosses(bossName, prefixMatch)
    local active = workspace:FindFirstChild("ActiveBosses")
    if not active then
        return nil
    end

    for _, slot in ipairs(active:GetChildren()) do
        local bossesFolder = slot:FindFirstChild("Bosses")
        if bossesFolder then
            for _, desc in ipairs(bossesFolder:GetDescendants()) do
                if desc:IsA("Model") then
                    local matched = prefixMatch
                        and desc.Name:sub(1, #bossName) == bossName
                        or (desc.Name == bossName)
                    if matched and isBossAlive(desc) then
                        return desc
                    end
                end
            end
        end
    end
    return nil
end

local function findOffHeadSlot()
    local active = workspace:FindFirstChild("ActiveBosses")
    if not active then
        return nil
    end
    for _, slot in ipairs(active:GetChildren()) do
        local bossesFolder = slot:FindFirstChild("Bosses")
        if bossesFolder then
            for _, desc in ipairs(bossesFolder:GetDescendants()) do
                if desc:IsA("Model") and desc.Name:lower() == "oof head" then
                    return slot
                end
            end
        end
    end
    return nil
end

local function stickToBossAndFight(bossModel, statusPrefix, stopCheckFn)
    useSlot5Special()
    equipSlot1()

    local lastSecondUse = tick()
    local lastAttack = 0

    while running and isBossAlive(bossModel) do
        if stopCheckFn and stopCheckFn() then
            return
        end

        local _, hrp = getCharParts()
        local bossRoot = getBossRoot(bossModel)

        if hrp and bossRoot then
            local targetPos = (bossRoot.CFrame * CFrame.new(0, 0, ATTACK_DISTANCE)).Position
            hrp.CFrame = CFrame.lookAt(targetPos, bossRoot.Position)
            hrp.AssemblyLinearVelocity = Vector3.zero
        end

        local hasForceField = bossModel:FindFirstChildOfClass("ForceField") ~= nil
        if not healing then
            if (tick() - lastSecondUse >= SECOND_WEAPON_INTERVAL) or (hasForceField and tick() - lastSecondUse >= 3) then
                lastSecondUse = tick()
                useSlot2Weapon()
            end

            if tick() - lastAttack >= 0.10 then
                lastAttack = tick()
                activateCurrentTool()
            end
        end

        local hum = bossModel:FindFirstChildOfClass("Humanoid")
        if hum then
            setStatus(string.format("%s | HP: %.0f", statusPrefix, hum.Health))
        else
            setStatus(statusPrefix)
        end

        task.wait(0.05)
    end
end

--==================================================
-- PHASE 2: LV 305 -> 6000 (BOSS FARM)
--==================================================

local function getBossKeyForLevel(lv)
    if lv >= 5500 then
        return "Outertale"
    elseif lv >= 4900 then
        return "Hyperdust"
    elseif lv >= 3985 then
        return "Bob"
    elseif lv >= 3250 then
        return "OffHead"
    elseif lv >= 1600 then
        return "Undyne"
    elseif lv >= 305 then
        return "Susportal"
    end
    return nil
end

local function runBossFarmPhase()
    local enteredKey, enteredCharacter = nil, nil
    local nextFightAt, lastEntryAt = 0, -math.huge
    while running and getLevel() >= XP_PHASE_TARGET_LV and getLevel() < TARGET_RESET_LV do
        local char, root = waitForLivingChar()
        if not running or not char or not root then return end
        local key = getBossKeyForLevel(getLevel())
        if not key then return end
        local cfg = PORTALS[key]
        local boss = findBossInActiveBosses(cfg.bossName, false)
        -- Oyun arena disina geri gonderdiyse yeniden portala gir.
        -- Arena icindeyken veya boss hayattayken hareket etme.
        local outsideArena = (root.Position - cfg.cframe.Position).Magnitude < 1200
        local newEntry = enteredKey ~= key or enteredCharacter ~= char
        local reenter = not boss and outsideArena and os.clock() - lastEntryAt > 15
        if newEntry and boss then
            enteredKey, enteredCharacter = key, char
        end
        if os.clock() >= nextFightAt and ((newEntry and not boss) or reenter) then
            setStatus(cfg.displayName .. " portalina gidiliyor...")
            Log.add(cfg.displayName .. " portalına gidiyor")
            if not (cfg.walk and walkTo(cfg.cframe)) then
                if not running then return end
                teleportTo(cfg.cframe)
            end
            task.wait(0.25)
            if not running then return end
            pressKey(Enum.KeyCode.W)
            enteredKey, enteredCharacter = key, char
            lastEntryAt = os.clock()
            task.wait(0.5)
        elseif os.clock() < nextFightAt then
            setStatus(cfg.displayName .. " | Bekleme | Sabit konum")
            task.wait(0.2)
        elseif not boss then
            setStatus(cfg.displayName .. " bekleniyor | Sabit konum")
            task.wait(0.4)
        else
            local slot = cfg.offHeadDeathBySlot and findOffHeadSlot() or nil
            stickToBossAndFight(boss, cfg.displayName, function()
                return getLevel() >= TARGET_RESET_LV
                    or (slot ~= nil and not slot:FindFirstChild("Bosses"))
            end)
            nextFightAt = os.clock() + 5.5
        end
    end
end

--==================================================
-- PHASE 3: LV >= 6000 & TP >= 70 (RESET BOSS RUSH)
--==================================================

local function findNearestBossInActiveBosses(fromPos)
    local active = workspace:FindFirstChild("ActiveBosses")
    if not active then
        return nil
    end

    local closest, closestDist = nil, math.huge
    for _, slot in ipairs(active:GetChildren()) do
        local bossesFolder = slot:FindFirstChild("Bosses")
        if bossesFolder then
            for _, desc in ipairs(bossesFolder:GetDescendants()) do
                if desc:IsA("Model") and desc.Name ~= "Dummy" and isBossAlive(desc) then
                    local root = getBossRoot(desc)
                    if root then
                        local d = (root.Position - fromPos).Magnitude
                        if d < closestDist and d < 350 then
                            closest = desc
                            closestDist = d
                        end
                    end
                end
            end
        end
    end
    return closest
end

local evadeDuringIntermission
local rushSevenAt = 0 -- rush boyunca tek 7 sayaci
local function runResetBossRushPhase()
    rushSevenAt = 0
    local startReset = getResetCount()
    setStatus("Reset Boss Rush portalina gidiliyor...")
    Log.add("Reset Rush portalına gidiyor")

    waitForLivingChar()
    if not running then
        return
    end

    teleportTo(RESET_RUSH_PORTAL)
    task.wait(0.3)
    pressKey(Enum.KeyCode.W)
    task.wait(2.5)

    local rushStart = tick()
    local lastBossName, lastBossAt = nil, 0
    local usedInitialSlot5 = false
    local enteredAt = os.clock()

    while running do
        if getResetCount() > startReset or getLevel() < XP_PHASE_TARGET_LV then
            sessionResets += 1
            setStatus("RESET BASARILI! Yeni donguye geciliyor...")
            task.wait(2.5)
            return
        end

        local _, currentRoot = getCharParts()
        if not currentRoot then
            waitForLivingChar()
            return
        end
        local _, hrp = waitForLivingChar()
        if not running or not hrp then
            return
        end

        local boss = findNearestBossInActiveBosses(hrp.Position)
        if boss then

            lastBossName=boss.Name
            stickToBossAndFight(boss, "Reset Rush: " .. boss.Name, function()
                return getResetCount() > startReset or getLevel() < XP_PHASE_TARGET_LV
            end, true)
            lastBossAt=os.clock()
            rushStart=tick() -- 10 dk siniri sadece boss gorunmeyen sureyi saysin
            task.wait(0.5)
        else
            -- Rush hic baslamadiysa (lobiye geri atildiysa) portala tekrar git
            if not lastBossName and hrp.Position.Y < 2000 and os.clock() - enteredAt > 15 then
                setStatus("Reset Rush baslamadi, portala tekrar gidiliyor...")
                Log.add("Rush başlamadı, portala tekrar gidiyor")
                teleportTo(RESET_RUSH_PORTAL)
                task.wait(0.3)
                pressKey(Enum.KeyCode.W)
                task.wait(2.5)
                enteredAt = os.clock()
                continue
            end

            -- Either waiting for next boss wave or in X Gaster hand dodge phase
            setStatus("Reset Rush: Sonraki dalga / Special Attack bekleniyor...")
            if tick() - rushStart > 600 then
                setStatus("Reset Rush zaman asimi, tekrar deneniyor...")
                return
            end
            if evadeDuringIntermission then evadeDuringIntermission(false) end
            task.wait(0.04)
        end
    end
end

--==================================================

-- Reset Rush: sadece Boss1..Boss9 hedefleri.
local oldFind = findBossInActiveBosses
findBossInActiveBosses = function(name, prefix)
    local _,r = getCharParts()
    local a = workspace:FindFirstChild("ActiveBosses")
    if not r or not a then return nil end
    local best,dist = nil,200
    for _,slot in ipairs(a:GetChildren()) do
        local folder = slot:FindFirstChild("Bosses")
        if folder then
            for _,m in ipairs(folder:GetDescendants()) do
                local mn,want=m.Name:lower(),name:lower() -- oyunda "OOF head"
                if m:IsA("Model") and (mn==want or (prefix and mn:sub(1,#want)==want)) then
                    local h=m:FindFirstChildOfClass("Humanoid")
                    local q=h and h.Health>0 and getBossRoot(m)
                    local d=q and (q.Position-r.Position).Magnitude
                    if d and d<dist then best,dist=m,d end
                end
            end
        end
    end
    return best
end
local rushCandidate=nil
local nextRushScan=0
findNearestBossInActiveBosses = function(pos)
    if rushCandidate and rushCandidate.Parent and isBossAlive(rushCandidate) then
        local q=getBossRoot(rushCandidate)
        if q and (q.Position-pos).Magnitude<200 then return rushCandidate end
    end
    if os.clock()<nextRushScan then return nil end
    nextRushScan=os.clock()+0.35
    local a=workspace:FindFirstChild("ActiveBosses")
    local best,dist=nil,200
    for _,slot in ipairs(a and a:GetChildren() or {}) do
        local folder=slot:FindFirstChild("Bosses")
        if folder then
            for _,h in ipairs(folder:GetDescendants()) do
                if h:IsA("Humanoid") and h.Name=="Enemy" and h.Health>0
                    and h.Parent:IsA("Model") and h.Parent.Name:match("^Boss[1-9]$") then
                    local q=getBossRoot(h.Parent)
                    local d=q and (q.Position-pos).Magnitude
                    if d and d<dist then best,dist=h.Parent,d end
                end
            end
        end
    end
    rushCandidate=best
    return best
end

local debris = {}
local function registerDebris(v)
    local folder=workspace:FindFirstChild("DebrisHolder")
    if folder and v:IsA("BasePart") and v:IsDescendantOf(folder) then
        debris[v]={pos=v.Position,t=os.clock(),born=os.clock(),vel=Vector3.zero}
    end
end
local debrisConnection
local function bindDebris(folder)
    if debrisConnection then debrisConnection:Disconnect() end
    table.clear(debris)
    if not folder then return end
    for _,v in ipairs(folder:GetDescendants()) do registerDebris(v) end
    debrisConnection=folder.DescendantAdded:Connect(registerDebris)
end
bindDebris(workspace:FindFirstChild("DebrisHolder"))
local debrisFolderConnection=workspace.ChildAdded:Connect(function(v)
    if v.Name=="DebrisHolder" then bindDebris(v) end
end)
screenGui.Destroying:Connect(function()
    if debrisConnection then debrisConnection:Disconnect() end
    debrisFolderConnection:Disconnect()
    table.clear(debris)
end)
local function boxDist(p,v)
    local q=p.CFrame:PointToObjectSpace(v)
    local h=p.Size*0.5
    return (q-Vector3.new(math.clamp(q.X,-h.X,h.X),math.clamp(q.Y,-h.Y,h.Y),math.clamp(q.Z,-h.Z,h.Z))).Magnitude
end
local function friendlyEffect(part)
    local a=part
    while a and a~=workspace do
        local owner=a:FindFirstChild("vPlayer")
        if owner and owner:IsA("ObjectValue") and owner.Value then
            local v=owner.Value
            if v==player or v==player.Character or v:IsDescendantOf(player) then return true end
            if player.Character and v:IsDescendantOf(player.Character) then return true end
            return false
        end
        a=a.Parent
    end
    -- Bu iki yerel efekt bazen sahip etiketi olmadan olusturuluyor.
    local n=part.Name:lower()
    return n=="thevoid" or n=="meleeslash"
end
local function sampleThreats(pos)
    local now=os.clock()
    local list={}
    for part,info in pairs(debris) do
        if not part.Parent then debris[part]=nil
        else
            local dt=now-info.t
            local vel=part.AssemblyLinearVelocity
            if dt>0.001 and dt<0.3 then
                local measured=(part.Position-info.pos)/dt
                if measured.Magnitude>vel.Magnitude then vel=measured end
            end
            info.pos,info.t=part.Position,now
            if vel.Magnitude>1500 then vel=Vector3.zero end
            if (part.Position-pos).Magnitude <= 250+part.Size.Magnitude*0.5
                and (vel.Magnitude>1 or now-info.born<1.5)
                and boxDist(part,pos)<250 and not friendlyEffect(part) then
                table.insert(list,{part=part,vel=vel})
            end
        end
    end
    return list
end
local function threatScore(list,pos)
    local score=0
    for _,v in ipairs(list) do
        for _,t in ipairs({0,0.1,0.2,0.35,0.5,0.7}) do
            local d=boxDist(v.part,pos-v.vel*t)
            if d<12 then score=score+(12-d)*(1-t) end
        end
    end
    return score
end
local lastIntermissionBlink=0
evadeDuringIntermission=function(force)
    local _,r=getCharParts()
    if not r then return end
    local now=os.clock()
    local list=sampleThreats(r.Position)
    local danger=threatScore(list,r.Position)
    if (danger<=0 and not force) or now-lastIntermissionBlink<0.45 then return end
    local rp=RaycastParams.new()
    rp.FilterType=Enum.RaycastFilterType.Exclude
    rp.FilterDescendantsInstances={player.Character,workspace:FindFirstChild("DebrisHolder")}
    rp.RespectCanCollide=true
    local best,score=nil,force and math.huge or danger
    for i=0,15 do
        local a=i*math.pi*2/16
        local p=r.Position+Vector3.new(math.cos(a),0,math.sin(a))*75
        local floor=workspace:Raycast(p+Vector3.new(0,8,0),Vector3.new(0,-30,0),rp)
        if floor and math.abs(floor.Position.Y+3-r.Position.Y)<8 then
            local dest=Vector3.new(p.X,floor.Position.Y+3,p.Z)
            local sc=threatScore(list,dest)
            if sc<=0 and sc<score and not workspace:Raycast(dest,Vector3.new(0,3,0),rp) then best,score=dest,sc end
        end
    end
    if best then
        r.CFrame=CFrame.new(best)*r.CFrame.Rotation
        r.AssemblyLinearVelocity=Vector3.zero
        lastIntermissionBlink=now
    end
end
local nextSecondAt=0
-- Normal farm ve Reset Rush ayni tusleri kullanir. Hareket yalnizca rush=true iken acilir.
stickToBossAndFight=function(boss,prefix,stopCheck,rush)
    local alive=true
    local shieldReadyAt=os.clock()+5.5
    local pending5=true
    local corePos,coreAt=nil,-10 -- Rush: Pocket Core'un birakildigi yer
    local sevenAt=math.huge -- 7 normal bosslarda yok
    if rush==true then
        if rushSevenAt==0 then rushSevenAt=os.clock()+20 end
        sevenAt=rushSevenAt
    end
    local lastBlink,lastReturn,lastDamage=-10,-10,-10
    local _,_,initialHum=getCharParts()
    local lastHp=initialHum and initialHum.Health or 0
    local attackCount=0
    local state="Kalkan bekleniyor"
    local fightName=(prefix:gsub("^Reset Rush: ","Rush "))
    local fightStart,lastSlot=os.clock(),nil
    Log.add(fightName.." fight'ına girdi")
    local function valid()
        return alive and motorActive() and isBossAlive(boss) and (not stopCheck or not stopCheck())
    end
    local function target()
        if not boss.Parent then return nil end
        local q=getBossRoot(boss)
        return q and q:IsA("BasePart") and q or nil
    end
    local function close()
        local _,r=getCharParts()
        local q=target()
        return r and q and (q.Position-r.Position).Magnitude<=5.5
    end
    local function aim()
        local q=target()
        local cam=workspace.CurrentCamera
        if q and cam and (q.Position-cam.CFrame.Position).Magnitude>0.01 then
            cam.CFrame=CFrame.lookAt(cam.CFrame.Position,q.Position)
        end
    end
    local function moveRush()
        if rush~=true then return end
        local c,r,hum=getCharParts()
        local q=target()
        if not c or not r or not hum or not q then return end
        local now=os.clock()
        if hum.Health<lastHp then lastDamage=now end
        lastHp=hum.Health
        local pos=r.Position
        local threats=sampleThreats(pos)
        local danger=threatScore(threats,pos)
        local damaged=now-lastDamage<0.3
        local rp=RaycastParams.new()
        rp.FilterType=Enum.RaycastFilterType.Exclude
        local exclude={c,boss}
        local debrisFolder=workspace:FindFirstChild("DebrisHolder")
        if debrisFolder then table.insert(exclude,debrisFolder) end
        rp.FilterDescendantsInstances=exclude
        rp.RespectCanCollide=true
        local function landing(point,y)
            local floor=workspace:Raycast(Vector3.new(point.X,y+8,point.Z),Vector3.new(0,-30,0),rp)
            if not floor then return nil end
            local dest=Vector3.new(point.X,floor.Position.Y+3,point.Z)
            if math.abs(dest.Y-y)>10 or workspace:Raycast(dest,Vector3.new(0,3,0),rp) then return nil end
            return dest
        end
        local function safeScore(dest)
            for _,v in ipairs(threats) do
                if v.part.Parent then
                    for _,t in ipairs({0,0.1,0.2,0.35,0.5,0.7}) do
                        if boxDist(v.part,dest-v.vel*t)<12 then return nil end
                    end
                end
            end
            return threatScore(threats,dest)
        end
        local best,score=nil,math.huge
        if (danger>35 or damaged) and now-lastBlink>=0.2 then
            for i=0,15 do
                local angle=i*math.pi*2/16
                for _,radius in ipairs({90,125}) do
                    local dest=landing(pos+Vector3.new(math.cos(angle),0,math.sin(angle))*radius,pos.Y)
                    local sc=dest and safeScore(dest)
                    if sc then
                        local cost=sc+(dest-q.Position).Magnitude*0.005
                        if cost<score then best,score=dest,cost end
                    end
                end
            end
            if best then
                r.CFrame=CFrame.new(best)*r.CFrame.Rotation
                r.AssemblyLinearVelocity=Vector3.zero
                lastBlink=now
                -- Core menzilinden (60) cikinca yok oluyor: tekrar koy
                if corePos and (best-corePos).Magnitude>58 then
                    corePos=nil
                    pending5=true
                end
            end
            return
        end
        if danger<=35 and not damaged and (pos-q.Position).Magnitude>6 and now-lastBlink>=0.35 and now-lastReturn>=0.3 then
            for i=0,11 do
                local angle=i*math.pi*2/12
                local dest=landing(q.Position+Vector3.new(math.cos(angle),0,math.sin(angle))*4.5,q.Position.Y)
                local sc=dest and safeScore(dest)
                if sc then
                    local cost=sc+(dest-pos).Magnitude*0.01
                    if cost<score then best,score=dest,cost end
                end
            end
            if best then
                r.CFrame=CFrame.new(best)*r.CFrame.Rotation
                r.AssemblyLinearVelocity=Vector3.zero
                lastReturn=now
            end
        end
    end
    -- normal boss: her fight'ta 20 sn bastan sayilir
    if rush~=true or nextSecondAt==0 then nextSecondAt=os.clock()+20 end
    task.spawn(function()
        while valid() do
            if os.clock()>=shieldReadyAt and not healing and not actionBusy then
                actionBusy=true
                local ok,err=pcall(function()
                    local special=nil
                    -- normal boss: eski kodun gibi hemen 5, mesafe sarti yok
                    if pending5 and useSlot5Enabled and (rush~=true or (close() and os.clock()-coreAt>=6)) then special=5
                    elseif os.clock()>=sevenAt then special=7 end
                    if special then
                        -- Basarisiz secim saldiriyi kilitlemesin.
                        if special==5 then
                            pending5=false
                        else
                            sevenAt=os.clock()+35
                            if rush==true then rushSevenAt=sevenAt end
                        end
                        if selectSlot(special,valid) and valid() and (rush~=true or special==7 or close()) then
                            if rush==true then aim() end
                            if special==5 and rush==true then
                                local _,root=getCharParts()
                                if root then corePos,coreAt=root.Position,os.clock() end
                            end
                            if useItemSlot(special,valid) then
                                Log.slot(special)
                                lastSlot=special
                            end
                            task.wait((special==5 and rush==true) and 0.3 or 0.8)
                        end
                        returnToSword(valid)
                    else
                        local n=1
                        if useSlot2Enabled and os.clock()>=nextSecondAt and (rush~=true or close()) then n=2 end
                        if selectSlot(n,valid) and valid() and not healing then
                            if rush==true then aim() end
                            centerClick()
                            attackCount=attackCount+1
                            state="Slot "..n.." tik "..attackCount
                            if lastSlot~=n then
                                Log.slot(n,n==1 and ", vuruyor" or nil)
                                lastSlot=n
                            end
                            if n==2 then
                                nextSecondAt=os.clock()+20
                                task.wait(0.2)
                                returnToSword(valid)
                            end
                        elseif n==2 then
                            nextSecondAt=os.clock()+2
                            returnToSword(valid)
                        end
                    end
                end)
                actionBusy=false
                if not ok then warn("[Fight] "..tostring(err)) end
            end
            task.wait(0.1)
        end
    end)
    while valid() do
        local _,r=getCharParts()
        if not r or not target() then break end
        if rush==true then
            local ok,err=pcall(moveRush)
            if not ok then warn("[Rush movement] "..tostring(err)) end
        end
        if os.clock()<shieldReadyAt then
            setStatus(prefix.." | Kalkan bekleniyor "..string.format("%.1f",shieldReadyAt-os.clock()).."s")
        else
            setStatus(prefix.." | "..state..(rush==true and " | Rush" or " | Sabit konum"))
        end
        task.wait(0.05)
    end
    alive=false
    if motorActive() and not isBossAlive(boss) then
        Log.kill(fightName,os.clock()-fightStart)
    end
end

-- MAIN LOOP
--==================================================

task.spawn(function()
    while screenGui.Parent do
        if running then
            local lv = getLevel()
            local tp = getTP()

            if lv < XP_PHASE_TARGET_LV then
                runXpCapsulePhase()
            elseif lv < TARGET_RESET_LV then
                runBossFarmPhase()
            elseif allowReset and tp >= TARGET_RESET_TP then
                runResetBossRushPhase()
            else
                setStatus(allowReset and string.format("TP yetersiz (%d/%d), bekleniyor...", tp, TARGET_RESET_TP) or "LV 6000 | Auto Reset kapali, bekleniyor")
                task.wait(2)
            end
        else
            task.wait(0.25)
        end
    end
end)

return {
    isRunning=function() return running end,
    setResetAllowed=function(on) allowReset=on == true end,
    set=function(on, resetAllowed)
        if resetAllowed ~= nil then allowReset=resetAllowed == true end
        running=on == true
        if running then
            lastKnownReset=getResetCount()
            Log.cycleStart()
            setStatus("Baslatiliyor...")
        else
            Log.cycleStop()
            setStatus("Durduruldu")
        end
    end
}

end
local resetModule=initializeIntegratedReset()
local autoResetArmed=false
local function stopSharedMotor()
    autoLevel=false
    autoResetArmed=false
    resetToggle.set(false)
    resetModule.set(false, false)
end
stopIntegratedReset=function()
    if resetModule.isRunning() or autoResetArmed or autoLevel then
        stopSharedMotor()
    end
end
screenGui.Destroying:Connect(function()
    stopSharedMotor()
    stopFarm("Hub kapatildi")
end)
resetToggle.button.MouseButton1Click:Connect(function()
    autoResetArmed=not autoResetArmed
    resetToggle.set(autoResetArmed)
    resetModule.setResetAllowed(autoResetArmed)
    if autoResetArmed then
        autoLevel=false
        stopFarm("Auto Reset starting")
        if not resetModule.isRunning() then resetModule.set(true, true) end
    elseif not autoLevel then
        resetModule.set(false, false)
    end
end)
task.spawn(function()
    while screenGui.Parent do
        if (autoLevel or autoResetArmed) and not resetModule.isRunning() then
            autoLevel=false
            autoResetArmed=false
            resetToggle.set(false)
        end
        task.wait(0.5)
    end
    resetModule.set(false, false)
end)

end -- MODERN GUI sonu

--==================================================
-- OLDURME KAYDI
--==================================================

local function registerKill(farmName)
    totalKills += 1
    Log.kill(farmConfigs[farmName].displayName)

    if kills[farmName] ~= nil then
        kills[farmName] += 1
    end
end

--==================================================
-- GUVENLI NOKTA
--==================================================

local function goSafe()
    pcall(function()
        local char = player.Character
        local root = char and char:FindFirstChild("HumanoidRootPart")

        if root then
            root.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
            root.CFrame = safePosition
        end
    end)
end

local function afterKill(config)
    if config.walk and SKIP_SAFE_ON_WALK then
        return
    end

    goSafe()
end

local function goWatercoolerSafe()
    local character = player.Character
    local root = character and character:FindFirstChild("HumanoidRootPart")

    if not root then
        warn("Could not move to the Watercooler safe position: character root was not found")
        return false
    end

    root.AssemblyLinearVelocity = Vector3.zero
    root.CFrame = watercoolerSafePosition
    return true
end

--==================================================
-- PORTALA ISINLANMA
--==================================================

local function teleportToPortal(portal, farmName)
    if activeFarm ~= farmName then
        return false
    end

    local succeeded, err = pcall(function()
        local character = player.Character

        if not character then
            character = player.CharacterAdded:Wait()
        end

        local root = character:WaitForChild("HumanoidRootPart", 10)

        if not root or activeFarm ~= farmName then
            return false
        end

        root.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
        root.CFrame = portal
        return true
    end)

    if not succeeded then
        warn("Portal teleport failed: " .. tostring(err))
        return false
    end

    return err == true
end

--==================================================
-- PORTALA YURUYEREK GITME
--==================================================

local function walkToPortal(portal, farmName)
    if activeFarm ~= farmName then
        return false
    end

    local character = player.Character
    local root = character and character:FindFirstChild("HumanoidRootPart")
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")

    if not root or not humanoid or humanoid.Health <= 0 then
        return false
    end

    local target = portal.Position
    local startFlat = Vector3.new(
        target.X - root.Position.X,
        0,
        target.Z - root.Position.Z
    )

    if startFlat.Magnitude > 200 then
        return false
    end

    local startedAt = tick()
    local lastPos = root.Position
    local lastCheck = tick()

    while activeFarm == farmName do
        character = player.Character
        root = character and character:FindFirstChild("HumanoidRootPart")
        humanoid = character and character:FindFirstChildOfClass("Humanoid")

        if not root or not humanoid or humanoid.Health <= 0 then
            return false
        end

        local flat = Vector3.new(
            target.X - root.Position.X,
            0,
            target.Z - root.Position.Z
        )

        if flat.Magnitude < 3 then
            return true
        end

        if tick() - startedAt > 25 then
            return false
        end

        humanoid:MoveTo(target)

        if tick() - lastCheck >= 1 then
            if (root.Position - lastPos).Magnitude < 1 then
                humanoid.Jump = true
            end

            lastPos = root.Position
            lastCheck = tick()
        end

        task.wait(0.1)
    end

    return false
end

--==================================================
-- UCARAK GITME (WATERCOOLER)
--==================================================

local function flyToCFrame(farmName, targetCFrame)
    local character = player.Character
    local root = character and character:FindFirstChild("HumanoidRootPart")

    if not root then
        return false, "HumanoidRootPart was not found"
    end

    local startCFrame = root.CFrame
    local distance = (targetCFrame.Position - startCFrame.Position).Magnitude
    local duration = math.max(distance / 120, 0.75)
    local startedAt = tick()

    setStatus(string.format("Flying to Watercooler; %.0f studs to target", distance))

    while true do
        if activeFarm ~= farmName then
            return false, "cancelled"
        end

        character = player.Character
        root = character and character:FindFirstChild("HumanoidRootPart")

        if not root then
            return false, "HumanoidRootPart disappeared during flight"
        end

        local alpha = math.min((tick() - startedAt) / duration, 1)
        root.CFrame = startCFrame:Lerp(targetCFrame, alpha)
        root.AssemblyLinearVelocity = Vector3.new(0, 0, 0)

        if alpha >= 1 then
            return true
        end

        RunService.Heartbeat:Wait()
    end
end

--==================================================
-- WATERCOOLER FARMI
--==================================================

local function runWatercoolerFarm(farmName, config)
    if activeFarm ~= farmName then
        return
    end

    local function waitForLivingCharacter()
        while activeFarm == farmName do
            local character = player.Character
            local humanoid = character and character:FindFirstChildOfClass("Humanoid")
            local root = character and character:FindFirstChild("HumanoidRootPart")

            if humanoid and humanoid.Health > 0 and root then
                task.wait(0.75)

                local currentCharacter = player.Character
                local currentHumanoid = currentCharacter
                    and currentCharacter:FindFirstChildOfClass("Humanoid")
                local currentRoot = currentCharacter
                    and currentCharacter:FindFirstChild("HumanoidRootPart")

                if currentCharacter == character
                    and currentHumanoid == humanoid
                    and currentHumanoid.Health > 0
                    and currentRoot == root then
                    return character, humanoid, root
                end
            else
                setStatus("Waiting for character to respawn")
                task.wait(0.1)
            end
        end

        return nil, nil, nil
    end

    local character, humanoid, root = waitForLivingCharacter()

    if not character then
        return
    end

    local entryCharacter = character
    local bossAlreadyActive = findClosestBossModel(config.bossName, root.Position) ~= nil

    if bossAlreadyActive and not watercoolerNeedsReentry then
        setStatus("Watercooler fight already active; skipping entry teleport")
    else
        setStatus("Entering the Watercooler fight")

        local succeeded, err = pcall(function()
            root.AssemblyLinearVelocity = Vector3.zero
            root.CFrame = config.bossPosition
        end)

        if not succeeded then
            warn("Watercooler position teleport failed: " .. tostring(err))
            farmNeedsTeleport = true
            setStatus("Could not reach the Watercooler position")
            task.wait(1)
            return
        end

        watercoolerNeedsReentry = false
    end

    if activeFarm ~= farmName then
        return
    end

    task.wait(0.5)

    character, humanoid, root = waitForLivingCharacter()

    if not character then
        return
    end

    if activeFarm == farmName and character ~= entryCharacter then
        setStatus("Respawn detected; re-entering the Watercooler fight")

        local reentrySucceeded, reentryError = pcall(function()
            root.AssemblyLinearVelocity = Vector3.zero
            root.CFrame = config.bossPosition
        end)

        if not reentrySucceeded then
            warn("Watercooler re-entry after respawn failed: " .. tostring(reentryError))
            watercoolerNeedsReentry = true
            farmNeedsTeleport = true
            return
        end

        watercoolerNeedsReentry = false
    end

    setStatus("At Watercooler; waiting 3 seconds before approaching the active boss")

    for _ = 1, 30 do
        if activeFarm ~= farmName then
            return
        end

        task.wait(0.1)
    end

    if activeFarm ~= farmName then
        return
    end

    setStatus("Searching all slots for the nearest Watercooler")

    local targetBoss = nil

    while activeFarm == farmName and not targetBoss do
        character = player.Character
        root = character and character:FindFirstChild("HumanoidRootPart")

        if root then
            targetBoss = findClosestBossModel(config.bossName, root.Position)
        end

        if not targetBoss then
            task.wait(0.2)
        end
    end

    if activeFarm ~= farmName then
        return
    end

    local function getBossApproachCFrame(boss)
        local bossPosition = getWatercoolerPartPosition(boss, {"Hitbox", "Torso", "Head"})
        local currentCharacter = player.Character
        local currentRoot = currentCharacter
            and currentCharacter:FindFirstChild("HumanoidRootPart")

        if not currentRoot then
            return nil
        end

        local horizontalDirection = Vector3.new(
            bossPosition.X - currentRoot.Position.X,
            0,
            bossPosition.Z - currentRoot.Position.Z
        )

        if horizontalDirection.Magnitude <= 0.01 then
            horizontalDirection = Vector3.new(
                boss:GetPivot().LookVector.X,
                0,
                boss:GetPivot().LookVector.Z
            )
        end

        if horizontalDirection.Magnitude <= 0.01 then
            horizontalDirection = Vector3.new(1, 0, 0)
        end

        local cornerDirection = CFrame.Angles(0, math.rad(45), 0)
            :VectorToWorldSpace(-horizontalDirection.Unit)
        local approachOffset = cornerDirection * 90

        local approachPosition = bossPosition
            + Vector3.new(0, 12, 0)
            + approachOffset

        local aimPosition = getWatercoolerAimPosition(boss)
        local horizontalAimPosition = Vector3.new(
            aimPosition.X,
            approachPosition.Y,
            aimPosition.Z
        )

        return CFrame.lookAt(approachPosition, horizontalAimPosition)
    end

    local function flyToBossApproach(boss)
        local currentCharacter = player.Character
        local currentRoot = currentCharacter
            and currentCharacter:FindFirstChild("HumanoidRootPart")

        if not currentRoot then
            return false, "HumanoidRootPart was not found"
        end

        if not isBossModelActive(boss) then
            return false, "boss disappeared during approach"
        end

        setStatus("Rising before flying diagonally to the Watercooler corner")

        local verticalTarget = CFrame.new(
            currentRoot.Position + Vector3.new(0, 12, 0)
        ) * currentRoot.CFrame.Rotation

        local rose, riseError = flyToCFrame(farmName, verticalTarget)

        if not rose then
            return false, riseError
        end

        if not isBossModelActive(boss) then
            return false, "boss disappeared during approach"
        end

        local approachCFrame = getBossApproachCFrame(boss)

        if not approachCFrame then
            return false, "HumanoidRootPart was not found"
        end

        setStatus("Flying directly toward the active Watercooler")

        return flyToCFrame(farmName, approachCFrame)
    end

    local wcSevenAt = math.huge

    local function startWatercoolerAttack()
        wcSevenAt = os.clock() + 15
        task.wait(0.2)

        if activeFarm ~= farmName then
            return false, "cancelled"
        end

        if not holdCenterMouse() then
            releaseHeldInputs()
            return false, "could not hold center click"
        end

        setStatus("Near Watercooler; holding center click")
        return true
    end

    local movedToBoss = false

    while activeFarm == farmName and not movedToBoss do
        if not targetBoss or not isBossModelActive(targetBoss) then
            character = player.Character
            root = character and character:FindFirstChild("HumanoidRootPart")

            if root then
                targetBoss = findClosestBossModel(config.bossName, root.Position)
            end

            if not targetBoss then
                setStatus("Waiting for an active Watercooler in any slot")
                task.wait(0.2)
            end
        end

        if targetBoss and isBossModelActive(targetBoss) then
            local flightError
            movedToBoss, flightError = flyToBossApproach(targetBoss)

            if movedToBoss and not isBossModelActive(targetBoss) then
                movedToBoss = false
                targetBoss = nil
            end

            if not movedToBoss then
                if flightError == "cancelled" then
                    return
                elseif flightError == "boss disappeared during approach" then
                    targetBoss = nil
                    task.wait(0.2)
                else
                    warn("Watercooler approach flight failed: " .. tostring(flightError))
                    setStatus("Could not reach Watercooler; retrying")
                    farmNeedsTeleport = true
                    return
                end
            end
        end
    end

    if activeFarm ~= farmName or not movedToBoss then
        return
    end

    local hoverCFrame = nil
    local hoverConnection = RunService.Heartbeat:Connect(function()
        if activeFarm ~= farmName or not hoverCFrame then
            return
        end

        local currentCharacter = player.Character
        local currentRoot = currentCharacter
            and currentCharacter:FindFirstChild("HumanoidRootPart")

        if currentRoot then
            local positionDrift = (currentRoot.Position - hoverCFrame.Position).Magnitude
            local facingAlignment = currentRoot.CFrame.LookVector:Dot(hoverCFrame.LookVector)

            if positionDrift > 0.15 or facingAlignment < 0.995 then
                currentRoot.CFrame = hoverCFrame
            end

            if currentRoot.AssemblyLinearVelocity.Magnitude > 0.25 then
                currentRoot.AssemblyLinearVelocity = Vector3.zero
            end
        end
    end)

    character = player.Character
    root = character and character:FindFirstChild("HumanoidRootPart")

    if root then
        hoverCFrame = root.CFrame
    else
        hoverConnection:Disconnect()
        warn("Watercooler farm stopped: character root was lost before attack")
        setStatus("Character root lost; retrying Watercooler farm")
        farmNeedsTeleport = true
        releaseHeldInputs()
        return
    end

    farmNeedsTeleport = false

    local attackStarted, attackError = startWatercoolerAttack()

    if not attackStarted then
        if attackError ~= "cancelled" then
            warn("Could not start Watercooler attack: " .. tostring(attackError))
            setStatus("Could not start attack; retrying")
            farmNeedsTeleport = true
        end

        hoverConnection:Disconnect()
        releaseHeldInputs()
        return
    end

    if activeFarm ~= farmName then
        hoverConnection:Disconnect()
        releaseHeldInputs()
        return
    end

    if not heldMousePosition then
        warn("Watercooler attack started without a held mouse button")
        setStatus("Attack input was lost; retrying")
        farmNeedsTeleport = true
        hoverConnection:Disconnect()
        releaseHeldInputs()
        return
    end

    local missingSince = nil

    while activeFarm == farmName do
        character = player.Character
        humanoid = character and character:FindFirstChildOfClass("Humanoid")
        root = character and character:FindFirstChild("HumanoidRootPart")

        if not humanoid or humanoid.Health <= 0 then
            setStatus("Character died; releasing attack and waiting to respawn")
            farmNeedsTeleport = true
            watercoolerNeedsReentry = true
            hoverConnection:Disconnect()
            releaseHeldInputs()
            return
        elseif root then
            root.AssemblyLinearVelocity = Vector3.zero
        else
            warn("Watercooler character root was lost; retrying farm")
            setStatus("Character lost; retrying Watercooler farm")
            farmNeedsTeleport = true
            hoverConnection:Disconnect()
            releaseHeldInputs()
            return
        end

        if targetBoss and isBossModelActive(targetBoss) then
            missingSince = nil

            if os.clock() >= wcSevenAt and not healing then
                wcSevenAt = os.clock() + 30
                releaseHeldMouse()
                useSeventhOnce()
            end

            if not heldMousePosition then
                holdCenterMouse()
            end
        elseif targetBoss then
            missingSince = missingSince or tick()
            releaseHeldMouse()

            if tick() - missingSince >= 0.75 then
                registerKill(farmName)
                releaseHeldMouse()
                hoverCFrame = nil
                targetBoss = nil
                missingSince = nil
                setStatus("Watercooler defeated; returning safe for 5 seconds")
                goWatercoolerSafe()

                for _ = 1, 50 do
                    if activeFarm ~= farmName then
                        hoverConnection:Disconnect()
                        return
                    end

                    task.wait(0.1)
                end

                if activeFarm == farmName then
                    farmNeedsTeleport = true
                    watercoolerNeedsReentry = true
                    setStatus("5-second safe wait complete; re-entering Watercooler")
                end

                hoverConnection:Disconnect()
                return
            end
        end

        if not targetBoss then
            character = player.Character
            root = character and character:FindFirstChild("HumanoidRootPart")

            if root then
                local nextBoss = findClosestBossModel(config.bossName, root.Position)

                if nextBoss then
                    hoverCFrame = nil

                    local reachedBoss, nextFlightError = flyToBossApproach(nextBoss)

                    if reachedBoss then
                        targetBoss = nextBoss
                        character = player.Character
                        root = character and character:FindFirstChild("HumanoidRootPart")

                        if root then
                            hoverCFrame = root.CFrame
                        else
                            warn("Watercooler attack could not start: character root was lost")
                            setStatus("Character root lost; retrying Watercooler farm")
                            farmNeedsTeleport = true
                            hoverConnection:Disconnect()
                            releaseHeldInputs()
                            return
                        end

                        local attackStarted2, attackError2 = startWatercoolerAttack()

                        if not attackStarted2 then
                            if attackError2 ~= "cancelled" then
                                warn("Could not start next Watercooler attack: " .. tostring(attackError2))
                                setStatus("Could not start next attack; retrying")
                                farmNeedsTeleport = true
                            end

                            hoverConnection:Disconnect()
                            releaseHeldInputs()
                            return
                        end

                        if activeFarm ~= farmName then
                            farmNeedsTeleport = true
                            hoverConnection:Disconnect()
                            releaseHeldInputs()
                            return
                        end
                    elseif nextFlightError == "boss disappeared during approach" then
                        setStatus("Watercooler disappeared; searching every slot again")
                    elseif nextFlightError ~= "cancelled" then
                        warn("Watercooler re-approach failed: " .. tostring(nextFlightError))
                        setStatus("Could not reach next Watercooler; retrying")
                        farmNeedsTeleport = true
                        hoverConnection:Disconnect()
                        releaseHeldInputs()
                        return
                    end
                end
            end
        end

        task.wait(0.1)
    end

    hoverConnection:Disconnect()
    releaseHeldInputs()
end

--==================================================
-- FS EMERALD PAPYRUS OZEL SAVAS
--==================================================

local function useSecondWeaponOnce()
    if healing then
        return
    end

    slotBusy = true
    pressKey(Enum.KeyCode.Two)
    task.wait(0.15)
    centerClick()
    task.wait(0.2)
    equipSword()
    slotBusy = false
end

local function runFsFight(farmName, config, sevenAt)
    equipSword()
    task.wait(0.15)
    centerClick()
    task.wait(0.2)
    useSecondWeaponOnce()

    local lastSecond = tick()
    local lastClick = 0

    while activeFarm == farmName do
        if not findBossModel(config.bossName, config.prefixMatch) then
            registerKill(farmName)
            farmNeedsTeleport = true
            setStatus("Boss defeated")

            task.wait(2)
            afterKill(config)
            return
        end

        if not healing and not slotBusy then
            if os.clock() >= sevenAt then
                sevenAt = os.clock() + 30
                useSeventhOnce()
            end

            if tick() - lastSecond >= 20 then
                lastSecond = tick()
                useSecondWeaponOnce()
            end

            if tick() - lastClick >= 0.10 then
                centerClick()
                lastClick = tick()
            end
        end

        task.wait(0.03)
    end
end

--==================================================
-- BOSS FARMI
--==================================================

local function runBoss(farmName)
    if activeFarm ~= farmName then
        return
    end

    local config = farmConfigs[farmName]

    if not config then
        setStatus("Farm configuration not found")
        return
    end

    if config.otherWorld then
        local succeeded, err = pcall(function()
            runWatercoolerFarm(farmName, config)
        end)

        if not succeeded then
            warn("Watercooler farm failed: " .. tostring(err))
            releaseHeldInputs()

            if activeFarm == farmName then
                farmNeedsTeleport = true
                setStatus("Watercooler farm error; retrying")
                task.wait(1)
            end
        end

        return
    end

    local bossBeforeSpecial = nil
    local offHeadSlot = nil
    local sevenAt = math.huge

    local bossAlreadyPresent = false

    if config.offHeadDeathBySlot then
        bossAlreadyPresent = findOffHeadSlot() ~= nil
    else
        bossAlreadyPresent = findBossModel(config.bossName, config.prefixMatch) ~= nil
    end

    if farmNeedsTeleport or not bossAlreadyPresent then
        local arrived = false

        if config.walk then
            setStatus("Walking to the " .. config.displayName .. " portal")
            arrived = walkToPortal(config.portal, farmName)

            if activeFarm ~= farmName then
                return
            end
        end

        if not arrived then
            setStatus("Teleporting to the " .. config.displayName .. " portal")
            arrived = teleportToPortal(config.portal, farmName)

            if activeFarm ~= farmName then
                return
            end
        end

        if not arrived then
            farmNeedsTeleport = true
            setStatus("Could not reach portal; retrying")
            task.wait(1)
            return
        end

        pressKey(Enum.KeyCode.W)
    end

    -- 7 sadece Reset Rush'ta: sevenAt burada math.huge kalir

    if config.fsCombat then
        setStatus("Using special ability")
        useSpecialAbility()

        if activeFarm ~= farmName then
            return
        end

        setStatus("Waiting 5 seconds")

        local waitTime = 0

        while waitTime < 5 do
            if activeFarm ~= farmName then
                return
            end

            task.wait(0.5)
            waitTime += 0.5
        end
    else
        setStatus("Waiting 6 seconds for the shield")

        local shieldTime = 0

        while shieldTime < 6 do
            if activeFarm ~= farmName then
                return
            end

            task.wait(0.5)
            shieldTime += 0.5
        end
    end

    if activeFarm ~= farmName then
        return
    end

    setStatus("Searching for " .. config.displayName)

    local boss = findBossModel(config.bossName, config.prefixMatch)
    local searchStart = tick()

    if config.offHeadDeathBySlot then
        local slotSearchStart = tick()

        while not offHeadSlot
            and activeFarm == farmName
            and tick() - slotSearchStart < 60 do

            task.wait(0.15)
            offHeadSlot = findOffHeadSlot()
        end

        if activeFarm ~= farmName then
            return
        end

        if not offHeadSlot then
            farmNeedsTeleport = true
            setStatus("OffHead slot not found; retrying")
            return
        end
    else
        while not boss
            and activeFarm == farmName
            and tick() - searchStart < 60 do

            task.wait(0.15)
            boss = findBossModel(config.bossName, config.prefixMatch)
        end

        if activeFarm ~= farmName then
            return
        end

        if not boss then
            farmNeedsTeleport = true
            setStatus(config.displayName .. " not found; retrying")
            return
        end
    end

    farmNeedsTeleport = false
    bossBeforeSpecial = boss
    setStatus(config.displayName .. " found; starting attack")

    if config.fsCombat then
        setStatus("Fighting " .. config.displayName)
        runFsFight(farmName, config, sevenAt)
        return
    end

    if config.special then
        setStatus("Using special ability")
        useSpecialAbility()

        if activeFarm ~= farmName then
            return
        end

        equipSword()
        task.wait(0.15)
    else
        equipSword()
    end

    setStatus("Fighting " .. config.displayName)

    if config.offHeadDeathBySlot then
        if offHeadSlot and not offHeadSlotExists(offHeadSlot) then
            registerKill(farmName)
            farmNeedsTeleport = true
            setStatus("Boss defeated")

            task.wait(2)
            afterKill(config)
            return
        end
    elseif bossBeforeSpecial then
        if not findBossModel(config.bossName, config.prefixMatch) then
            registerKill(farmName)
            farmNeedsTeleport = true
            setStatus("Boss defeated")

            task.wait(2)
            afterKill(config)
            return
        end
    end

    local lastClick = 0
    local nextSecond = os.clock() + 20

    while activeFarm == farmName do
        if activeFarm ~= farmName then
            return
        end

        if config.offHeadDeathBySlot then
            if not offHeadSlotExists(offHeadSlot) then
                registerKill(farmName)
                farmNeedsTeleport = true
                setStatus("Boss defeated")

                task.wait(2)
                afterKill(config)
                return
            end
        else
            boss = findBossModel(config.bossName, config.prefixMatch)

            if not boss then
                registerKill(farmName)
                farmNeedsTeleport = true
                setStatus("Boss defeated")

                task.wait(2)
                afterKill(config)
                return
            end
        end

        if not healing and not slotBusy then
            if os.clock() >= sevenAt then
                sevenAt = os.clock() + 30
                useSeventhOnce()
            elseif os.clock() >= nextSecond then
                nextSecond = os.clock() + 20
                useSecondWeaponOnce()
            elseif tick() - lastClick >= 0.10 then
                centerClick()
                lastClick = tick()
            end
        end

        task.wait(0.03)
    end
end

--==================================================
-- ANA FARM DONGUSU
--==================================================

task.spawn(function()
    while true do
        if activeFarm then
            local selectedFarm = activeFarm

            runBoss(selectedFarm)

            if activeFarm == selectedFarm then
                if not farmStartTime then
                    farmStartTime = tick()
                end

                task.wait(0.5)
            end
        else
            task.wait(0.2)
        end
    end
end)