local events = 'esx_pedcapture:'
local labels, animals, visible = {}, {}, {}
local attempt, serial, lastRoll = nil, 0, nil
local cooldown, stun = Config.CaptureCooldown or 5000, Config.StunDuration or 1000
for _, spec in ipairs(Config.CatchablePeds) do labels[spec.model] = spec.label or spec.model end

local function elapsed(now, start)
    return (now - start) & 0xffffffff
end

local function clearUI(session)
    SendNUIMessage({ action = 'hide' })
    if session.animation then
        local anim = session.animation
        if session.playing then StopAnimTask(session.actor, anim.dict, anim.anim, 2.0) end
        RemoveAnimDict(anim.dict)
        session.animation = nil
    end
end

local function cancel()
    local old = attempt
    if not old then return end
    attempt = nil
    clearUI(old)
    TriggerServerEvent(events .. 'cancel', old.request)
end

RegisterNetEvent(events .. 'roster', function(zoneIndex, entries)
    if not Config.SpawnZones[zoneIndex] then return end
    local kept = {}
    for _, entry in ipairs(entries) do
        if labels[entry.model] then
            kept[entry.id] = true
            local existing = animals[entry.id]
            if existing then
                -- Preserve the live entry used by the frame loop and an active hold.
                existing.reserved = entry.reserved
            else
                entry.zone = zoneIndex
                entry.hash = GetHashKey(entry.model)
                animals[entry.id] = entry
            end
        end
    end
    for id, animal in pairs(animals) do
        if animal.zone == zoneIndex and not kept[id] then animals[id] = nil end
    end
end)

RegisterNetEvent(events .. 'reserved', function(id, busy)
    local animal = animals[id]
    if source == 65535 and animal and type(busy) == 'boolean' then
        animal.reserved = busy
    end
end)

-- Entity creation belongs to OneSync. Only the current owner assigns local behaviour.
local function setBehaviour(animal, ped)
    local zone = Config.SpawnZones[animal.zone]
    local pos = GetEntityCoords(ped)
    local ok, ground = GetGroundZFor_3dCoord(pos.x, pos.y, pos.z + 15.0, false)
    if ok and math.abs(ground - pos.z) > 1.5 then
        SetEntityCoordsNoOffset(ped, pos.x, pos.y, ground + 0.45, false, false, false)
    end
    SetEntityInvincible(ped, Config.PedInvincible == true)
    if Config.FreezeSpawnedPeds then
        FreezeEntityPosition(ped, true)
    else
        TaskWanderInArea(ped, zone.coords.x, zone.coords.y, zone.coords.z, zone.radius, 2.0, 2.0)
    end
    if Config.PedWeapon and Config.PedWeapon ~= '' and Config.PedWeapon ~= 'WEAPON_UNARMED' then
        GiveWeaponToPed(ped, GetHashKey(Config.PedWeapon), 9999, false, true)
    end
    if Config.PedHostile then
        SetPedAsEnemy(ped, true)
        SetPedCombatAttributes(ped, 46, true)
        SetPedCombatAbility(ped, 2)
        SetPedCombatRange(ped, 2)
        SetPedCombatMovement(ped, 2)
    end
end

RegisterNetEvent(events .. 'flee', function(id, player)
    local animal, target = animals[id], GetPlayerFromServerId(player)
    if not animal or target == -1 then return end
    local ped = animal.ped
    if ped and DoesEntityExist(ped) and NetworkHasControlOfEntity(ped) and not Config.FreezeSpawnedPeds then
        TaskSmartFleePed(ped, GetPlayerPed(target), 100.0, 10000, false, false)
    end
end)

local function helpText()
    -- This local hint is optional. The server always checks the current inventory.
    local data = ESX.GetPlayerData()
    if data and data.inventory then
        for _, item in pairs(data.inventory) do
            if type(item) == 'table' and item.name == Config.RequiredItem and type(item.count) == 'number' then
                if item.count < Config.RequiredItemCount then return Config.Text.floatingHelpNoItem end
                break
            end
        end
    end
    return Config.Text.floatingHelpHasItem
end

