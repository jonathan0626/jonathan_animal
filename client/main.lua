------------------------
-- 主要功能變數 / 函式
------------------------

local hasRequiredItem = false

-- PED列表: { ped, model, netId, zoneIndex, isBeingCaptured }
local spawnedPeds = {}

-- 是否目前正在執行「蓄力式捕捉」
local isCharging = false

-- 暫存「正在被捕捉中的 PED」
local currentChargePed = nil

-- ▶▶▶ 全域捕捉冷卻時間 (毫秒). 若不想要此功能, 設為 0
local captureCooldownTime = 5000 -- 5秒
local nextCaptureAllowed = 0     -- 下一次可開始捕捉的時間戳 (GetGameTimer)

-- ▶▶▶ 玩家暈眩時長 (毫秒). 若不想要暈眩, 設為 0
local stunDuration = 1000

-- ▶▶▶ PED 超出範圍就立刻刪除並重生。
local extraCleanupRange = 0.0

------------------------
-- 每秒同步是否持有道具
------------------------
CreateThread(function()
    while true do
        Wait(1000)
        ESX.TriggerServerCallback("esx_pedcapture:hasRequiredItem", function(result)
            hasRequiredItem = result
        end)
    end
end)

------------------------
-- 資源載入後初始化
------------------------
CreateThread(function()
    Wait(1000)
    TriggerEvent("esx_pedcapture:clientStart")
end)

RegisterNetEvent("esx_pedcapture:cleanupPeds", function()
    for _, pedData in ipairs(spawnedPeds) do
        if DoesEntityExist(pedData.ped) then
            DeleteEntity(pedData.ped)
        end
    end
    spawnedPeds = {}
end)

------------------------
-- 主流程: 只由 Host 執行 Spawn / Cleanup
------------------------
AddEventHandler("esx_pedcapture:clientStart", function()

    CreateThread(function()
        -- 每隔 X 秒檢查一次
        -- （示範每 10 秒一次；你可自己改 30、60 等）
        while true do
            Wait(10 * 1000)

            if NetworkIsHostOfThisScript() then
                -- 1) 先執行清理
                CleanupOutOfRangePeds()

                -- 2) 再嘗試 Spawning
                for zoneIndex, zone in ipairs(Config.SpawnZones) do
                    -- 檢查該區域是否有玩家在附近 (zone.radius + 一個緩衝距離)
                    if IsAnyPlayerNearZone(zone.coords, zone.radius + 50.0) then
                        TrySpawnPedsInZone(zone, zoneIndex)
                    end
                end
            end
        end
    end)

end)

--------------------------------------------------------------------------------
-- [A] Spawn 相關
--------------------------------------------------------------------------------

function TrySpawnPedsInZone(zone, zoneIndex)
    -- 計算目前區域內存活的 PED 數量
    local currentCount = 0
    for _, pedData in ipairs(spawnedPeds) do
        if pedData.zoneIndex == zoneIndex and DoesEntityExist(pedData.ped) then
            local dist = #(GetEntityCoords(pedData.ped) - zone.coords)
            if dist <= zone.radius then
                currentCount = currentCount + 1
            end
        end
    end

    -- 若已達上限，直接跳出
    if currentCount >= zone.maxPeds then
        return
    end

    -- 可以再生成多少隻
    local canSpawn = zone.maxPeds - currentCount

    for i=1, canSpawn do
        local chosenModel = GetRandomPedModel(zone.possiblePeds)
        if chosenModel then
            local spawnCoords = GetRandomCoordInZone(zone.coords, zone.radius)
            SpawnPed(chosenModel, spawnCoords, zoneIndex)
        end
    end
end

function GetRandomPedModel(pedOptions)
    local rnd = math.random(0, 100)
    local cumulative = 0
    for _, data in ipairs(pedOptions) do
        cumulative = cumulative + data.chance
        if rnd <= cumulative then
            return data.model
        end
    end
    return nil
end

function GetRandomCoordInZone(center, radius)
    local angle = math.random() * 2.0 * math.pi
    local r = radius * math.sqrt(math.random())
    local x = center.x + r * math.cos(angle)
    local y = center.y + r * math.sin(angle)
    local z = center.z

    local _, groundZ = GetGroundZFor_3dCoord(x, y, z, false)
    if groundZ then
        z = groundZ
    end

    return vector3(x, y, z)
end

