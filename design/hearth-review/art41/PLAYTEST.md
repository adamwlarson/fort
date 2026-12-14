# Fort 41 | Siege performance

[Frame times for Fort 40](Fort40.csv) · [Frame times for Fort 41](Fort41.csv) · [Upgrade timings](Expansions.csv) · [Gameplay checks](Checks.csv) · [Release notes](../../../RELEASE_NOTES_41.md)

Across 45 seconds with at least 450 active raiders, the eight-player host averaged **34.4 FPS**, up from **18.4 FPS**. The staged four-player siege with extra enemy health is still the slowest test at **27.7 FPS**. This build does not sustain 60 FPS in the biggest fights.

## Where the time went

At Hearth 3 the night raid spawns 130 metres from the keep. The eastern arc crossed the solid upper shelf of Rustscar Quarry. Some troops appeared underneath the terrace and repeatedly tried to step up through the retaining wall. A diagnostic run attributed over 5 ms per frame to Sappers at a single section of wall. This was easy to miss in a fight staged at the gate.

The director now spreads those ground spawns outside the terrace on the same flank at the same radius. The quarry still has its original rendered stonework. Collision follows three staggered stone courses and two iron braces on each wall section. Dwarves climbed both ramps and harvested ore in the traversal check.

The eight-player run kept a rendered Windows host and seven separate headless clients connected over loopback. The release spawned 563 enemies over a minute and reached 500 active raiders. During the assault, average enemy simulation fell from 26.7 to 6.9 ms and draw calls fell from 4,428 to 3,899. In the courtyard simulation fell from 30.5 to 8.6 ms. The improvement is for the complete pass, which also includes route reuse, animation sharing and less repeated work in the raid loop.

## Encounter results

| Scene | Fort 40 FPS | Fort 41 FPS | Fort 40 p95 ms | Fort 41 p95 ms |
|---|---:|---:|---:|---:|
| Live host, eight players · Dusk | 87.5 | 81.2 | 19.6 | 20.1 |
| Live host, eight players · Advance | 28.7 | 39.2 | 54.5 | 36.7 |
| Live host, eight players · Assault | 17.5 | 36.3 | 67.5 | 33.5 |
| Live host, eight players · Courtyard | 16.5 | 32.2 | 69.4 | 39.5 |
| Staged host, four players · Gate boss | 85.1 | 80.7 | 15.8 | 17.4 |
| Staged host, four players · 200 raiders | 51.6 | 57.2 | 24.6 | 22.8 |
| Staged host, four players · 350 raiders | 32.6 | 40.4 | 40.8 | 30.6 |
| Staged host, four players · 500 raiders | 22.5 | 27.7 | 52.4 | 44.8 |
| Staged host, four players · Gate close-up | 30.6 | 33.9 | 39.0 | 35.5 |
| Offline, four dwarves · Gate boss | 97.4 | 91.4 | 14.0 | 15.2 |
| Offline, four dwarves · 200 raiders | 55.7 | 61.6 | 24.1 | 21.8 |
| Offline, four dwarves · 350 raiders | 40.0 | 46.0 | 30.3 | 28.5 |
| Offline, four dwarves · 500 raiders | 26.8 | 33.3 | 43.3 | 35.6 |
| Offline, four dwarves · Gate close-up | 36.0 | 40.6 | 33.1 | 29.7 |
| Solo · Keep by day | 232.7 | 153.0 | 6.1 | 10.3 |
| Solo · First night | 195.6 | 172.2 | 8.4 | 8.1 |
| Solo · Frontier travel | 156.7 | 139.3 | 9.6 | 11.2 |
| Roads · Bramblewick festival | 139.8 | 128.3 | 9.7 | 11.0 |
| Roads · Starfall festival | 125.1 | 110.4 | 11.8 | 13.6 |
| Home · Eight dancers | 176.1 | 166.6 | 7.5 | 8.2 |
| Home · Tavern catalogue | 167.8 | 153.2 | 8.3 | 9.3 |

The four-player and eight-player rows are different encounters. Each staged cohort has enough health to keep fighting at the gate. It can cost more than a larger party facing a live raid.

The 60 FPS budget is 16.67 ms. In the new courtyard run, 144 of 484 frames still took more than 33.33 ms. The first frame of the live dusk window took 119 ms. Two earlier runs with the quarry fix, before the last camera scheduling adjustment, averaged 30.5 and 35.6 FPS during the assault and 26.9 and 29.1 in the courtyard. The live results vary with spawn timing, path choices, the state of the defenses and competing processes on the test PC.

Lighter scenes varied more between runs. The solo and road numbers were lower than the earlier Fort 40 run. The first Fort 41 home pass also measured just 110 FPS with eight dancers. For a [back-to-back home comparison](HomeRecheck.csv) I ran the Fort 40 and final Fort 41 executables consecutively. The same dance measured 169.0 and 166.6 FPS respectively. The catalogue measured 154.2 and 153.2 FPS. The table pairs the original baseline with the final home pass. The home comparison includes all three runs. These measurements cannot isolate the cause of the earlier slowdown.

