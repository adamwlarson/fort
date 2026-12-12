# Fort 39 · The Living Roads

[Guide and controls](../../../RELEASE_NOTES_39.md) · [Gameplay checks](Checks.csv) · [Packaged co-op checks](Coop.csv) · [Performance summary](FrameTimes.csv) · [Frame samples](Samples.csv)

![Bramblewick after the festival opens](Mill.jpg)

## Route through the restored valley

Follow the windmill west, open the coffer and meet Mira at the [noticeboard](Board.jpg). Accept a request and pin the objective in the [field journal](Journal.jpg). Later hearth upgrades bring [Coppercross](Clock.jpg) and [Starfall](Stars.jpg) into reach.

All three settlements move through rescue, the fountain, the market and the festival. Later jobs keep raising rank and paying the crew. The six plans are shown together in a [daytime outpost](Town.jpg) and [after dark](Dusk.jpg). The test staged a treasury and village ranks and cleared harvest nodes for the shoot. It found a buildable plot using the host's normal checks, then paid for a nine-piece court and all six structures.

## On the road

[Signal lamps](Lamps.jpg) · [Golden moth](Moth.jpg) · [Broken wagon](Wagon.jpg) · [Musical stones](Chimes.jpg)

A developer camera and selected lighting show the objects from the road. The two night views illustrate the glow. Encounters are playable by day and close at dusk. The two videos use scripted cameras and have no audio.

## What ran

- The [gameplay ledger](Checks.csv) combines the main Godot 4.5.2 headless run with the latest targeted runs. All 64 test scripts passed. The extra outpost test initially hit protected scenery. It now searches for an actual legal plot.
- Scripted input clicked the journal and [character sheet](Runes.jpg), pinned a route, closed the panels and selected Town pieces in the Windows export. Staged XP exercised level 10,078. Simulated task progress exercised village rank 29. These checks cover progression logic. They cannot establish how hundreds of hours of leveling will feel.
- A save was written and read from disk between two world instances. The half-finished job, first lit lamp, festival, earned rune slots and claimed caches survived. The event finished after loading. A checkpoint without the new roads section also loaded.
- Collision checks covered mounted headroom, galloping through doorways in both directions, walking up steps, crossing a storey on horseback, trunk radii and crag clearance. Dwarf capsule sweeps traversed the nine village doorways. The older sapper check now accepts both hitting the blocking wall and getting around it while advancing toward the target. The latter path reproduced on seed 3898847805.
- All [ten co-op scenarios](Coop.csv) used the Windows export on loopback. The new two-player run exercised late joining, guest job completion, duplicate requests, an escort and a rune and cache choice. The eight-player run included a ninth connection and a reconnect. One four-player save run lost a client during setup. It passed in isolation, then again with the temporary save fixture and restored world listening on separate ports. Internet latency and independent PCs were outside these checks.
- The packaged roadside review originally closed before the renderer had drawn its first scene and logged two texture warnings. The test now lets the scene draw before exercising interactions. The journal, character, outpost and roadside reviews finished with clean error logs.

## Frame times

Godot 4.5.2 Compatibility, RTX 5090, 1280 × 720, seed 3434, hearth tier eight. The three festivals measured median frames of 7.83–10.81 ms and 95th-percentile frames of 12.33–15.59 ms. Nine of 2,876 measured frames exceeded 16.67 ms after warm-up. Abrupt travel to the newly rescued village still produced a 79 ms peak and the tier-eight expansion took about 328 ms. These are single-machine development measurements.

Villagers load as their roles open. Active village lights, emitters and residents drop to zero at the distant trail and keep. A subsequent visibility guard fixed a green sky caused by an inactive chimney emitter during rapid teleports. That fix was checked separately with the same camera jumps after the timing run.
