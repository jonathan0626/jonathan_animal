-- Deterministic when supplied with a test random source.
AnimalRules = {}
local rules = AnimalRules

local function positiveInt(value)
    return type(value) == 'number' and value >= 1 and math.tointeger(value) ~= nil
end

local function percent(value)
    return type(value) == 'number' and value >= 0 and value <= 100
end

function rules.models(config)
    assert(type(config.RequiredItem) == 'string' and config.RequiredItem ~= '' and
        positiveInt(config.RequiredItemCount), 'Invalid capture item or amount')
    assert(positiveInt(config.CaptureDuration or 2500), 'Invalid CaptureDuration')
    assert((config.CaptureCooldown or 5000) >= 0 and (config.StunDuration or 1000) >= 0,
        'Cooldown and stun cannot be negative')
    assert(config.InteractDistance > 0 and config.DrawDistance >= config.InteractDistance,
        'DrawDistance must cover InteractDistance')
    local models = {}
    for i, entry in ipairs(config.CatchablePeds) do
        assert(type(entry.model) == 'string' and entry.model ~= '' and not models[entry.model],
            'Missing or duplicate model at CatchablePeds[' .. i .. ']')
        assert(percent(entry.catchChance), 'Invalid catchChance for ' .. entry.model)
        for _, reward in ipairs(entry.rewards or {}) do
            assert(type(reward.item) == 'string' and reward.item ~= '' and percent(reward.chance)
                and positiveInt(reward.min) and positiveInt(reward.max) and reward.max >= reward.min,
                'Invalid reward for ' .. entry.model)
        end
        models[entry.model] = entry
    end
    for i, zone in ipairs(config.SpawnZones) do
        assert(zone.coords and zone.radius > 0 and positiveInt(zone.maxPeds)
            and positiveInt(zone.spawnInterval) and #zone.possiblePeds > 0, 'Invalid zone ' .. i)
        local total = 0
        for _, option in ipairs(zone.possiblePeds) do
            assert(models[option.model] and percent(option.chance), 'Invalid model or chance in zone ' .. i)
            total = total + option.chance
        end
        assert(total > 0 and total <= 100, 'Zone ' .. i .. ' model chances must total 1-100')
    end
    return models
end

function rules.pick(options, random)
    local draw, total = random() * 100, 0
    for _, option in ipairs(options) do
        total = total + option.chance
        if draw < total then return option.model end
    end
end

function rules.roll(animal, random)
    if random() * 100 >= animal.catchChance then return false, {} end
    local rewards = {}
    for _, reward in ipairs(animal.rewards or {}) do
        if random() * 100 < reward.chance then
            rewards[#rewards + 1] = {
                item = reward.item,
                label = reward.label or reward.item,
                count = random(reward.min, reward.max),
            }
        end
    end
    return true, rewards
end

function rules.hasTool(player)
    local item = player and player.getInventoryItem(Config.RequiredItem)
    return item and type(item.count) == 'number' and item.count >= Config.RequiredItemCount or false
end

-- ESX checks per-item capacity. Also check cumulative weight across distinct rewards.
function rules.canReceive(player, rewards)
    local totals, weight = {}, 0
    for _, reward in ipairs(rewards) do
        if reward.item ~= 'money' then
            totals[reward.item] = (totals[reward.item] or 0) + reward.count
        end
    end
    for name, count in pairs(totals) do
        local item = player.getInventoryItem(name)
        if not item or not player.canCarryItem(name, count) then return false end
        weight = weight + (item.weight or 0) * count
    end
    if weight > 0 and player.getWeight and player.getMaxWeight then
        return player.getWeight() + weight <= player.getMaxWeight()
    end
    return true
end