## Expanding the Hearth

The old public upgrade call took 218–460 ms. On Fort 41, allowing daylight preparation to finish brought it to 63–103 ms across the seven upgrades. The first upgrade took 98 ms of synchronous work, with 166 ms from the upgrade request to the next sampled frame. Later requests reached the next sampled frame in 99–133 ms. These are still visible pauses.

The game prepares a single upcoming band over 145–229 frames in this test. Preparation pauses at night. The measurements include normal rendering and simulation during preparation. The longest frame in those preparation windows was 32.2 ms. The tier test waits for preparation to finish. The separate solo run issues subsequent upgrades just 40 frames apart.

The first upgrade in the solo run took 114 ms. Tiers three through eight took 214–279 ms each when forced through the remaining work. Loading an existing expanded world or a fast sequence of upgrades can still stall the game.

## Preserving the scene

- Camera range, fog, foliage distances and density, shadow settings, render resolution, attack cadence and population caps are unchanged. A distant walking or idle raider uses the original mesh with its animation sampled at 60 Hz and interpolated in the shader. Full rigs handle close combat, attack cues, hits, deaths and elites.
- The [original](Walk_original.png) and [shared](Walk_batch.png) walk frames show the models under the same lighting. The rendered comparison checks both poses for eleven models under identical lights and camera position. Of the sampled foreground pixels, 18 of 24,868 idle samples and 321 of 24,438 walking samples exceeded a summed RGB difference of 0.125. It also checks phase continuity, crossing the distance boundary repeatedly and returning to the full rig for attacks.
- A separate camera test counts 64 raiders each frame. Turning the camera away releases all shared slots while preserving the original meshes. Turning back repopulates them. Moving up close, attacking and taking damage restore the individual rigs without missing or duplicated bodies.
- The expansion test compares every prepared height and terrain weight to a synchronous bake through tier four and checks the activated collision maps. Hidden preparation adds no early collisions or resources. A partial cache followed by a jump directly to tier six also passed.
- All 23 test runs in the linked matrix passed. The packaged executable also passed the pose and paint comparison. Packaged multiplayer tests covered saved-world rejoin for four players, shared housing for two, an eight-dwarf raid and rejection of a ninth connection.

## Method

The comparison uses the Fort 40 Windows release at 8ec0ea0 and the Fort 41 Windows release. Both ran with Godot 4.5.2 Compatibility at 1920 × 1080, V-sync disabled, on the same Ryzen 7 7800X3D and GeForce RTX 5090. These are uncapped engine frame intervals. The host runs the simulation and rendering. The other local game processes run without graphics, capped at 60 FPS. The results do not measure guest graphics performance, internet latency or other PCs.

The main world uses seed 3434, normal terrain and wildlife. The first night uses one protected stationary player and two towers. The four-player stress test places 40 walls, eight towers, a gate boss and high-health enemy cohorts. The camera orbits the battlefield, then moves to the gate. The eight-player fight uses the live night-ten director, standard enemy health, stationary protected players and reinforced defenses. The courtyard window uses a close camera. Village and home views use their own existing scripted fixtures. Offline crews are simulated players within one process.

Each release row uses one timed window per build. FPS is the sample count divided by elapsed time. P95 is the nearest-rank 95th percentile of frame intervals. Neither OS nor engine caches were reset. Staging, warm-up and screenshots are outside the windows. Engine stage timers can overlap and do not sum to frame time. The two main CSV files cover 68,329 frames across 36 matched windows per build. The solo, village and expansion runs used the build immediately before a final camera scheduling change. The four-player raid, eight-player raid and home runs include that change.

## Reproduction

Run from the project root with a release at `build/Fort41/Fort.exe`. Run each command separately with an unused label. The runner isolates application data and writes logs and CSVs under `build/perf41/<label>`. The tests never connect to public servers.

```powershell
& ./tests/run_performance41.ps1 -Mode tiers -Label tiers
& ./tests/run_performance41.ps1 -Mode host -Players 8 -Live -Label live8
& ./tests/run_performance41.ps1 -Mode host -Players 4 -Label host4
& ./tests/run_performance41.ps1 -Mode offline -Players 4 -Label offline4
& ./tests/run_performance41.ps1 -Mode solo -Label solo
& ./tests/run_performance41.ps1 -Mode roads -Label roads
& ./tests/run_performance41.ps1 -Mode home -Label home
python tests/summarize_performance41.py build/perf41/live8 build/perf41/host4 build/perf41/offline4 build/perf41/solo build/perf41/roads build/perf41/home -o build/perf41/summary.csv
```

For a rendered comparison, run Godot with `--path . --windowed --resolution 1280x720 --script res://tests/crowd41_test.gd -- --fort-test --out=build/perf41/comparison`. Run `tests/expansion41_test.gd` with and without `--headless`. After changing source models, regenerate the corresponding resources with the headless scripts `tests/bake_crowd41.gd` and `tests/bake_hulls41.gd` before exporting.