# Fort art sources

The game loads the GLB files under `assets/models/fort`. Blender is an authoring dependency only.

## Fort 26 character pipeline (`rig26/`)

All eight dwarves and all eighteen enemies come from this pipeline. Run each script with Blender in background mode, e.g. `blender -b -P art_source/rig26/build_dwarves.py -- dwarf_vanguard`.

- `gen26/*_raw.glb`: textured source meshes converted from the reference images in `concepts/fort26/`. `gen26/jobs.txt` records which generation produced each one.
- `rig26/rigkit.py`: import and normalise (face -Y, feet on z=0, scale to height, 1024px texture), build an armature, capsule-distance skinning with seam-aware smoothing and rigid prop regions, a world-axis `Animator`, GLB export and preview renders.
- `rig26/biped.py`: the dwarf skeleton (same bone names as the original rig; `hand.R` is the weapon hand) and the 17-clip hero set.
- `rig26/creatures.py`: enemy clip sets (swing, slam, shoot, cast, lob, claw), winged-imp, quadruped and dragon skeletons.
- `rig26/build_dwarves.py`, `build_enemies.py`, `build_axe.py`: per-character joint measurements and the build entry points. `--preview <dir>` renders pose sheets.
- `rig26/sculpt.py`, `build_pets.py`: fully local creatures (three pets and the pony). Rounded parts are fused by a voxel remesh, vertex-painted, then given crisp eyes, claws and tack. No source mesh is needed; edit the part lists and rebuild. The game converts their vertex colours to sRGB for the Compatibility renderer (`FortArt.asset`).
- `rig26/build_wildlife.py`: the twelve Fort 33 animals, made exactly like the pets (soft parts fused and vertex-painted, then the quadruped skeleton and clips). Variants such as the frost hare, amber stag and sunhorn are the same builder with another palette and scale. Run `blender -b -P art_source/rig26/build_wildlife.py -- [key ...] [--preview dir]` from the project root; the game needs each key listed in `FortWildlife.SPECIES` (kind name in lower case).
- `rig26/build_pieces.py`: the 35 Fort 29 building pieces (`assets/models/fort/piece_*.glb`), made with the same `Kit`. Edge pieces run along X with the outer face on -Y, decks have their top at z = 0, stairs climb and slopes rise toward +Y, and a door leaf hangs on a `Door` pivot. Sizes must match the colliders in `scripts/fort_pieces.gd`. No `.blend` files are saved for these; the script is the source.
- `rig26/props.py`, `build_defenses.py`: castle walls, window, gate, sentry cannon and the ten towers (`assets/models/fort/def_*.glb`). A `Kit` collects chamfered, vertex-painted primitives into named groups. Groups hung on a `Turret` pivot aim along +Y; `DoorL` / `DoorR` are hinged gate leaves; groups named `Up2*` / `Up3*` are the upgrade stages the game shows from level 3 and level 6 (`FortArt.set_stage`).
- `rig26/render_strip.py`, `inspect_glb.py`: render evenly spaced frames of one clip from a saved rig scene; print the contents of a GLB.
- `rig26/preview_raw.py`, `preview_many.py`: level orthographic renders of a raw mesh for measuring joints.

Joint positions were read off gridded front or side renders. To re-measure after replacing a raw mesh, render it with `preview_many.py`, update the numbers in the build script and rebuild. Game contract: dwarves need `Idle`, `Walk`, `Run`, `Axe_Swing`, `Heavy_Swing`, `Gather`, `Build`, `Cast`, `Aim`, `March`, `Shoot`, `Thrust`, `Air`, `Ride`, `Hit`, `Fall`, `Downed`; enemies need `Idle`, `Walk`, `Attack`, `Hit`, `Death`.

## Direct Blender art pass

- `model_foliage12.py`: animated elder oak, amberwood and giant mushrooms, plus woodland brush, bluebells, forest-floor litter, dry sedge and frost shrubs. Exposes `build()` for Blender MCP and preserves the open scene.
- `model_dragons12.py`: concept-guided Emberdrake/Frostwyrm rebuild with continuous lofted anatomy, articulated wing fingers/membranes and retained animation pivots. The generated reference and exact prompt are recorded in `concepts/README.md`.

- `model_raiders.py`: raider, brute, sapper. Models faces, outfits, weapons and equipment directly with Blender geometry and named animation pivots.
- `model_camp.py`: workshop, stockpile, barrel and supply crate. Shares the character pass's restrained palette and geometry helpers.
- `model_world.py`: animated pine/birch trees, fern, flowers, moss rock, ruin arch, waystone, quarry cart, canvas tent and cliff ridge. Tree clips retain the `Idle`, `Hit`, `Destruction` contract.
- `build_assets.py`: shared edge finishing, animation authoring, GLB export and source-library saving. Also supports the earlier Godot blockouts from `export_prototypes.gd`.

Run the Python files in Blender via MCP or its Python CLI. `model_raiders.py` and `model_camp.py` resolve the project from their file location; the base exporter still has a ROOT constant to change if moving the repository. Rebuilding overwrites that generator's GLB and corresponding source files. Preserve manual edits elsewhere before rebuilding.

## Editable files

