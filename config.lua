Config = {}

-- Required item for capture and the amount consumed
Config.RequiredItem = "rein"       
Config.RequiredItemCount = 1

-- Number of button presses required to count as one capture attempt
Config.RequiredPresses = 3

-- Maximum interval (ms) between button presses, exceeding this resets/fails the attempt
Config.PressTimeout = 2000

-- Catchable PEDs and their behavior settings
Config.CatchablePeds = {
    {
        model = "kirby",
        label = "Kirby",
        catchChance = 3, -- Capture success rate (%)
        rewards = {
            { item = "kirby_item",  label = "Kirby Summon Orb", chance = 5, min = 1,   max = 1 },
            { item = "ride_key_fragment", label = "Mount Key Fragment", chance = 95, min = 1,  max = 3 },
        }
    },
    {
        model = "BrnBear",
        label = "Brown Bear",
        catchChance = 15,
        rewards = {
            { item = "bear_item",  label = "Brown Bear Summon Orb", chance = 5, min = 1,   max = 1 },
            { item = "ride_key_fragment", label = "Mount Key Fragment", chance = 95, min = 1,  max = 5 },
        }
    },
    {
        model = "horse",
        label = "Horse",
        catchChance = 40,
        rewards = {
            { item = "horse_item",  label = "Horse Summon Orb", chance = 7, min = 1,   max = 1 },
            { item = "ride_key_fragment", label = "Mount Key Fragment", chance = 93, min = 1,  max = 3 },
        }
    },
    {
        model = "younghorse",
        label = "Young Horse",
        catchChance = 15,
        rewards = {
            { item = "younghorse_item",  label = "Young Horse Summon Orb", chance = 5, min = 1,   max = 1 },
            { item = "ride_key_fragment", label = "Mount Key Fragment", chance = 95, min = 1,  max = 3 },
        }
    },
    {
        model = "rangehorse",
        label = "Race Horse",
        catchChance = 10,
        rewards = {
            { item = "rangehorse_item",  label = "Race Horse Summon Orb", chance = 5, min = 1,   max = 1 },
            { item = "ride_key_fragment", label = "Mount Key Fragment", chance = 95, min = 1,  max = 3 },
        }
    },
    {
        model = "giuly_skelhorse",
        label = "Zombie Warhorse",
        catchChance = 1,
        rewards = {
            { item = "zombiehorse_item",  label = "Zombie Warhorse Orb", chance = 1, min = 1,   max = 1 },
            { item = "ride_key_fragment", label = "Mount Key Fragment", chance = 99, min = 1,  max = 15 },
        }
    },
    -- You can add more catchable PEDs...
}

-- Spawn zones
Config.SpawnZones = {
    {
        coords         = vector3(4843.9165, -4597.9521, 17.1735), -- Zone center
        radius         = 20.0,   -- Radius
        spawnInterval  = 120,    -- Interval (seconds) to check spawns
        maxPeds        = 3,      -- Maximum number of PEDs in the zone
        possiblePeds   = {
            { model = "kirby", chance = 100 },
        }
    },
    {
        coords         = vector3(-782.8676, 1911.1505, 168.2300),
        radius         = 20.0,
        spawnInterval  = 120,
        maxPeds        = 2,
        possiblePeds   = {
            { model = "BrnBear", chance = 100 },
        }
    },
    {
        coords         = vector3(2083.3684, 5089.5308, 44.1489),
        radius         = 20.0,
        spawnInterval  = 120,
        maxPeds        = 5,
        possiblePeds   = {
            { model = "horse", chance = 50 },
            { model = "younghorse", chance = 25 },
            { model = "rangehorse", chance = 20 },
            { model = "giuly_skelhorse", chance = 5 },
        }
    },
    -- Add more zones if needed...
}

-- Settings for spawned PEDs
Config.PedWeapon         = "WEAPON_UNARMED"   -- Weapon given to PED when spawned
Config.PedHostile        = false              -- Whether PEDs are hostile to players
Config.FreezeSpawnedPeds = false              -- Whether PEDs are frozen after spawn
Config.PedInvincible     = true               -- Whether PEDs are invincible

-- Capture animation settings
Config.CaptureAnim = {
    dict     = "mini@repair",
    anim     = "fixing_a_player",
    duration = 5000 -- Duration of the animation (ms)
}

-- On-screen text and interaction messages
Config.Text = {
    floatingHelpHasItem = "Press ~y~[E]~w~ to capture", -- Displayed above PED if player has the required item
    floatingHelpNoItem  = "Missing capture tool",       -- Displayed if the player has no item

    notEnoughItem   = "You do not have enough capture items!",
    captureSuccess  = "Capture successful!",
    captureFail     = "Capture failed!",
    capturing       = "Attempting capture...",
    capturingProg   = "Keep pressing [E] to capture...",
}

-- Distances for 3D text and interaction
Config.DrawDistance     = 10.0
Config.InteractDistance = 2.5
