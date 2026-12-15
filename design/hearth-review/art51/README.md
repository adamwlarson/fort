# Fort 51 · Blackthorn Legion playtest

## Inside Briarwatch

![The Blackthorn patrol and its commander](ranks.jpg)

From left to right, the Thornshield protects nearby casters, Vargan commands the garrison, the Briarhound circles the party and the Thornseer marks the ground under its target. The [approach](approach.jpg), [gate](gate.jpg), [captive](captive.jpg), lineup and [ring](cast.jpg) are staged in the Godot scene with a free camera. The [fight](battle.jpg) shows the normal player camera and combat HUD.

## What the tests cover

The fixed 60 Hz control test starts the default dwarf outside the south entrance with Hearth 2 already unlocked. It uses movement, the starting axe and E. The packaged run freed Mira, defeated the patrol and Vargan, dodged his attacks and claimed the chest. It finished at 137 of 150 health. The test excludes leveling the Hearth and traveling to the gates.

The encounter suite checks both rescue choices, retreat and return, shared rewards, a mid-fight save, interrupted warnings, reinforcement limits and night pressure. The migration fixture came from the Fort 50 Windows build. The dwarf stood inside a future tower and had damaged one guard. Fort 51 moved the dwarf to the entrance, preserved the active fight and kingdom, then saved to a second slot. The original file retained its SHA-256.

The local network driver connected a host and seven guests to the packaged game. It stages combat and races guest interactions. It checks the late join, the shared rescue, a synchronized warning, the commander replacing an existing enemy ID and exactly one chest payout. A separate two-player test used the local Buildcade launcher and relay. It covered joining by room code, a guest rescue and claim, host save and resume, disconnect handling and the launcher's own session and save tests. No production accounts or public rooms were used.

## Windows performance

The release executable ran at 1920 × 1080 on an RTX 5090 with VSync disabled. Each sample ran for 4.5 seconds after a 1.25 second warmup, with eight dwarves simulated in one process. The siege included four Legion raiders. These are short local measurements. Hardware, player builds and network conditions will affect results.

| Encounter | Peak enemy entries | Mean FPS | 95th percentile frame time | 99th percentile frame time |
| --- | ---: | ---: | ---: | ---: |
| Patrol | 15 | 173.5 | 8.10 ms | 9.09 ms |
| Vargan with reserves | 12 | 173.4 | 8.22 ms | 9.30 ms |
| Night 11 siege | 226 | 109.3 | 13.27 ms | 15.77 ms |

## Repeat the checks

Run in PowerShell from the checkout root with the Godot 4.5.2 project imported. The migration test requires a dedicated fixture directory and a Fort 50 export. The Buildcade test uses the launcher checkout's local test services.

```powershell
$engine = '.tools/godot45/Godot_v4.5.2-stable_win64_console.exe'
& $engine --headless --path . --script tests/blackthorn51_test.gd -- --fort-test
& $engine --headless --path . --fixed-fps 60 --script tests/blackthorn51_play.gd -- --fort-test
& $engine --resolution 1600x900 --path . --script tests/blackthorn51_review.gd -- --fort-test
& $engine --resolution 1920x1080 --disable-vsync --path . --script tests/blackthorn51_perf.gd -- --fort-test
& tests/run_network.ps1 -Driver blackthorn51_network_driver -Players 8
```
