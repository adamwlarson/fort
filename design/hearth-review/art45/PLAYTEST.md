# Fort 45 | Skybound

[Player guide](../../../RELEASE_NOTES_45.md) · [Measurements](measurements.txt) · [Blender source](../../../art_source/kiln/skybound.py)

## From a new game

Open the Mounts screen with P. Follow **Find Sky Tale** to The Gilded Gull on the north road. Finish that tale for Moonhart. At Hearth 2, completing the west and east tales brings the total to three for Cinderwing. Ride north at Hearth 3 and finish The Cloud Skater for Tidefin. Each dwarf can choose a different ride.

![The live browser in the Windows game](menu4.jpg)
![Moonhart in the Marchlands](ground3.jpg)
![Cinderwing above the keep](soar4.jpg)
![Tidefin in motion](soar5.jpg)

## Verification

- All 29 checks in the packaged movement suite passed. They cover keyboard and pointer input, the journal route, unlocks, clearance under a ceiling, midair steering, flight, lift recovery, skimming, exiting a real lake, restoring the active ride and the original T cycle.
- The two-process network suite passed in source and in the packaged Windows game. A guest joined an active world, requested a locked companion, claimed a permitted one, received the new crew unlocks and took flight while the host rode Tidefin. Each peer observed the correct dismount.
- Ten source regression suites passed during development. They covered stride, contacts, recovery, Sky Tales, two save suites, homesteading, home construction, roads and Hearth expansion.
- Godot 4.5.2, Compatibility renderer, GeForce RTX 5090, 1920 × 1080, V-sync off, seed 3434, Hearth 3. The 4.25-second player flight used movement and jump input with the ordinary HUD and camera. It covered 58.2 metres horizontally. The slower run measured 9.15 ms at the 95th percentile. The still-camera samples use posed riders.
- The formation test drove eight animated riders through one rendered scene, with the HUD on and a moving camera. After one second to settle, 411 frames measured a median of 9.90 ms and 12.85 ms at the 95th percentile. The screenshot hides the HUD. This short test excludes remote network latency, sieges, initial asset loading and slower hardware.

![Normal player camera](flight.jpg)
![Approaching a gold spiral](current.jpg)
![Eight riders in a staged rendering check](crew.jpg)

## Repeat the packaged checks from the project root

```powershell
& build/Fort45/Fort.exe --headless --fixed-fps 60 --script "$PWD/tests/mounts45_test.gd" -- --fort-test
& tests/run_network.ps1 -Packaged -Executable build/Fort45/Fort.exe -Driver mounts45_network_driver -Players 2
& build/Fort45/Fort.exe --windowed --borderless --resolution 1920x1080 --disable-vsync --script "$PWD/tests/mounts45_review.gd" -- --fort-test --bench "--out=$PWD/build/perf45/recheck"
```
