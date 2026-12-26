-- Run from the resource root using stock Lua 5.4.
local vec = {}
function vector3(x, y, z) return setmetatable({ x = x, y = y, z = z }, vec) end
function vec.__sub(a, b) return vector3(a.x - b.x, a.y - b.y, a.z - b.z) end
function vec.__len(a) return math.sqrt(a.x^2 + a.y^2 + a.z^2) end
dofile('config.lua')
dofile('server/rules.lua')

local rules = AnimalRules
assert(rules.models(Config).a_c_deer)
local chance = { { model = 'first', chance = 50 }, { model = 'second', chance = 20 } }
assert(rules.pick(chance, function() return 0 end) == 'first')
assert(rules.pick(chance, function() return 0.50 end) == 'second')
assert(rules.pick(chance, function() return 0.70 end) == nil)
local function zero(min) return min or 0 end
assert(not rules.roll({ catchChance = 0 }, zero))
local won, rewards = rules.roll({ catchChance = 100, rewards = {
    { item = 'a', chance = 0, min = 1, max = 1 },
    { item = 'b', chance = 100, min = 2, max = 2 },
} }, zero)
assert(won and #rewards == 1 and rewards[1].item == 'b' and rewards[1].count == 2)
print('PASS model registry, chance boundaries and independent reward rolls')

local entry = Config.CatchablePeds[1]
entry.catchChance = 100
entry.rewards = { { item = 'fragment', chance = 100, min = 2, max = 2 } }
local zone = Config.SpawnZones[1]
zone.coords = vector3(0, 0, 0)
zone.radius, zone.maxPeds, zone.spawnInterval = 1, 1, 10
Config.SpawnZones = { zone }
local options = zone.possiblePeds
zone.possiblePeds = { { model = 'unknown', chance = 100 } }
assert(not pcall(rules.models, Config))
zone.possiblePeds = options

local now, spawned, callbacks, threads = 0, 0, {}, {}
local coords, frozen, buckets, messages = { zone.coords, zone.coords }, {}, {}, {}
local reservations = { {}, {} }
local stock = { rein = 8, fragment = 0 }
local capacity = 10
local player = {
    getInventoryItem = function(item) return stock[item] and { count = stock[item], weight = 1 } end,
    canCarryItem = function(_, amount) return capacity >= amount end,
    getWeight = function() return 0 end, getMaxWeight = function() return capacity end,
    removeInventoryItem = function(item, n) assert(stock[item] >= n) stock[item] = stock[item] - n end,
    addInventoryItem = function(item, n) stock[item] = stock[item] + n end,
}
ESX = { GetPlayerFromId = function(id) if id <= 2 then return player end end }
function GetGameTimer() return now end
function GetConvar(_, default) return default end
function GetPlayers() return { '1', '2' } end
function GetPlayerPed(id) return id end
function GetPlayerRoutingBucket(id) return buckets[id] or 0 end
function GetEntityRoutingBucket() return 0 end
function GetHashKey() return 123 end
function GetEntityModel() return 123 end
function GetEntityCoords(id) return coords[id] end
function GetEntityHealth() return 200 end
function NetworkGetEntityOwner() return 1 end
function NetworkGetNetworkIdFromEntity(id) return id + 400 end
function DoesEntityExist(id) return coords[id] ~= nil end
function CreatePed()
    spawned = spawned + 1
    coords[spawned + 10] = zone.coords
    return spawned + 10
end
function FreezeEntityPosition(id, value) frozen[id] = value end
function DeleteEntity(id) coords[id] = nil end
function SetEntityOrphanMode() end
function GetCurrentResourceName() return 'jonathan_animal' end
function TriggerClientEvent(name, src, ...)
    messages[src] = { name = name, data = { ... } }
    if name == 'esx_pedcapture:reserved' then
        local id, busy = ...
        assert(type(busy) == 'boolean')
        local changes = reservations[src]
        changes[#changes+1] = { id = id, busy = busy }
    end
end
function RegisterNetEvent(name, fn) callbacks[name] = fn end
AddEventHandler = RegisterNetEvent
function CreateThread(fn) threads[#threads+1] = coroutine.wrap(fn) end
Wait = coroutine.yield
local function send(src, action, ...)
    source = src
    callbacks['esx_pedcapture:' .. action](...)
end
local far = vector3(1000, 0, 0)
dofile('server/main.lua')
local maintain, guard = threads[1], threads[2]
assert(not callbacks['esx_pedcapture:tryCapture'])
maintain()
assert(messages[1].data[2][1].id == 1 and messages[2].data[2][1].id == 1)
maintain()
assert(spawned == 1)
send(1, 'begin', 1, 1)
assert(frozen[11])
local observer = reservations[2]
assert(#observer == 1 and observer[1].id == 1 and observer[1].busy, 'nearby player must see the reservation')
-- The same snapshot must work for a late joiner that missed the original event.
send(2, 'ready')
maintain()
assert(messages[2].name == 'esx_pedcapture:roster' and messages[2].data[2][1].reserved)
assert(#observer == 1, 'no extra reservation updates on zone ticks')
send(2, 'begin', 1, 2)
assert(messages[2].data[2] == 'cancelled')
assert(#observer == 1)
send(1, 'finish', 1)
assert(not frozen[11] and stock.rein == 8)
assert(#observer == 2 and not observer[2].busy)
print('PASS shared zone, occupancy lock and early finish')

local function start(id)
    now = now + 500
    send(1, 'begin', 1, id)
end
start(3)
send(1, 'cancel', 3)
assert(not frozen[11] and stock.rein == 8)
assert(not observer[#observer].busy)
start(4)
coords[1] = far
guard()
assert(not frozen[11])
coords[1], buckets[1] = zone.coords, 9
start(5)
assert(not frozen[11])
buckets[1] = nil
start(6)
now = now + 7600
guard()
assert(not frozen[11])
start(7)
local beforeDrop = #reservations[1]
callbacks.playerDropped()
assert(not frozen[11])
assert(#reservations[1] == beforeDrop)
assert(not observer[#observer].busy)
assert(stock.rein == 8 and stock.fragment == 0)
print('PASS cancellation, proximity, routing bucket, expiry and disconnect')

start(8)
stock.rein = 0
now = now + 2500
send(1, 'finish', 8)
assert(stock.rein == 0 and stock.fragment == 0)
stock.rein, capacity = 8, 1
start(9)
now = now + 2500
send(1, 'finish', 9)
assert(stock.rein == 8 and stock.fragment == 0)
capacity, entry.catchChance = 10, 0
start(10)
now = now + 2500
send(1, 'finish', 10)
assert(stock.rein == 7 and stock.fragment == 0 and coords[11])
assert(not observer[#observer].busy)
start(11)
assert(not frozen[11])
now, entry.catchChance = now + 5000, 100
start(12)
now = now + 2500
local beforeCatch = #observer
assert(observer[beforeCatch].busy)
send(1, 'finish', 12)
send(1, 'finish', 12)
assert(stock.rein == 6 and stock.fragment == 2 and not coords[11])
assert(#observer == beforeCatch, 'a removed animal must not be advertised as available')
print('PASS inventory recheck, capacity, failed roll, cooldown and single payout')

maintain()
assert(spawned == 2)
send(2, 'begin', 2, 13)
assert(frozen[12] and observer[#observer].busy)
local beforeRemoval = #observer
coords[12] = far
now = now + 1000
maintain()
assert(not coords[12] and spawned == 2)
assert(#observer == beforeRemoval, 'do not reopen a target removed during a hold')
now = now + 9000
maintain()
assert(spawned == 3)
coords[1], coords[2] = far, far
now = now + 15000
maintain()
assert(not coords[13])
coords[1] = zone.coords
maintain()
assert(coords[14])
callbacks.onResourceStop('jonathan_animal')
assert(not coords[14])
print('PASS refill interval, out-of-zone, idle and resource cleanup')

-- The client must stop immediately on key release, including while waiting for a reply.
callbacks, threads = {}, {}
local held, pressed, sent, nui = false, false, {}, {}
function PlayerPedId() return 1 end
function NetworkDoesEntityExistWithNetworkId(id) return coords[id-400] ~= nil end
function NetToPed(id) return id-400 end
function NetworkHasControlOfEntity() return false end
function GetGameplayCamCoords() return coords[1] end
function GetGameplayCamFov() return 60 end
function World3dToScreen2d() return false end
function IsEntityDead() return false end
function IsControlJustPressed() return pressed end
function IsControlPressed() return held end
function TriggerServerEvent(event, ...) sent[#sent+1] = { event, ... } end
function SendNUIMessage(data) nui[#nui+1] = data end
local ready
function RegisterNUICallback(name, fn) assert(name == 'ready'); ready = fn end
local function reload()
    local before, ok = #sent, false
    ready({}, function(response) ok = response.ok end)
    assert(ok and #sent == before, 'restoring the overlay must not send a capture command')
end
function DoesAnimDictExist() return false end
function ESX.GetPlayerData() return {} end
function ESX.ShowNotification() end
dofile('client/main.lua')
local scan, frame = threads[1], threads[2]
assert(scan() == 750 and frame() == 200)
coords[15] = coords[1]
send(1, 'roster', 1, { { id = 5, netId = 415, model = entry.model } })
assert(scan() == 250)
local function press()
    pressed, held = true, true
    assert(frame() == 0)
    pressed = false
    assert(sent[#sent][1] == 'esx_pedcapture:begin' and sent[#sent][2] == 5)
end
press()
reload()
assert(#nui == 0, 'a pending reservation has no progress yet')
held = false
frame()
send(1, 'granted', 1, 2500)
assert(sent[#sent][1] == 'esx_pedcapture:cancel' and nui[#nui].action == 'hide')
press()
send(1, 'granted', 2, 2500)
assert(nui[#nui].action == 'show' and nui[#nui].label == entry.label)
now = now + 1250
frame()
assert(nui[#nui].value == 50)
reload()
assert(nui[#nui].action == 'show' and nui[#nui].value == 50 and nui[#nui].duration == 2500)
local count = #nui
frame()
assert(#nui == count)
held = false
frame()
assert(nui[#nui].action == 'hide' and sent[#sent][1] == 'esx_pedcapture:cancel')
press()
send(1, 'granted', 3, 2500)
now = now + 2500
frame()
assert(sent[#sent][1] == 'esx_pedcapture:finish' and sent[#sent][2] == 3)
reload()
assert(nui[#nui].action == 'hide', 'a completed hold must stay hidden')
count = #sent
frame()
assert(#sent == count)
send(1, 'result', 3, 'caught', 'OK')
send(1, 'roster', 1, {})
assert(scan() == 750 and frame() == 200)
print('PASS client idle pacing, cancellation, stale grant, progress deduplication and completion')

-- Both animals are within reach. The nearest one is held by another player.
now = now + Config.CaptureCooldown
coords[16] = vector3(2, 0, 0)
local function roster(busy)
    send(65535, 'roster', 1, {
        { id = 5, netId = 415, model = entry.model, reserved = busy },
        { id = 6, netId = 416, model = entry.model, reserved = false },
    })
end
local function choose(expected)
    local before = #sent
    pressed, held = true, true
    frame()
    pressed = false
    if expected then
        assert(#sent == before + 1 and sent[#sent][1] == 'esx_pedcapture:begin' and sent[#sent][2] == expected)
        held = false
        frame()
    else
        assert(#sent == before, 'do not start a request when every target is reserved')
    end
end
roster(true)
scan()
choose(6)
send(65535, 'reserved', 6, true)
send(1, 'reserved', 6, false)
choose(nil)
send(65535, 'reserved', 5, false)
choose(5)
roster(true)
choose(6)
send(65535, 'reserved', 6, true)
send(65535, 'reserved', 999, false)
choose(nil)
roster(false)
press()
local request = sent[#sent][3]
send(65535, 'reserved', 5, true)
send(65535, 'granted', request, Config.CaptureDuration)
now = now + Config.CaptureDuration
frame()
assert(sent[#sent][1] == 'esx_pedcapture:finish' and sent[#sent][2] == request)
print('PASS reservation updates, occupied targets, late arrivals and uninterrupted owner hold')