local hint = Config.Text.floatingHelpHasItem
CreateThread(function()
    TriggerServerEvent(events .. 'ready')
    while true do
        local nearby = {}
        if next(animals) then
            local pos = GetEntityCoords(PlayerPedId())
            for _, animal in pairs(animals) do
                local ped = NetworkDoesEntityExistWithNetworkId(animal.netId) and NetToPed(animal.netId)
                if ped and ped ~= 0 and DoesEntityExist(ped) and GetEntityModel(ped) == animal.hash then
                    local owner = NetworkHasControlOfEntity(ped)
                    if owner and (not animal.control or ped ~= animal.ped) then setBehaviour(animal, ped) end
                    animal.ped, animal.control = ped, owner
                    if #(pos - GetEntityCoords(ped)) <= Config.DrawDistance + 1.0 then
                        nearby[#nearby + 1] = animal
                    end
                else
                    animal.ped, animal.control = nil, nil
                end
            end
        end
        if #nearby > 0 then hint = helpText() end
        visible = nearby
        Wait(next(animals) and 250 or 750)
    end
end)

local function drawHelp(coords, scale, text)
    local ok, x, y = World3dToScreen2d(coords.x, coords.y, coords.z + 1.0)
    if not ok then return end
    SetTextScale(0.0, 0.35 * scale)
    SetTextFont(0)
    SetTextProportional(true)
    SetTextColour(255, 255, 255, 230)
    SetTextCentre(true)
    SetTextEntry('STRING')
    AddTextComponentString(text)
    DrawText(x, y)
    DrawRect(x, y + 0.015 * scale, 0.015 + #text / 370 * scale, 0.033 * scale, 12, 25, 28, 160)
end

local function suggest(actor, now)
    local nearest, distance = nil, Config.InteractDistance
    local pos, cam = GetEntityCoords(actor), GetGameplayCamCoords()
    local lens = 200 / math.max(GetGameplayCamFov(), 1)
    for _, animal in ipairs(visible) do
        local ped = animal.ped
        if not animal.reserved and animals[animal.id] == animal
            and ped and DoesEntityExist(ped) and not IsEntityDead(ped) then
            local point = GetEntityCoords(ped)
            local d = #(point - pos)
            if d <= Config.DrawDistance then
                local scale = math.min(lens / math.max(#(point - cam), 1), 1.25)
                drawHelp(point, scale, hint)
                if d <= distance then nearest, distance = animal, d end
            end
        end
    end
    if not nearest or not IsControlJustPressed(0, 38) or IsEntityDead(actor) then return end
    if lastRoll and elapsed(now, lastRoll) < cooldown then
        ESX.ShowNotification(Config.Text.cooldown or 'Wait before the next attempt.')
        return
    end
    serial = serial + 1
    attempt = { animal = nearest, request = serial, phase = 'pending', started = now, actor = actor }
    TriggerServerEvent(events .. 'begin', nearest.id, serial)
end

local function showHold(session)
    SendNUIMessage({
        action = 'show', label = labels[session.animal.model], key = 'E',
        duration = session.duration, value = session.percent or 0
    })
end

-- Restore a reloaded overlay without requesting another reservation or changing the hold clock.
RegisterNUICallback('ready', function(_, cb)
    if attempt and attempt.phase == 'charging' then showHold(attempt) end
    cb({ ok = true })
end)

RegisterNetEvent(events .. 'granted', function(request, duration)
    if not attempt or attempt.request ~= request or attempt.phase ~= 'pending' then return end
    if not IsControlPressed(0, 38) then return cancel() end
    attempt.phase, attempt.started, attempt.duration = 'charging', GetGameTimer(), duration
    local anim = Config.CaptureAnim
    if anim and anim.dict and anim.anim and DoesAnimDictExist(anim.dict) then
        RequestAnimDict(anim.dict)
        attempt.animation = anim
    end
    showHold(attempt)
end)

local function progress(actor, now)
    local session = attempt
    local age = elapsed(now, session.started)
    if session.phase == 'finishing' then
        if age >= 5000 then cancel() end
        return
    end
    local animal = session.animal
    local ped = animal.ped
    if actor ~= session.actor or IsEntityDead(actor) or not IsControlPressed(0, 38)
        or not animals[animal.id] or not ped or not DoesEntityExist(ped) or IsEntityDead(ped)
        or #(GetEntityCoords(actor) - GetEntityCoords(ped)) > Config.InteractDistance then
        cancel()
        return
    end
    if session.phase == 'pending' then
        if age >= 5000 then cancel() end
        return
    end
    local anim = session.animation
    if anim and not session.playing and HasAnimDictLoaded(anim.dict) then
        session.playing = true
        TaskPlayAnim(actor, anim.dict, anim.anim, 8.0, -8.0, anim.duration or -1, 1, 0, false, false, false)
    end
    local shown = math.min(100, math.floor(age * 100 / session.duration))
    if shown ~= session.percent then
        SendNUIMessage({ action = 'update', value = shown })
        session.percent = shown
    end
    if shown == 100 then
        session.phase, session.started = 'finishing', now
        clearUI(session)
        TriggerServerEvent(events .. 'finish', session.request)
    end
end

RegisterNetEvent(events .. 'result', function(request, result, message)
    if not attempt or request ~= attempt.request then return end
    clearUI(attempt)
    attempt = nil
    if result == 'caught' or result == 'missed' then lastRoll = GetGameTimer() end
    if result == 'missed' and stun > 0 then
        SetPedToRagdoll(PlayerPedId(), stun, stun, 0, false, false, false)
    end
    ESX.ShowNotification(message)
end)

CreateThread(function()
    while true do
        if attempt then
            progress(PlayerPedId(), GetGameTimer())
        elseif #visible > 0 then
            suggest(PlayerPedId(), GetGameTimer())
        end
        Wait((attempt or #visible > 0) and 0 or 200)
    end
end)

AddEventHandler('onResourceStop', function(name)
    if name == GetCurrentResourceName() then cancel() end
end)
