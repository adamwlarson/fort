# Fort 36 · The Kiln Thieves

11 December 2026 · Windows · Godot 4.5.2 · [Player guide](../../../RELEASE_NOTES_36.md) · [Original brief](ART_DIRECTION.md)

## One night at Hearthhold

![Windows gameplay with 68 enemies active](Raiding.png)

[Approach](Watchtowers.png) · [Contact](Raiding.png) · [Dawn](Dawn.png) · [24 seconds from the raid](../../../build/Fort36-First-Night.mp4)

The [scripted solo run](../../../tests/kiln36_play.gd) launched the packaged executable with isolated user data, a fixed 60 Hz simulation and dummy audio. It entered the normal solo flow, configured expedition 8402 and confirmed that the starter keep had twelve pieces. The Vanguard walked to both suggested sites, placed and finished two towers, voted for dusk, attacked, used Ground Slam on groups and repaired the hearth. The script uses both input actions and game methods. It does not change health, supplies, attack strength or the number of enemies.

The first night ran 85 seconds. Of 141 arrivals, 71 were active at the peak. The defense defeated 121, spent 12 wood on repairs and reached day two with 33.5 of 1,000 hearth health after one knockdown. An earlier run reached dawn with 31. These are individual outcomes. The automated player stays near the fire and can get surrounded. At that point the overlapping masks can still obscure the front rank. The silent 720p recording joins three stretches of the final run at normal speed.

## From the brief into the game

[Interactive title screen](Terrace.png) · [Four main roles](KeepersFront.png) · [Gear from behind](KeepersRear.png) · [Enemy lineup](Thieves.png) · [Staged gate encounter](Gate.png)

The lineups use the actual character meshes under studio lighting in Godot. The gate image intentionally spaces the enemies and hides the interface. The raid images above show the live game camera with the interface enabled.

- All eight dwarves keep their faces, grip points and existing action clips. New rigged equipment gives the four roles different outlines from behind. The title lets players turn the selected dwarf and the lower HUD displays the portrait, cooldown, equipped item and unspent points.
- The Raider, EmberRunner, Brute and Sapper have new meshes and motion. Their shared clay material heats up during an attack or fuse. Close Brutes emit smoke from their chimneys. Mask fragments and contact shadows are bounded local effects. Other enemy types keep their existing models. The combat rules, network identities and impact timing are preserved.
- The 25 Blender assets include the cast, courtyard, building pieces and three tree species. The Raider has 4,262 triangles and 15 joints. The Vanguard with gear has 21,858 triangles and 20 joints, above the initial 19,026-triangle reference. The [terrace painting](TITLE.md) uses built-in ImageGen. The live characters and scenery are 3D models.

## Verification

[48 game checks](Checks.csv) · [Frame samples](FrameTimes.csv) · [New asset checks](../../../tests/kiln36_test.gd)

All 48 source checks have passing results across the run and focused repeats. Initial failures found a 3 cm gap below the brazier and the wrong restored moonlight intensity. Both were fixed and retested. Nine checks ran again after the tree optimization. A separate rendered pass exercised attack materials, smoke, fragment cleanup, selection, gear motion, tree fall and ability timing.

The final Windows executable passed three loopback sessions. Four peers tested siege events and tactical markers. Four tested depletion, collision and regrowth. Eight tested crew state, reconnects and inventory, with a ninth connection refused. Every file in the archive matched its source by SHA-256. The executable hash is `149120847f2101e8011899aded2f13acf972e86659faae0fea62aa3732bacf23`.

The [performance probe](../../../tests/kiln36_perf.gd) uses a high fixed camera, four characters, 40 wall sections, eight towers and a seeded mix of durable enemies. Each sample covers three seconds after warmup at 1280 × 720 on an RTX 5090 using OpenGL Compatibility with VSync off. Object counts include scenery. They are renderer counters from the last frame. A tree in the first revision used a skinned crown. Switching to a rigid animation preserved its sway, hit and fall and reduced the 72-enemy 95th percentile from 31.0 to 21.4 ms in these samples. The 500-enemy scene remains demanding at 51.2 ms. Short samples vary with background load.

These tests did not cover separate PCs, WAN connections, listening to audio, lower-end GPUs or a blind player recognition study. The OpenGL renderer reports two 349,524-byte textures at process shutdown in both Fort 35 and Fort 36. The staged gallery can also report resources still in use when it closes immediately after the defeat scene. Neither interrupted the packaged raid.

## Reproduce

The local Blender installation ran the [asset builder](../../../art_source/kiln/build.py) in background mode. From the project root with Blender 5.2.1 and Godot 4.5.2 on the path, use the following commands. The first command regenerates the Blender sources and game meshes.

```powershell
blender -b --factory-startup --python-exit-code 1 -P art_source/kiln/build.py
godot --headless --path . --import
godot --path . --fixed-fps 60 --script res://tests/kiln36_test.gd -- --fort-test
godot --path . --fixed-fps 60 --script res://tests/kiln36_review.gd -- --fort-test --all-roles
godot --path . --disable-vsync --audio-driver Dummy --script res://tests/kiln36_perf.gd -- --fort-test --count=72 --seconds=3
```

For the packaged run use an isolated Windows profile or test data directory. Pass the absolute path to `tests/kiln36_play.gd` to the executable with `--script`, and supply `--fixed-fps 60 --disable-vsync --audio-driver Dummy` before the separator. Follow the separator with `--output=<absolute capture directory>`. Keep the test flag off for this run so the starter shell is included.
