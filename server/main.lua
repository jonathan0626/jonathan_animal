local rules = AnimalRules
local models = rules.models(Config)
local duration, cooldown = Config.CaptureDuration or 2500, Config.CaptureCooldown or 5000
local events = 'esx_pedcapture:'
local zones, animals, attempts, lastRoll, lastRequest = {}, {}, {}, {}, {}
local serial = 0
local webhook = GetConvar('jonathan_animal_webhook', '')
if webhook ~= '' and not webhook:match('^https://discord%.com/api/webhooks/%d+/[%w_-]+$') then
    print('[jonathan_animal] Invalid webhook setting. Logging disabled.')
    webhook = ''
end

for i, config in ipairs(Config.SpawnZones) do
    zones[i] = { index = i, config = config, members = {}, peds = {}, revision = 1 }
end

local function elapsed(now, thenMs)
    return (now - thenMs) & 0xffffffff
end

local function report(src, animal, won)
    if webhook == '' then return end
    local message = ('Player %d %s %s'):format(src, won and 'caught' or 'missed', animal.model)
    PerformHttpRequest(webhook, function() end, 'POST', json.encode({ content = message }),
        { ['Content-Type'] = 'application/json' })
end

local function tracked(animal)
    return DoesEntityExist(animal.ped)
        and NetworkGetNetworkIdFromEntity(animal.ped) == animal.netId
        and (GetEntityModel(animal.ped) & 0xffffffff) == animal.hash
end

local function inZone(animal)
    local zone = animal.zone.config
    return tracked(animal) and GetEntityHealth(animal.ped) > 0
        and GetEntityRoutingBucket(animal.ped) == 0
        and #(GetEntityCoords(animal.ped) - zone.coords) <= zone.radius
end

local function canReach(src, animal)
    if not animal or not inZone(animal) or GetPlayerRoutingBucket(src) ~= 0 then return false end
    local ped = GetPlayerPed(src)
    return ped ~= 0 and DoesEntityExist(ped) and GetEntityHealth(ped) > 0
        and #(GetEntityCoords(ped) - GetEntityCoords(animal.ped)) <= Config.InteractDistance
end

local function reply(src, request, result, message)
    TriggerClientEvent(events .. 'result', src, request, result, message)
end

-- Only nearby players need this change. The next roster covers late arrivals.
local function shareReservation(animal)
    for src in pairs(animal.zone.members) do
        TriggerClientEvent(events .. 'reserved', src, animal.id, animal.owner ~= nil)
    end
end

local function release(src, outcome)
    local session = attempts[src]
    if not session then return end
    local animal = session.animal
    attempts[src], animal.owner = nil, nil
    -- A retiring target may still be visible until the next zone update.
    if outcome == 'retire' then return end
    shareReservation(animal)
    if not tracked(animal) or Config.FreezeSpawnedPeds then return end
    FreezeEntityPosition(animal.ped, false)
    if outcome ~= 'flee' then return end
    local controller = NetworkGetEntityOwner(animal.ped)
    if controller and controller > 0 then
        TriggerClientEvent(events .. 'flee', controller, animal.id, src)
    end
end

local function reject(src, reason, outcome)
    local request = attempts[src].request
    release(src, outcome)
    reply(src, request, 'cancelled', reason or Config.Text.interrupted or 'Capture interrupted.')
end

local function remove(animal)
    if animal.owner then reject(animal.owner, nil, 'retire') end
    animals[animal.id] = nil
    animal.zone.peds[animal.id] = nil
    animal.zone.revision = animal.zone.revision + 1
    if tracked(animal) then DeleteEntity(animal.ped) end
end

local function spawn(zone, model)
    local cfg = zone.config
    local angle, radius = math.random() * 2 * math.pi, cfg.radius * math.sqrt(math.random())
    local x, y = cfg.coords.x + math.cos(angle) * radius, cfg.coords.y + math.sin(angle) * radius
    local hash = GetHashKey(model)
    local ped = CreatePed(4, hash, x, y, cfg.coords.z, math.random(0, 359), true, true)
    if ped == 0 or not DoesEntityExist(ped) then return end
    local netId = NetworkGetNetworkIdFromEntity(ped)
    if netId == 0 then
        DeleteEntity(ped)
        return
    end
    SetEntityOrphanMode(ped, 2)
    serial = serial + 1
    local animal = { id = serial, ped = ped, netId = netId, hash = hash & 0xffffffff, model = model, zone = zone }
    animals[serial], zone.peds[serial] = animal, animal
    zone.revision = zone.revision + 1
end

