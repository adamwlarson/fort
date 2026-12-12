# Fort 37 · Crown of the Vale | Playtest

## What changed on the ground

The forest combines harvestable trees with a distant tree line that follows the terrain. You can fell the nearby trees and wait for regrowth. The far silhouettes are scenery. The wind moves the canopies while the stems remain rooted. The new stone outcrops use one render mesh per ordinary deposit. Ground cover clears under construction sites and returns when the crew removes a foundation.

| Subject | Earlier build | Fort 37 |
| --- | --- | --- |
| Road out of the keep | [Trail](TrailBefore.jpg) | [Canopy](Canopy.jpg) |
| Same five wings around the hearth | [Layout](WingsBefore.jpg) | [Upgraded wings](Wings.jpg) |

[The tier-four hearth](Hearth.jpg) · [Building a wing](Build.jpg) · [Merchant hall](Merchant.jpg) · [Citadel at night](Citadel.jpg)

The comparison uses a fixed inspection camera and staged progression. The upper-tier view uses hearth tier eight and five rank-four wings. It shows the geometry of an advanced fort. The player still needs to earn the resources and build each wing in normal play.

## Playing the Windows build

The final solo run used the exported executable, a fresh isolated profile, world seed 8402, the normal HUD and standard health and supplies. The driver walked a Vanguard to two suggested tower sites, used the interaction input to complete the towers, returned to the fire, called dusk and held attack and repair. It aimed at nearby raiders and triggered the class ability in crowds. The simulation ran at a fixed 60 steps per second. This run tests gameplay, not frame rate.

- The 85-second raid spawned 141 opponents, peaked at 72 active and ended with 141 defeated. The player went down zero times. Twelve wood went to repair and the hearth finished at 328 of 1,000 health.
- [During the attack](FirstNight.jpg) · [Dawn with a clear view of the dwarf](Dawn.jpg)
- The first dawn used to put the new bell support directly between the camera and the player. The sign, bell and supports now hide at close camera range. The final run verified the fix.
- The follow-up checks cover the approach to expanded floors, a path around a stairwell, shared supports between wings of different ranks, vegetation under a floor, duplicate work requests and cancellation. The tower at a shared corner belongs to the taller intact wing, with the keep taking priority.

## Other captures

- [Character terrace](Dwarf.jpg) and [castle planner](Planner.jpg) show the live controls. The interface test opens the hearth, funds it, switches building tabs, opens the map and follows a project through plan, supply and build.
- The construction video uses a scripted camera and a stocked treasury. It calls the normal upgrade, plan, work and cancellation functions. It reaches hearth tier four and merchant rank four. It verifies the exact charge, the fourth-stroke bonus, a break in the streak and the release of temporary geometry.
- The [mounted ride](Ride.jpg) uses a tracking camera with riding unlocked. [The new enemy models](Creatures.jpg) are staged together for inspection. [Charge and song](Charge.jpg) shows the in-world warnings.
- All four videos are silent. The game includes audio. Render automation used a dummy audio device and did not assess the mix.

## Checks

[53 Godot test scripts](Checks.csv) passed across the main run and targeted reruns after fixes. The ledger records the latest successful result for each script. The castle and interface checks also ran with graphics enabled.

The packaged multiplayer drivers used separate processes on the same Windows computer. Each row includes the host.

| Scenario | Players | Verified |
| --- | ---: | --- |
| Vale raiders | 2 | Both warnings, interruption and cleanup on each peer |
| Castle | 4 | Shared work, replicated walls and costs |
| Forestry | 4 | Felling, regrowth and trunk collision |
| Siege | 4 | Alerts, enemy removal and dawn |
| Remodel | 4 | Shared layout and relocation |
| Full crew | 8 | Eight admitted and the ninth connection rejected |

The tests did not cover internet latency or a mixed-hardware party. The runner accepts `-Packaged -Executable build/Fort37/Fort.exe` for this version.

## Frame times

[Benchmark measurements](FrameTimes.csv) cover the start and end of the Fort 37 performance pass on a single RTX 5090. Godot 4.5.2 used the Compatibility renderer at 1280 × 720. The fixed camera looked over a tier-three castle with four dwarves and 48 defenses. The scene warmed up for two seconds before each four-second sample. Draw calls are a single frame count at the end of each sample.

| Seeded enemies | Draw calls before / after | Median before / after | 95th percentile before / after |
| ---: | ---: | ---: | ---: |
| 72 | 10,105 / 4,712 | 16.94 / 15.27 ms | 22.62 / 19.02 ms |
| 500 | 11,645 / 6,356 | 35.71 / 31.90 ms | 45.90 / 42.60 ms |

A separate tier-eight probe with 48 defenses and one raider fell from 13,132 to 4,836 draw calls. The 500-enemy case still has slow frames. These short samples do not establish a frame-rate guarantee for other PCs. Two existing OpenGL texture leak messages appeared at process shutdown, each reporting 349,524 bytes. They also appeared on the prior build. A longer memory soak and lower-end GPU checks remain unverified.

## Windows artifacts

All four files in the ZIP were compared byte for byte by SHA-256 with the release folder.

| File | SHA-256 |
| --- | --- |
| Fort.exe | `3511a5444f84778f170c26fd169cff1535d5fa6309781595bffb96b83cf5d9cf` |
| Fort37-Windows.zip | `f53c841b8dee55686b2502168404b86b82938baffe431f26e18af1ef0ceea2f6` |