function SpawnPed(model, coords, zoneIndex)
    local zone = Config.SpawnZones[zoneIndex]
    if not zone then return end

    local modelHash = GetHashKey(model)
    RequestModel(modelHash)
    while not HasModelLoaded(modelHash) do
        Wait(10)
    end

    local heading = math.random(0, 359)
    local ped = CreatePed(4, modelHash, coords.x, coords.y, coords.z, heading, true, true)
    SetEntityAsMissionEntity(ped, true, true)

    -- 先嘗試網路化，並確保我們拿到控制權
    NetworkRegisterEntityAsNetworked(ped)
    local netAttempt = 0
    while netAttempt < 15 do
        if NetworkHasControlOfEntity(ped) then
            -- 取得成功，跳出
            break
        else
            NetworkRequestControlOfEntity(ped)
            Wait(100)
            netAttempt = netAttempt + 1
        end
    end

    -- 若真的沒拿到控制權，也有可能
    -- 不過我們還是嘗試轉成 net id
    local netId = PedToNet(ped)
    if not NetworkDoesNetworkIdExist(netId) then
        -- 若最終仍沒有 netId，可能會噴警告
        -- 這裡你可以選擇刪除此 ped
        print("^3[PedCapture] Warning: entity無法網路化, 嘗試刪除..^7")
        DeleteEntity(ped)
        SetModelAsNoLongerNeeded(modelHash)
        return
    end

    SetNetworkIdExistsOnAllMachines(netId, true)
    SetNetworkIdCanMigrate(netId, true)
    SetModelAsNoLongerNeeded(modelHash)

    if Config.PedInvincible then
        SetEntityInvincible(ped, true)
    end

    if Config.FreezeSpawnedPeds then
        FreezeEntityPosition(ped, true)
    else
        ClearPedTasksImmediately(ped)
        TaskWanderInArea(
            ped,
            zone.coords.x, zone.coords.y, zone.coords.z,
            zone.radius, 
            2.0,
            2.0
        )
    end

    if Config.PedWeapon and Config.PedWeapon ~= "" then
        GiveWeaponToPed(ped, GetHashKey(Config.PedWeapon), 9999, false, true)
    end
    if Config.PedHostile then
        SetPedAsEnemy(ped, true)
        SetPedCombatAttributes(ped, 46, true)
        SetPedCombatAbility(ped, 100)
        SetPedCombatRange(ped, 2)
        SetPedCombatMovement(ped, 2)
    end

    table.insert(spawnedPeds, {
        ped             = ped,
        model           = model,
        netId           = netId,
        zoneIndex       = zoneIndex,
        isBeingCaptured = false
    })
end

--------------------------------------------------------------------------------
-- [B] Cleanup 相關
--------------------------------------------------------------------------------

function CleanupOutOfRangePeds()
    for i = #spawnedPeds, 1, -1 do
        local pedData = spawnedPeds[i]
        local ped = pedData.ped
        local zone = Config.SpawnZones[pedData.zoneIndex]

        if not zone or not DoesEntityExist(ped) or IsPedDeadOrDying(ped, true) then
            -- 刪除 & 移除
            if DoesEntityExist(ped) then
                DeleteEntity(ped)
            end
            table.remove(spawnedPeds, i)

        else
            local dist = #(GetEntityCoords(ped) - zone.coords)
            if dist > (zone.radius + extraCleanupRange) then
                DeleteEntity(ped)
                table.remove(spawnedPeds, i)
            end
        end
    end
end

-- 檢查是否有任何玩家在區域附近
-- 若使用 OneSync 並希望全伺服器玩家都檢查，需要跑所有玩家ID
function IsAnyPlayerNearZone(center, checkRadius)
    local playerPed = PlayerPedId()
    local dist = #(GetEntityCoords(playerPed) - center)
    return (dist <= checkRadius)
end

--------------------------------------------------------------------------------
-- [C] 互動 & 捕捉流程
--------------------------------------------------------------------------------

CreateThread(function()
    while true do
        Wait(0)
        local playerPed    = PlayerPedId()
        local playerCoords = GetEntityCoords(playerPed)

        for _, pedData in ipairs(spawnedPeds) do
            if DoesEntityExist(pedData.ped) then
                local pedCoords = GetEntityCoords(pedData.ped)
                local dist = #(playerCoords - pedCoords)

                if dist < Config.DrawDistance then
                    if hasRequiredItem then
                        DrawText3D(pedCoords.x, pedCoords.y, pedCoords.z + 1.0, Config.Text.floatingHelpHasItem)
                    else
                        DrawText3D(pedCoords.x, pedCoords.y, pedCoords.z + 1.0, Config.Text.floatingHelpNoItem)
                    end
                end

                if dist < Config.InteractDistance 
                   and not pedData.isBeingCaptured 
                   and not isCharging 
                then
                    if IsControlJustPressed(0, 38) then
                        local now = GetGameTimer()
                        if now < nextCaptureAllowed then
                            local waitSec = math.ceil((nextCaptureAllowed - now) / 1000)
                            ESX.ShowNotification(("你必須再等 %d 秒才能再次捕捉!"):format(waitSec),'warning')
                            goto continue_ped
                        end

                        if not hasRequiredItem then
                            ESX.ShowNotification(Config.Text.notEnoughItem)
                        else
                            StartChargeCapture(pedData)
                        end
                    end
                end
            end
            ::continue_ped::
        end
    end
end)

