# Fort 35 playtest record

[Release notes](../../RELEASE_NOTES_35.md) · [Trial data](BeaconTrials.csv) · [Original review](PLAN.md)

## What I played

I used a fixed-step Godot input driver with isolated application data, dummy audio and no autosave. In the Windows build I started solo as Iron Vanguard on seed 8402. I walked to both suggested north sites, placed the foundations and held interact to finish each. The towers cost 36 wood and 16 stone. I voted for dusk early and defended from beside the fire with the starter equipment, Ground Slam against groups, and repairs. I reached dawn after 85 seconds with 184 hearth health, no downs, 141 defeated, 12 wood spent and a peak of 72 raiders. The attack came from the north. The first enemy to get into striking range of the fire arrived on its west face after pathfinding around the keep.

A separate source run standing directly in front of the hearth fell at 63 seconds. Another source run guarding the side of the fire reached dawn with 340 health left. Target choice, positioning and ability timing matter, and the engine does not produce an identical outcome every time. The same-map retry preserves the map seed and starts a fresh party run.

## Controlled first nights

The [trial driver](../../tests/beacon35_trials.gd) runs a live host at a fixed 60 Hz. It places completed towers, sets the repair reserve, keeps the same starting positions, attacks nearby enemies and requests repairs. Vanguard uses Ground Slam against a group, Warden heals when hurt, and Engineer attempts the field turret. No one moves or dashes. This is a disadvantage for Scout. The controlled runs exclude travel and construction time. Only the rendered playthroughs exercise the entire input sequence.

| Layout | Repair wood at dusk | Reached dawn | Sample |
|---|---:|---:|---|
| Guide, no towers | 12 | 4 of 16 | Four roles on four maps |
| Guide, two towers | 12 | 10 of 16 | Four roles on four maps |
| Split, no towers | 24 | 4 of 16 | Four roles on four maps |
| Split, two towers | 24 | 14 of 16 | Four roles on four maps |
| Guide, Scout, two towers | 24 | 1 of 4 | Extra repair wood |
| Guide, Scout, three towers | 12 | 4 of 4 | Extra materials for construction |
| Split, two towers, mixed parties | 24 | 3 of 3 | One run each with 2, 4 and 8 server-side dwarves |

In the guided two-tower group with 12 wood, Vanguard and Engineer each reached dawn four times, Warden twice and Scout zero times. The extra Scout rows explore ways to use daylight. They spend different amounts of gathered resources. The fixed position favors some roles, so these results cannot predict human win rates. A live test of Scout movement, Warden timing and the transition to night two is still worthwhile.

**CSV guide.** Layout “guide” uses the game's legal placement search, and “split” uses fixed sites at x 4 and z ±8.5. Party counts simulated dwarves including the host. Reserve is starting wood available for repairs. Hold is elapsed seconds, remaining is hearth health, wood counts recorded repair spending, and repair window is the longest uninterrupted regroup message in seconds. False calls count 0.1-second samples with a nearby attacker within six metres during a regroup message. All 75 runs recorded zero such samples. The seed set is 8402, 4257, 2491 and 8400. The party runs use 8402.

## Verification

- The beacon test checks 20 day forecasts against the lit marker, a legal site and the first assault. It also covers construction, warning timing, interrupted attacks, saves, both bell choices and retry protection.
- The interface test checks the 1280 × 720 layout, including long names, the full resource strip, world map, build tabs, settings, plans and late-game menus. The separate rendered pass checked 29 views and states. Some late-game scenes use staged resources.
- Four local processes tested a raid, dawn, a defeat and a same-seed retry. Eight local processes plus an overflow client exercised roster limits, reconnects, the gate race and shared stock. These tests use loopback. The party balance trials above are separate.
- Godot reported two 349,524-byte GL texture cleanup warnings on shutdown. Immediate forced test exits also reported audio resources still in use. Allowing half a second for teardown cleared the audio warnings in the rendered Windows playthrough. No extended memory, WAN, human-party or full-campaign test was performed.
