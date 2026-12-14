# Fort 49 · The Underkingdom playtest

All frames here come from the Windows build. The review script uses the game camera and live renderer. It stages specific rooms and advances the host clock for combat poses. The timers in those pictures do not measure a full playthrough.

## Playing through

The solo driver starts a new expedition, skips the walk to the lift and plays with the starter axe. It routes over the generated bridges, interacts with the seals, visits the first hidden island, takes the first option at each fork and finishes both raids. The simulation runs at a fixed 60 Hz. The driver reads the encounter state to aim, solve puzzles and dodge precisely. Treat its 20 minutes 21 seconds as a repeatable pacing check. A group of human players will have different gear, routes and reaction times.

An early attempt died to unavoidable-looking contact damage from the hidden Warden. The Warden now telegraphs a claw sweep and a ring with a safe interior. The smaller flying brood still bite on contact.

## Windows checks

- The new 45 checks include connectivity across 512 layouts, guide controls, secret island access, clipped movement, timed gold, equipment, ward harmony, extraction, defeat, disconnects, depth progression and save integrity.
- The packaged Three Oaths, Forge, mount and smoke suites contributed 102, 52, 29 and 34 more passing assertions.
- Local ENet sessions used two and eight copies of the exported game. In the eight-player run, one guest stayed above. The driver stages encounters and skips parts of combat. It checks party invitations, route votes, actual guest attacks, replicated floor damage, the collective refuge, banked rewards and the trip home.
- The standalone Fort 48 Windows build wrote a new isolated fixture. Fort 49 restored seed 733032307, the tier-three Hearth, wood, the crafted helm, three prior gate locations and a relic. A second slot saved from the moving train recorded the surface return point.

## Rendering

The packaged benchmark used the Godot Compatibility renderer at 1920 × 1080 on an RTX 5090, with VSync off. Eight simulated dwarves share one local game process. The separate ENet checks ran headless. These results cannot predict frame rates on laptops or latency over the internet.

See [the measurements](measurements.txt) for frame counts, percentiles and slow frames. Each BUILD sample runs from entering a region’s first chamber until the first frame finishes drawing. The short active samples exclude initial setup. The first Lanternwood transition took 124 ms and a single active frame there took 31 ms. Subsequent region transitions took 23, 8 and 7 ms. A second run measured 26, 9, 7 and 9 ms in region order. Its slowest active underground frame was 22 ms during the Ivara fight. The rail ride starts loading upcoming models ahead of time. Distant structures and track pieces share batches, and the view distance on the surface is unchanged.

## Reproduction

Use Godot 4.5.2 and pass `-- --fort-test` to scripts in the tests folder. Use `--headless` for deep49_test and add `--fixed-fps 60` for deep49_play. Run deep49_review and deep49_perf with the renderer enabled, VSync off and a writable `--out=` argument after the separator. Use deep49_upgrade on both executables in sequence with the same isolated output directory ending in `/deep49-fixture`. Run the deep49_network_driver through run_network.ps1 with two or eight players.

The Blender source is under art_source/kiln. The sound generator under art_source/audio needs NumPy and FFmpeg. The test builds and fixtures stay under the ignored build directory.
