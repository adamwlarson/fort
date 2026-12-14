# Fort 50 · The Living Kingdom playtest

## What the captures show

The JPEGs come from the exported Windows game. The review driver uses a seeded expedition, staged supplies, instant construction work, simulated boss records and a free camera to frame the buildings. The mine and ride views use the player camera. The gallery shows the five mounted trophies. These pictures illustrate a possible layout. A fresh save starts with the keep.

## Playing and saving

The fixed 60 Hz play driver supplies materials, raises the Hearth to tier 2 and positions the player in front of a chosen project. It opens the charter with Y, clicks the UI, holds E to build, hires Nella, walks into and out of the hall with player physics, then constructs the railway, rides it and returns with Esc. The hall took 8.6 seconds of work and the station took 27.1 with Bryn helping. This excludes gathering and travel.

The kingdom suite checks the host ledger, including partial payments, relocation, capacity, wages, access checks, depleted seams, travel, saving and full restart. It accelerates later projects. The play driver covers the regular interaction path. The existing smoke, mount, Forge, Oaths and Underkingdom suites run separately. Those checks use isolated game worlds.

Two and eight exported processes played together over loopback ENet. Each guest confirmed the partly built hall before work continued. A guest completed a trip and mined ore while others stayed home. The test also dropped that guest on a second trip and checked that the host recorded the station as the rejoin point. No live relay, WAN or launcher test was performed for this build.

Original Fort 48 and 49 Windows executables wrote isolated expeditions. Build 50 restored the seed, tier-three Hearth, shared wood, crafted helmet, gate locations and relic. It retained the Fort 49 bank and lift location. Each upgraded world reserved a Great Hall and saved to a second slot during an Underkingdom run. The test verified the surface return point and partial charter.

## Rendering

The exported game ran windowed at 1920 × 1080 with VSync disabled on an RTX 5090. Each sample spans three seconds after warmup. Eight dwarves ran in a single host simulation. The populated scene included 15 charters, 14 hired residents and a caravan. The keep and populated kingdom use the same camera position. The other scenes use different viewpoints.

| Scene | Frames | Mean FPS | Median ms | 95th percentile ms | Slowest ms | Peak draw calls |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Keep | 403 | 134.2 | 7.25 | 10.06 | 12.70 | 3204 |
| Kingdom | 392 | 130.5 | 7.17 | 10.55 | 12.16 | 3456 |
| Market | 377 | 125.5 | 7.49 | 10.94 | 14.99 | 3508 |
| Charter | 355 | 118.2 | 8.01 | 11.47 | 15.13 | 3732 |
| Railway | 875 | 291.5 | 3.19 | 4.71 | 6.69 | 1058 |
| Auralis | 1261 | 420.2 | 2.27 | 3.19 | 4.05 | 432 |

The charter was the most demanding sampled view. It renders a second 3D scene for the preview. The preview stops rendering when closed or when the plot map is open. View distance and shadow distance are unchanged. The sample excludes startup and the first construction of the chamber. It does not establish performance on lower-end cards or during long sessions.

## Reproduction

Use the external scripts in tests with a Godot 4.5.2 executable or the Windows export. Supply --fort-test after the argument separator. Use --headless for kingdom50_test, and add --fixed-fps 60 for kingdom50_play. The review and performance drivers need a display and accept an isolated --out directory. The upgrade driver requires a temporary directory ending in /kingdom50-fixture. Run it in one older executable first, then in build 50 using the same directory. The network runner accepts kingdom50_network_driver and a player count of 2 or 8.

The Blender source is art_source/kiln/kingdom.py. The sound cues come from art_source/audio/kingdom50.py with NumPy and FFmpeg.
