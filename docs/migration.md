# Moving an existing server to OneSync capture

Save your previous `config.lua` privately before replacing the resource. Start with the new file, then transfer any custom models, zones and inventory IDs you still use. Start add-on model resources before `jonathan_animal`.

## Existing settings

The shared `Config.CatchablePeds` and `Config.SpawnZones` tables keep the same field names. Timing options default to the existing hold, cooldown and stun durations when omitted. The old `RequiredPresses` and `PressTimeout` fields never drove the hold timer. Use `CaptureDuration` in milliseconds.

| Existing zone center | Radius | Cap | Refill interval |
| --- | ---: | ---: | ---: |
| `4843.9165, -4597.9521, 17.1735` | 20 m | 3 | 120 s |
| `-782.8676, 1911.1505, 168.2300` | 20 m | 2 | 120 s |
| `2083.3684, 5089.5308, 44.1489` | 20 m | 5 | 120 s |

The first two zones previously used one custom model each at 100%. The third used the four horse entries in the order below. Use the following reference to transfer existing settings **only if** you have the appropriate assets and inventory definitions. No model files are included.

| Custom model | Third zone chance | Catch chance | Optional item and chance | Fragment chance and amount |
| --- | ---: | ---: | --- | --- |
| `horse` | 50% | 40% | `horse_item` 7% | 93%, 1–3 |
| `younghorse` | 25% | 15% | `younghorse_item` 5% | 95%, 1–3 |
| `rangehorse` | 20% | 10% | `rangehorse_item` 5% | 95%, 1–3 |
| `giuly_skelhorse` | 5% | 1% | `zombiehorse_item` 1% | 99%, 1–15 |
| `BrnBear` | Separate zone | 15% | `bear_item` 5% | 95%, 1–5 |

To restore a custom reward entry, append it after `Config.CatchablePeds` and reference its model in the appropriate zone.

```lua
table.insert(Config.CatchablePeds, {
    model = "horse",
    label = "Horse",
    catchChance = 40,
    rewards = {
        { item = "horse_item", label = "Horse Summon Orb", chance = 7, min = 1, max = 1 },
        { item = "ride_key_fragment", label = "Mount Key Fragment", chance = 93, min = 1, max = 3 },
    },
})
```

Reward entries roll independently. The legacy `money` item still selects the ESX cash account. Each item must be registered. Leave enough inventory capacity for the selected rewards before attempting capture.

## Operational changes

- Use OneSync in routing bucket 0. Replace the client and server code together. Remove other copies of the resource to avoid duplicate zone populations.
- Client-host spawning and the former `tryCapture` payout event are retired. Third-party scripts should use the in-game interaction. The server manages animal IDs and reservations.
- A zone refills according to its own `spawnInterval`. Leaving a zone does not reset that timer.
- Keep the optional webhook in private server configuration. Use `set` rather than a replicated variable. Replace any credentials that appeared in previous revisions.
