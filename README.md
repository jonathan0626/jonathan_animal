<picture>
  <source media="(max-width: 640px)" srcset="./docs/images/cover-mobile.webp">
  <img src="./docs/images/cover.webp" width="100%" alt="Animal Capture · FiveM">
</picture>

Run timed wildlife encounters on a FiveM server. Players hold **E** near an animal while the server checks distance, inventory and eligibility for a reward.

<p align="center">
  <a href="#install">Install</a> &nbsp;·&nbsp;
  <a href="#configure">Configure</a> &nbsp;·&nbsp;
  <a href="#verify">Verify</a>
</p>

<details>
<summary>Capture overlay · Current NUI preview</summary>

<p align="center">
  <img src="./docs/images/prompt.webp" width="363" alt="Deer capture at 68 percent with instructions to hold E or release to cancel">
</p>

Earlier gameplay screenshots · [Scene 1](https://github.com/user-attachments/assets/0c940ba9-7f19-43ce-a9e1-d25345e10fbf) · [Scene 2](https://github.com/user-attachments/assets/df0a5e39-1215-400a-a620-448ced604a0c)

</details>

## Install

Requires **OneSync** and **ESX Legacy** with the standard inventory functions, including `canCarryItem`. The cover shows a custom server setup. This resource ships with vanilla animal references and a capture overlay. Custom models and riding mechanics are separate.

1. From your server's `resources` directory, clone the resource.

   ```sh
   git clone https://github.com/jonathan0626/jonathan_animal.git
   ```

2. Register `rein` and `ride_key_fragment` in the ESX inventory, or substitute your own item IDs in [config.lua](config.lua).
3. Start these resources in order in `server.cfg`.

   ```cfg
   ensure es_extended
   ensure jonathan_animal
   ```

## Configure

Adjust [config.lua](config.lua) and restart the resource. The included zones use deer, boar and coyotes. They run in the default routing bucket.

| Setting | Default | Behavior |
| --- | --- | --- |
| `RequiredItem`, `RequiredItemCount` | `rein`, 1 | Cost per completed attempt, including failed rolls |
| `DrawDistance` | 10 m | Display nearby hints |
| `InteractDistance` | 2.5 m | Stay within this distance while holding E |
| `CaptureDuration` | 2,500 ms | Hold time after the server accepts the request |
| `CaptureCooldown` | 5,000 ms | Delay after a completed attempt |
| `StunDuration` | 1,000 ms | Ragdoll after a missed catch. Set to 0 to disable |

For a single test area, replace `Config.SpawnZones` with this block. Set the center to a walkable spot on your map.

```lua
Config.SpawnZones = {
    {
        coords = vector3(2083.3684, 5089.5308, 44.1489),
        radius = 20.0,
        spawnInterval = 120, -- seconds between refill checks
        maxPeds = 3,
        possiblePeds = {
            { model = "a_c_deer", chance = 75 },
            { model = "a_c_boar", chance = 25 },
        },
    },
}
```

A zone selects one model per free slot. Chances below a combined 100% leave a possibility of an empty slot. Each model has its own `catchChance`. After a catch, each reward rolls separately, so a successful capture can still yield no items.

### Runtime

- The server checks zones every two seconds, shares a roster with nearby players and removes animals after 15 seconds without nearby players.
- While someone holds **E**, other players see prompts for available animals only. Pressing **E** selects the nearest free animal in reach. Players entering the zone mid-capture receive the current reservations.
- The server grants a single reservation per animal and rechecks the target, elapsed time, proximity and tools before it settles the attempt. Leaving range or releasing **E** cancels the hold without consuming an item.
- The overlay runs locally and shows the animal name and progress. The server enforces elapsed time and eligibility. Physical key presses are client input.

### Upgrading

Back up existing settings and restart both scripts together. See [migration notes](docs/migration.md) for custom animals, reward tables, server events and timing.

Discord logging is optional and disabled by default. For completed outcomes, set `jonathan_animal_webhook` with a private server-side `set` directive. Keep credentials out of shared configuration and source control. Rotate any previously published webhook before use.

## Verify

From the repository root, run the Lua 5.4 tests and the optional Node.js overlay test. They use local fixtures and require no running game server.

```sh
lua tests/run.lua
node --test tests/overlay.test.cjs
```

For a live check, use two players in the same zone.

1. Give each player one `rein`. Both should see the same animals, up to `maxPeds`.
2. Start a hold, then release E early. Check that progress disappears and no item is removed.
3. Approach two animals together. Have one player hold **E** on the closer one. The other player should see only the second prompt. Release **E** before the hold ends and check that the first prompt returns.
4. Finish a hold. Verify that one tool is consumed, the cooldown begins and the server applies the configured outcome.
5. Stop the resource. Its animals and any active overlay should disappear.

<p align="center">
  <a href="https://github.com/jonathan0626#fivem-scripts"><picture><source media="(max-width: 720px)" srcset="./docs/images/j-tech/all-mobile.svg"><img width="100%" src="./docs/images/j-tech/all.svg" alt="J-Tech Scripts — All 12 FiveM scripts"></picture></a><br>
  <a href="https://github.com/jonathan0626/jonathan_npc"><picture><source media="(max-width: 720px)" srcset="./docs/images/j-tech/npc-mobile.svg"><img width="33.33%" src="./docs/images/j-tech/npc.svg" alt="Custom NPCs — Animations &amp; labels"></picture></a><a href="https://github.com/jonathan0626/jonathan_items"><picture><source media="(max-width: 720px)" srcset="./docs/images/j-tech/items-mobile.svg"><img width="33.33%" src="./docs/images/j-tech/items.svg" alt="Item Packs — Preview and redeem"></picture></a><a href="https://github.com/jonathan0626/jonathan_bike"><picture><source media="(max-width: 720px)" srcset="./docs/images/j-tech/bike-mobile.svg"><img width="33.33%" src="./docs/images/j-tech/bike.svg" alt="Portable Bikes — Vehicle durability"></picture></a>
</p>
