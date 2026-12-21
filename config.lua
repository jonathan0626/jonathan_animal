Config = {}

-- Register both inventory items before starting this resource.
Config.RequiredItem = "rein"
Config.RequiredItemCount = 1
Config.CaptureDuration = 2500 -- Hold E for this many milliseconds.
Config.CaptureCooldown = 5000 -- After a completed attempt (success or failure).
Config.StunDuration = 1000    -- Failed rolls only. Set to 0 to disable.
Config.DrawDistance = 10.0
Config.InteractDistance = 2.5

-- Vanilla animal models. Each reward rolls independently after a successful catch.
Config.CatchablePeds = {
    {
        model = "a_c_deer",
        label = "野鹿",
        catchChance = 40,
        rewards = {
            { item = "ride_key_fragment", label = "Mount Key Fragment", chance = 95, min = 1, max = 3 },
        },
    },
    {
        model = "a_c_boar",
        label = "野豬",
        catchChance = 15,
        rewards = {
            { item = "ride_key_fragment", label = "Mount Key Fragment", chance = 95, min = 1, max = 5 },
        },
    },
    {
        model = "a_c_coyote",
        label = "郊狼",
        catchChance = 10,
        rewards = {
            { item = "ride_key_fragment", label = "Mount Key Fragment", chance = 95, min = 1, max = 3 },
        },
    },
}

-- spawnInterval is in seconds. A total under 100 leaves a chance of no spawn.
Config.SpawnZones = {
    {
        coords = vector3(4843.9165, -4597.9521, 17.1735),
        radius = 20.0, spawnInterval = 120, maxPeds = 3,
        possiblePeds = {
            { model = "a_c_deer", chance = 100 },
        },
    },
    {
        coords = vector3(-782.8676, 1911.1505, 168.2300),
        radius = 20.0, spawnInterval = 120, maxPeds = 2,
        possiblePeds = {
            { model = "a_c_boar", chance = 100 },
        },
    },
    {
        coords = vector3(2083.3684, 5089.5308, 44.1489),
        radius = 20.0, spawnInterval = 120, maxPeds = 5,
        possiblePeds = {
            { model = "a_c_deer", chance = 50 },
            { model = "a_c_boar", chance = 25 },
            { model = "a_c_coyote", chance = 25 },
        },
    },
}

Config.PedWeapon = "WEAPON_UNARMED"
Config.PedHostile = false
Config.FreezeSpawnedPeds = false
Config.PedInvincible = true
Config.CaptureAnim = { dict = "mini@repair", anim = "fixing_a_player", duration = 5000 }

Config.Text = {
    floatingHelpHasItem = "Hold ~y~[E]~w~ to capture",
    floatingHelpNoItem = "Missing capture tool",
    notEnoughItem = "You need a capture tool.",
    captureSuccess = "Capture successful!",
    captureFail = "Capture failed!",
    interrupted = "Capture interrupted.",
    unavailable = "This animal is no longer available.",
    cooldown = "Wait before attempting another capture.",
    noSpace = "Check your inventory and available space.",
}
