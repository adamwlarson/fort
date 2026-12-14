# Fort 48 playtest notes

The screenshots in this folder are from the Windows export. The review script stages specific encounters with the game's camera, UI, movement and renderer. It advances the fight clock between shots. Timers on those shots do not measure a playthrough.

## What ran

- The scripted solo player used normal input for movement, sprinting and attacking. It aimed, used class abilities, chose Fury, dodged and took shelter. Only the approaches to the portals were skipped. On the fixed 60 Hz run, the Vanguard's three first-depth clears took 64, 77 and 110 seconds in order. These are automated times. The player can read attack geometry precisely. Human clear times and difficulty need a group playtest.
- During tuning an earlier run fell to the Star-Eater with 127 boss HP left. The next run used the safe gaps between rotating spokes instead of relying entirely on dodge timing.
- The Windows export passed 102 dungeon assertions including access checks, real button presses, floor collision, two shield breaks per boss, safe zones, victory, timeout, individual retreat, party wipe, revival, saved return points and disconnects. The Forge, Forge travel and mount suites also passed on the export.
- A separate Fort 46 executable made an isolated Hearth 3 save with an equipped helm. Fort 48 read seed 4177030165, the helm's +10 health and 116 wood, opened all three gates, entered the first dungeon and wrote a fresh checkpoint that put the dwarf outside. No player save was used.
- Windows multiplayer tests used two and eight separate processes on loopback. They exercised invitation delivery, late arrival during the rally, real guest attacks, choice of blessing, shared shelter, personal rewards and the trip home. One player stayed home in the larger run. The driver accelerates room transitions and damage between checkpoints. Internet latency and GameDrop relay behavior are untested for this build.
- The source regression pass covered gameplay, world, Forge, travel, mounts, sky, weapons, saves, roads, maps, interface, gates, recovery, crew, expansion, raid and housing. The final gate clearance change was checked against building, homestead, furnishing, expansion and save tests.

## Performance

The measurements file contains raw frame counts and timings from the Windows executable at 1280 × 720 with VSync off on an RTX 5090. The performance script uses eight local character fixtures with host simulation and synchronized volleys, with no network load. The approach sample lasts two seconds and the three encounter samples last four seconds each after warmup. No view-distance settings were changed in the overworld.

The first development run had a single 98.52 ms Bell King frame. After reducing work in the hidden HUD and sharing the shard mesh, the next development pass peaked at 13.98 ms in that arena. The Windows build had one 34.44 ms frame near the first volley. The exact cause of these outliers is unresolved. These are short tests on one high-end PC.

## Reproduction

Use Godot 4.5.2 from the project root. Set the console executable path to match the installation. The external upgrade test needs an isolated directory ending in /vault48-fixture, shared between its 46 and 48 invocations.

```powershell
$godot = '.tools/godot45/Godot_v4.5.2-stable_win64_console.exe'
& $godot --headless --path . --script res://tests/vault48_test.gd -- --fort-test
& $godot --headless --fixed-fps 60 --path . --script res://tests/vault48_play.gd -- --fort-test
& tests/run_network.ps1 -Driver vault48_network_driver -Players 8 -Packaged -Executable build/Fort48/Fort.exe
& $godot --path . --windowed --resolution 1280x720 --disable-vsync --script res://tests/vault48_perf.gd -- --fort-test
& $godot --path . --windowed --resolution 1280x720 --disable-vsync --script res://tests/vault48_review.gd -- --fort-test
```
