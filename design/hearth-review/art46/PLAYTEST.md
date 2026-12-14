# Fort 46 | The Great Forge

## Play the first loop

Walk to the Hearth workshop. Open **I**, craft an Oak Helm and try a second piece. Drag the preview to inspect the fit. Change a pattern, pin it and close the forge. The guide updates while gathering. A new character can spend the starting stock on equipment, so leave enough for defences before nightfall.

Open **O → Workshops**. Place a Smelter and a Blacksmith. Press **V** for a suggested site. At the Smelter use **E** to refine copper. Improve a station under **Stations** and compare the stock and price before the next upgrade. See [the player guide](../../../RELEASE_NOTES_46.md) for unlocks and recipes.

## What was checked

- The packaged forge test passed 52 checks, including keyboard and mouse input, starting materials, all 54 recipes through rank three, eight station placements, upgrade prices, reorientation, reloading a real disk checkpoint, salvage, missing or invalid state and rejected requests. It also trials a checkpoint without forge data. Later milestones and supplies are seeded to exercise the whole catalogue in one run.
- The movement test passed a sprint into solid geometry, walking and jumping on a seeded lake, removing the ice effect, light activation, Cinderwing lift, wildlife response and recovery. The Windows build also passed the existing weapon and mount tests.
- The packaged host and seven local guest processes passed late join, concurrent crafts, repeated requests, shared stock, independent clothing and unequip. The test uses loopback networking on one machine. Internet latency, disconnections during a transaction and hardware diversity were outside this run.
- Eighteen existing headless suites passed during development, covering saves, builds, crafting, villages, progression, movement, mounts, wildlife, harvesting, character roles and smoke checks. The updated package was retested for crafting, traversal, combat equipment and networking.
- The captures in this folder are real 1280 × 720 Godot frames. The review fixture stages a lineup and sets story milestones to show later equipment. The eight dwarves in the rendering fixture are local rigs.

## Frame timing

Godot 4.5.2, OpenGL Compatibility, RTX 5090, windowed 1280 × 720 with VSync disabled. The camera pans across eight dwarves at eight stations with all gear slots filled. Removing the visible equipment keeps the same environment. Each five-second pass drops 0.8 seconds for settling. Lower frame times are better.

| Pass | Samples | Median | 95th percentile | 99th percentile |
| --- | ---: | ---: | ---: | ---: |
| Equipped | 623 | 6.45 ms | 9.45 ms | 10.78 ms |
| Gear removed | 647 | 6.55 ms | 8.06 ms | 8.38 ms |
| Equipped again | 642 | 6.54 ms | 8.18 ms | 8.86 ms |

These are measured frame intervals, including simulation. The first equipped pass has the heaviest tail. Timing variation between the two equipped passes is larger than the median difference from the baseline. This short stationary-crew test does not establish a minimum GPU, large-raid performance or whole-campaign balance.

## Repeat

From the project root, use the same Godot executable as the other project tests.

```powershell
$godot = '.tools/godot45/Godot_v4.5.2-stable_win64_console.exe'
& $godot --headless --path . --script res://tests/forge46_test.gd -- --fort-test
& $godot --headless --path . --script res://tests/forge46_travel_test.gd -- --fort-test
& tests/run_network.ps1 -Driver forge46_network_driver -Players 8 -Packaged -Executable build/Fort46/Fort.exe
& $godot --path . --windowed --resolution 1280x720 --disable-vsync --script res://tests/forge46_review.gd -- --fort-test --bench
```

The Blender source generator lives in `art_source/kiln/great_forge.py`. It creates 29 GLBs. The equipment uses skeleton attachments and a shared material cache, and the station gems animate in the vertex shader. The dressing-room viewport turns off when closed.