-- Only send the roster when a player enters, leaves or the zone changes.
local function maintain(zone, players, now)
    local cfg, nearby = zone.config, {}
    for src, coords in pairs(players) do
        if #(coords - cfg.coords) <= cfg.radius + math.max(50, Config.DrawDistance) then
            nearby[src] = true
        end
    end
    for src in pairs(zone.members) do
        if not nearby[src] then
            zone.members[src] = nil
            TriggerClientEvent(events .. 'roster', src, zone.index, {})
        end
    end

    local count = 0
    for _, animal in pairs(zone.peds) do
        if not inZone(animal) then remove(animal) else count = count + 1 end
    end
    if not next(nearby) then
        if zone.lastSeen and elapsed(now, zone.lastSeen) >= 15000 then
            for _, animal in pairs(zone.peds) do remove(animal) end
            zone.lastSeen = nil
        end
        return
    end

    zone.lastSeen = now
    if count < cfg.maxPeds and (not zone.lastSpawn or elapsed(now, zone.lastSpawn) >= cfg.spawnInterval * 1000) then
        zone.lastSpawn = now
        for _ = count + 1, cfg.maxPeds do
            local model = rules.pick(cfg.possiblePeds, math.random)
            if model then spawn(zone, model) end
        end
    end
    local snapshot
    for src in pairs(nearby) do
        if zone.members[src] ~= zone.revision then
            if not snapshot then
                snapshot = {}
                for _, animal in pairs(zone.peds) do
                    snapshot[#snapshot + 1] = {
                        id = animal.id, netId = animal.netId, model = animal.model,
                        reserved = animal.owner ~= nil,
                    }
                end
            end
            zone.members[src] = zone.revision
            TriggerClientEvent(events .. 'roster', src, zone.index, snapshot)
        end
    end
end

CreateThread(function()
    while true do
        local now, players = GetGameTimer(), {}
        for _, id in ipairs(GetPlayers()) do
            local src = tonumber(id)
            local ped = GetPlayerPed(src)
            if ped ~= 0 and DoesEntityExist(ped) and GetPlayerRoutingBucket(src) == 0 then
                players[src] = GetEntityCoords(ped)
            end
        end
        for _, zone in ipairs(zones) do maintain(zone, players, now) end
        Wait(2000)
    end
end)

-- A client can start after its server-side roster was first sent.
RegisterNetEvent(events .. 'ready', function()
    for _, zone in ipairs(zones) do zone.members[source] = nil end
end)

-- The client is allowed to request a registered target, never to choose a model or payout.
RegisterNetEvent(events .. 'begin', function(id, request)
    local src, now = source, GetGameTimer()
    if type(id) ~= 'number' or type(request) ~= 'number' or not math.tointeger(request) or request <= 0 then return end
    if lastRequest[src] and elapsed(now, lastRequest[src]) < 250 then
        reply(src, request, 'cancelled', Config.Text.cooldown or 'Wait before the next attempt.')
        return
    end
    lastRequest[src] = now
    local animal = animals[id]
    if attempts[src] or not animal or animal.owner or not canReach(src, animal) then
        reply(src, request, 'cancelled', Config.Text.unavailable or 'Animal unavailable.')
    elseif lastRoll[src] and elapsed(now, lastRoll[src]) < cooldown then
        reply(src, request, 'cancelled', Config.Text.cooldown or 'Wait before the next attempt.')
    elseif not rules.hasTool(ESX.GetPlayerFromId(src)) then
        reply(src, request, 'cancelled', Config.Text.notEnoughItem)
    else
        animal.owner = src
        attempts[src] = { request = request, started = now, animal = animal }
        FreezeEntityPosition(animal.ped, true)
        shareReservation(animal)
        TriggerClientEvent(events .. 'granted', src, request, duration)
    end
end)

RegisterNetEvent(events .. 'cancel', function(request)
    local src = source
    if attempts[src] and attempts[src].request == request then release(src, 'flee') end
end)

RegisterNetEvent(events .. 'finish', function(request)
    local src, now = source, GetGameTimer()
    local session = attempts[src]
    if not session or session.request ~= request then return end
    local animal, age = session.animal, elapsed(now, session.started)
    if age < duration or age > duration + 5000 or not canReach(src, animal) then
        return reject(src)
    end
    local player = ESX.GetPlayerFromId(src)
    if not rules.hasTool(player) then return reject(src, Config.Text.notEnoughItem) end

    local won, rewards = rules.roll(models[animal.model], math.random)
    if not rules.canReceive(player, rewards) then
        return reject(src, Config.Text.noSpace or 'Check inventory space and item definitions.')
    end

    -- Clear the reservation before touching inventory. A repeated finish cannot roll twice.
    lastRoll[src] = now
    release(src, won and 'retire' or 'flee')
    if won then remove(animal) end
    player.removeInventoryItem(Config.RequiredItem, Config.RequiredItemCount)
    local labels = {}
    for i, reward in ipairs(rewards) do
        if reward.item == 'money' then
            player.addMoney(reward.count)
        else
            player.addInventoryItem(reward.item, reward.count)
        end
        labels[i] = ('%s x%d'):format(reward.label, reward.count)
    end
    local message = won and Config.Text.captureSuccess or Config.Text.captureFail
    if #labels > 0 then message = message .. ' ' .. table.concat(labels, ', ') end
    reply(src, request, won and 'caught' or 'missed', message)
    report(src, animal, won)
end)

CreateThread(function()
    while true do
        local now = GetGameTimer()
        for src, session in pairs(attempts) do
            if elapsed(now, session.started) > duration + 5000 or not canReach(src, session.animal) then
                reject(src)
            end
        end
        Wait(next(attempts) and 200 or 500)
    end
end)

AddEventHandler('playerDropped', function()
    local src = source
    for _, zone in ipairs(zones) do zone.members[src] = nil end
    release(src)
    lastRequest[src], lastRoll[src] = nil, nil
end)

AddEventHandler('onResourceStop', function(name)
    if name ~= GetCurrentResourceName() then return end
    for _, animal in pairs(animals) do remove(animal) end
end)