function StartChargeCapture(pedData)
    isCharging       = true
    currentChargePed = pedData

    pedData.isBeingCaptured = true
    ClearPedTasksImmediately(pedData.ped)
    FreezeEntityPosition(pedData.ped, true)

    PlayPedBoundAnimation(pedData.ped)

    ESX.ShowNotification("請持續按住 [E] 直到捕捉成功！")
    SendNUIMessage({ action = 'show' })

    local dict = Config.CaptureAnim.dict
    local anim = Config.CaptureAnim.anim
    RequestAnimDict(dict)
    while not HasAnimDictLoaded(dict) do
        Wait(10)
    end
    TaskPlayAnim(PlayerPedId(), dict, anim, 8.0, -8.0, -1, 1, 0, false, false, false)

    local charge    = 0
    local maxCharge = 100
    local chargeRate = 0.4
    local lastTime  = GetGameTimer()

    while isCharging do
        Wait(10)
        if not IsControlPressed(0, 38) then
            ESX.ShowNotification("捕捉中斷！目標開始逃跑！")
            PedRunAway(pedData)
            return
        end

        if not IsEntityPlayingAnim(PlayerPedId(), dict, anim, 3) then
            TaskPlayAnim(PlayerPedId(), dict, anim, 8.0, -8.0, -1, 1, 0, false, false, false)
        end

        local now   = GetGameTimer()
        local delta = now - lastTime
        lastTime    = now

        local increment = (delta / 10) * chargeRate
        charge = charge + increment

        -- 更新 NUI
        SendNUIMessage({ action = 'update', value = math.floor(charge) })

        if charge >= maxCharge then
            ESX.ShowNotification("捕捉蓄力完成，正在嘗試捕捉...")
            SendNUIMessage({ action = 'hide' })

            local pedModel = GetEntityModel(pedData.ped)
            TriggerServerEvent("esx_pedcapture:tryCapture", pedModel, pedData.netId)
            break
        end
    end

    ClearPedTasks(PlayerPedId())
    SendNUIMessage({ action = 'hide' })
    isCharging       = false
    currentChargePed = nil
end

function PedRunAway(pedData)
    isCharging = false
    SendNUIMessage({ action = 'hide' })

    if DoesEntityExist(pedData.ped) then
        FreezeEntityPosition(pedData.ped, false)
        pedData.isBeingCaptured = false
        TaskSmartFleePed(pedData.ped, PlayerPedId(), 100.0, -1, false, false)
    end

    ClearPedTasks(PlayerPedId())
end

function PlayPedBoundAnimation(ped)
    if DoesEntityExist(ped) then
        local dict = "random@mugging3"
        local anim = "handsup_standing_base"
        RequestAnimDict(dict)
        while not HasAnimDictLoaded(dict) do
            Wait(10)
        end
        TaskPlayAnim(ped, dict, anim, 8.0, -8.0, -1, 1, 0, false, false, false)
    end
end

RegisterNetEvent("esx_pedcapture:clientCaptureResult", function(success, message, netId)
    ESX.ShowNotification(message)

    local ped = NetToPed(netId)
    if not DoesEntityExist(ped) then return end

    if success then
        DeleteEntity(ped)
        for i, pData in ipairs(spawnedPeds) do
            if pData.netId == netId then
                table.remove(spawnedPeds, i)
                break
            end
        end

        if captureCooldownTime > 0 then
            nextCaptureAllowed = GetGameTimer() + captureCooldownTime
        end
    else
        for i, pData in ipairs(spawnedPeds) do
            if pData.netId == netId then
                PedRunAway(pData)
                break
            end
        end

        if stunDuration > 0 then
            StunPlayer(stunDuration)
        end
        if captureCooldownTime > 0 then
            nextCaptureAllowed = GetGameTimer() + captureCooldownTime
        end
    end
end)

function StunPlayer(duration)
    local playerPed = PlayerPedId()
    ShakeGameplayCam("SMALL_EXPLOSION_SHAKE", 0.5)
    SetPedToRagdoll(playerPed, duration, duration, 0, false, false, false)
    Wait(duration)
    StopGameplayCamShaking(true)
end

function DrawText3D(x, y, z, text)
    local onScreen,_x,_y = World3dToScreen2d(x, y, z)
    local camCoords      = GetGameplayCamCoords()
    local dist           = #(vector3(x, y, z) - camCoords)

    local scale = (1 / dist) * 2
    local fov   = (1 / GetGameplayCamFov()) * 100
    scale       = scale * fov

    if onScreen then
        SetTextScale(0.0, 0.35 * scale)
        SetTextFont(0)
        SetTextProportional(true)
        SetTextColour(255, 255, 255, 215)
        SetTextCentre(true)
        SetTextEntry("STRING")
        AddTextComponentString(text)
        DrawText(_x, _y)

        local factor = (string.len(text)) / 370
        DrawRect(
            _x,
            _y + 0.0150 * scale,
            0.015 + factor * scale,
            0.03 * scale,
            41, 11, 41, 68
        )
    end
end
