# Jonathan_Animal

## Introduction

**Jonathan_Animal** is a FiveM script that introduces an interactive **animal capture system** into GTA V.  
Players can encounter, attempt to capture, and earn rewards from various creatures, ranging from horses to fantasy animals like Kirby or zombie warhorses.  

This script enhances roleplay and gameplay immersion by adding dynamic spawning zones, capture mechanics, and reward systems, fully configurable via `config.lua`.

---
<img width="881" height="605" alt="image" src="https://github.com/user-attachments/assets/0c940ba9-7f19-43ce-a9e1-d25345e10fbf" />
<img width="640" height="706" alt="image" src="https://github.com/user-attachments/assets/df0a5e39-1215-400a-a620-448ced604a0c" />

## Features

- 🎯 **Interactive Capture Mechanism** – Players must hold the required item and press keys within a time limit to attempt capturing.  
- 🐎 **Customizable Animals (Peds)** – Define catchable animals with unique models, names, and capture probabilities.  
- 🎁 **Reward System** – Configurable rewards for successful captures (items, fragments, or other custom rewards).  
- 🌍 **Dynamic Spawn Zones** – Animals spawn in specific regions with customizable intervals, limits, and randomization.  
- ⚙️ **Configurable Behavior** – Adjust hostility, invincibility, freezing, or weapon settings for spawned animals.  
- 📜 **Discord Logging** – Automatic logs sent to Discord webhooks for capture attempts and results.  

---

## Installation

1. Clone the repository to your FiveM resources directory:
   ```sh
   git clone https://github.com/JonathanPeng0626/jonathan_animal.git
   ```

2. Add the resource to your server configuration file:
   ```cfg
   ensure jonathan_animal
   ```

---

## Configuration

All gameplay behavior can be customized in **`config.lua`**.  

### Example Catchable Animals

```lua
Config.CatchablePeds = {
    {
        model = "kirby",
        label = "Kirby",
        catchChance = 3, -- Success rate (%)
        rewards = {
            { item = "kirby_item", label = "Kirby Summon Orb", chance = 5, min = 1, max = 1 },
            { item = "ride_key_fragment", label = "Mount Key Fragment", chance = 95, min = 1, max = 3 },
        }
    },
    {
        model = "BrnBear",
        label = "Brown Bear",
        catchChance = 15,
        rewards = {
            { item = "bear_item", label = "Brown Bear Summon Orb", chance = 5, min = 1, max = 1 },
            { item = "ride_key_fragment", label = "Mount Key Fragment", chance = 95, min = 1, max = 5 },
        }
    },
    {
        model = "horse",
        label = "Horse",
        catchChance = 40,
        rewards = {
            { item = "horse_item", label = "Horse Summon Orb", chance = 7, min = 1, max = 1 },
            { item = "ride_key_fragment", label = "Mount Key Fragment", chance = 93, min = 1, max = 3 },
        }
    },
    {
        model = "giuly_skelhorse",
        label = "Zombie Warhorse",
        catchChance = 1,
        rewards = {
            { item = "zombiehorse_item", label = "Zombie Warhorse Orb", chance = 1, min = 1, max = 1 },
            { item = "ride_key_fragment", label = "Mount Key Fragment", chance = 99, min = 1, max = 15 },
        }
    },
}
```

### Example Spawn Zones

```lua
Config.SpawnZones = {
    {
        coords = vector3(2083.36, 5089.53, 44.14),
        radius = 20.0,
        spawnInterval = 120, -- seconds
        maxPeds = 5,
        possiblePeds = {
            { model = "horse", chance = 50 },
            { model = "younghorse", chance = 25 },
            { model = "rangehorse", chance = 20 },
            { model = "giuly_skelhorse", chance = 5 },
        }
    },
}
```

---

## Example Gameplay Flow

1. Player approaches a spawn zone.  
2. Animals (peds) appear randomly within the zone.  
3. Player must hold the **required item** (e.g., `rein`) to attempt a capture.  
4. The capture sequence involves holding **[E]** while a progress animation plays.  
5. Success or failure is determined by probability, with rewards granted on success.  
6. All attempts are logged to **Discord Webhook** for tracking.

---

## License

This project is licensed under the **MIT License**.  
See the LICENSE file for details.

---

## Contributing

Contributions are welcome!  
If you wish to improve this script, feel free to fork the repo and submit a Pull Request.

---

## Contact

If you have any questions or feedback, please reach out.  
Your input is greatly appreciated.
