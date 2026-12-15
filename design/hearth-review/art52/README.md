# Fort 52 co-op checks

![Fort loading screen](loading.jpg)

![Guest viewport with the FPS and ping counter](guest.jpg)

## Three rendered Windows instances

The host and two guests ran on one computer at 1280 × 720. The lobby start triggered terrain preparation on all three. The guests took 1.96 and 1.97 seconds from loading screen creation to installation of the synchronized scene. These timings exclude starting the executable, preparing the lobby and the final fade. They describe one local run.

One guest moved at four world units per second. Over the middle 2.35 seconds, the host saw the guest advance on 164 of 164 sampled frames and the other guest saw movement on 165 of 165 frames. The largest single frame step was 0.073 units. The driver's own dwarf bypassed the playback buffer. The test also forced a teleport, submitted a stale move and simulated a position mismatch after a long stall. Both observers saw the correction and subsequent valid movement.

## Network checks

- The local Buildcade relay used two packaged players. They exchanged a room code, synchronized the expedition, measured a 33 ms round trip, rescued Mira and claimed Briarwatch. The host resumed with the reward, and the separate launcher service test restored a shared save. Internet latency and production capacity were outside this test.
- The local eight-player session checked class slots, shared inventory, construction and raid scaling. No oversized unreliable packet warnings appeared in the final run.
- The deterministic movement test injects one-way delays of 12, 55 and 105 ms, up to 32 ms of jitter, dropped updates and reordered arrivals. It samples at 30, 60 and 144 frames per second. The test also checks the short turn across ±π, bounded prediction during a stall, duplicate fragments and incomplete snapshots.

## Repeat locally

Use the imported Godot project and a Windows export. The network test starts three separate headless processes. To repeat the rendered measurement, start the same network driver in three windowed instances using the role arguments from the runner. The entry test exercises cancel, re-entry, F3, solo mode and HUD visibility.

```powershell
$godot = '.tools/godot45/Godot_v4.5.2-stable_win64_console.exe'
& $godot --headless --path . --script tests/motion52_test.gd -- --fort-test
& $godot --resolution 1280x720 --path . --script tests/entry52_test.gd -- --fort-test
& tests/run_network.ps1 -Driver motion52_network_driver -Players 3 -Packaged -Executable build/Fort52/Fort.exe
& tests/run_network.ps1 -Driver crew_network_driver -Players 8 -Packaged -Executable build/Fort52/Fort.exe
```