`blender/*_sculpt.blend` keeps individually selectable features and the animation tracks before static mesh batching. The matching `blender/*.blend` is the optimized, animated runtime source. Both are Blender library files containing a dedicated asset scene. Select that scene after opening if necessary.

The generator creates new scenes, never deletes existing user objects, and restores the original active scene. The dwarf and tree originals were copied into this folder during the first pass.

## Coordinate and animation contract

Blender: Z up, -Y forward, meters. Godot imports as Y up, +Z forward. Keep `ArmL`, `ArmR`, `LegL`, `LegR` as named enemy pivots, and the clips `Idle`, `Walk`, `Attack`, `Hit`, `Death`. Weapon grips, shoulder armor and boots must stay parented to their moving limbs. Runtime aiming depends on the `Turret` pivot in tower/ballista exports.

Workshop and stockpile exports have origins at ground level; gameplay positions and collision footprints remain owned by Godot. Their detailed render meshes replace the older submodels in the fort without changing interaction positions or physics.

Static mesh batching only combines unanimated leaf meshes with the same parent and materials. It does not merge moving pivots. This reduced the new enemies from 75–86 scene objects to 35–36, and the workshop from 104 to 9, with the original geometry retained in the sculpt sources.

## Inspect

Fort 7 adds `model_frontier7.py`: ten new scenes for the stair-free watchtower, iron/aether upgrade fittings, Pike and Repeater, Sapper charge, Cinderlobber, animated Bombwing, enterable village house and well. The Bombwing appends an independent copy of the authored Ashwing sculpt and retains its wing animation tracks. The generator restores the original Blender scene after exporting. `tests/fort7_test.gd` renders tower tiers, healing coverage, the expanded forge, a village, siege enemies and both equipped weapons. Godot's fixed-defense aim convention is -Z; `FortArt.make_defense` rotates the watchtower's hand-weapon art under the turret to match it.

`tests/art_gallery.gd` renders enemy idle, attack, face detail and camp galleries in Godot. `tests/visual_review.gd` renders actual day/night gameplay, gathering focus and traversal. `tests/asset_test.gd` checks imported geometry and that every expected animation contains changing track values.

The world review also captures Pinewatch Grove, Old Quarry, Moonwell Ruins and an overview. `tests/world_test.gd` walks the actual trails with player input and verifies resource clearance, tree collision lifecycle and raider obstacle avoidance. Vegetation uses shared MultiMesh batches; windblown grass and biome/trail ground shading are Godot shaders, not bitmap textures.

## Fired clay (Fort 54)

Run these with Blender 5.2, for example `blender -b --factory-startup -P art_source/kiln/raidband.py -- hexer prowler`. Each writes the `.blend` here and the `.glb` in `assets/models/fort`. Reimport in Godot afterwards.

- `kiln/raidband.py`: Prowler, Shieldguard, Hexer, Cinderlobber, Fire Archer, Ashwing and Bombwing.
- `kiln/build.py`: the raider, brute, sapper and ember runner. `thieves.py` holds their animation and `falls()`, the face-down, backward and spinning deaths every raider shares.
- `kiln/kilnmaw.py`: Kilnmaw, the night three boss, and its clips. `Slam` lands on frame 32, `Lob` lets go on 22 and `Death` bursts on 30; `scripts/fort_kilnmaw.gd` uses those times.
- `kiln/blackthorn.py`: names after `--` rebuild only those raiders and leave the buildings alone.
- `kiln/arms.py` and `kiln/swings.py`: the dwarves' swings, finishers, roll and backstep, written into the eight `kiln_dwarf_*` models. `grips.json` holds the weapon grips it aims with.

After changing a raider's body, walk or idle, run `tests/bake_crowd41.gd` so distant crowds match. After changing a mineral, run `tests/bake_props54.gd`. A melee clip's blow has to land on frame 8, when the game resolves the hit.

## Audio (Fort 30)

`audio/raw/` holds the generated files as downloaded; `audio/process.py` turns them into the `.ogg` files the game loads from `assets/audio/` (run `python art_source/audio/process.py`, needs ffmpeg).

- `raw/music/`: `title`, `day`, `night`. ElevenLabs Music v2.5 through Higgsfield, instrumental, 90 to 150 seconds. Loudness-normalised to -16 LUFS; the game cross-fades and loops them.
- `raw/sfx/`: one file per sound, `_1`/`_2` for variants. Mirelo text-to-audio through Higgsfield. One-shots are trimmed of silence, faded, mixed to mono and peak-normalised to -2 dB. The five loops (`amb_day`, `amb_night`, `amb_water`, `fire_loop`, `jetpack_loop`) are cross-faded end-into-start in plain PCM so they repeat without a click. `crystal_1.wav` is synthesized with ffmpeg because the generated one came back silent.
- `raw/voice/`: `<role>_<line>.wav`, roles 0 Vanguard, 1 Warden, 2 Engineer, 3 Scout, twelve lines each. Seed Audio through Higgsfield with preset voices Grady, Arthur, Fraser and Archie, pitched down 0 to 3 steps.

To add or replace a sound, drop the raw file in with the same name, run the script, reimport, and (for a new name) add it to `FILES` in `scripts/fort_sound.gd`. Check each new file's peak level: a few generations came back nearly silent and had to be redone.
