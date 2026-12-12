# Fort 36 art proposal | The Kiln Thieves

**Implemented in Fort 36.** [See the playable result and test record](PLAYTEST.md). The original design brief follows.

[Compare the game and the studies](Study.html) · [Courtyard](Hearthhold-at-Night.png) · [Dwarves](Keepers.png) · [Enemy family](KilnThieves.png)

**Build one playable night at the north gate.** From the regular camera I should know which friend is beside me, which enemy will reach the fire first and when to dodge. The three paintings are concept art. Fort 35 remains the playable reference.

## What I would keep

The heroes already have faces worth saving. Keep the Vanguard’s copper plaits, Warden’s white beard, Engineer’s goggles and Scout’s hood. Keep the blue roofs, twin towers, night sky and the hearth as the center of the composition. These are the parts of Fort that look like home.

The [fronts](CurrentFaces.png) are full of character. The [backs](CurrentKeepers.png) share much of the same stance. In the [opening wave](CurrentGate.png) the first enemies disappear against foliage. [Later in the same raid](CurrentSwarm.png), the counter says 68 and overlapping bodies obscure the front rank. The painted gate has wider spacing and no HUD. It makes a useful color and shape target, but the real fight is the test.

## Give both sides one story

The dwarves set cut turquoise into brass. The failed firings thrown out of their kilns have learned to walk. Each wants a coal from the last warm hearth. The same diamond that holds a dwarf’s cloak together is a hole burned through a thief’s ceramic face. At dawn, a cracked mask on the paving goes cold. No dialogue required.

| Role | Shape that reads at a distance | Motion that gives it away |
| --- | --- | --- |
| Raider | Tilted ivory plate, charcoal knuckles, plum cowl | Hops forward unevenly, squares the mask toward its target, then commits |
| EmberRunner | Low four-legged kiln hound, swept ceramic brow, thin flame tail | Spine compresses, feet bunch and tail snaps straight before a bound |
| Brute | Walking kiln with a broad pale arch and twin chimneys | Weight rolls from fist to fist. Both chimneys cough just before contact |
| Sapper | Round lidded vessel on tiny legs, a single bright crack across its belly | Wobbles when moving, plants both feet and opens the seam when arming |

Give normal raiders quiet matte masks. Save the strongest glow for the nearest committed attacker. Use a few different mask breaks, head tilts and walk phases so repeated enemies still form legible ranks. Limit distant smoke and sparks. A crowd of glowing eyes can become just as unreadable as a crowd of goblins.

| Keeper | What I see from behind | What moves after a stop |
| --- | --- | --- |
| Vanguard | One oversized shoulder, split red cloak, turquoise fastening | The cloak halves separate and settle over planted boots |
| Warden | Bell arch and long flared cobalt coat | The suspended bell swings once on a cast |
| Engineer | Square saffron apron and offset copper boiler | The gauge flicks as the pack settles |
| Scout | Swept feather, diagonal green cloak, low forward stance | The feather and short cloak follow a turn |

Keep each role’s outline across both character variants. Preserve their individual faces. Check the Warden’s arch under lintels, the boiler against mounts and the cloak through turns, building, carrying and reviving.

## Build in this order

1. **Put the common Raider and Vanguard together in Godot.** Block them in Blender. Review them untextured in silhouette at the gate and against the fire. Keep the current camera, collisions, paths, combat timing and HUD. Start the Vanguard with the shoulder, clasp and cloak on the current skeleton. Redraw the Raider’s proportions from scratch. A large hand, a ceramic face and the bend of the spine earn more screen space than small trim.
2. **Make the hound move.** Give the runner a four-legged rig and an in-place gallop matched to its actual speed. Keep the flame tail visual only. Test head height against existing hit feedback, target markers, stairs and contact range. Author the Raider and hound windups so their strongest pose lands before the existing 0.35-second impact, then test with a remote player. Keep the old gameplay IDs.
3. **Relight the same approach.** Replace hard bright floor stripes with thin, aged brass set into worn slate. Give the brazier a dark outer rim, soft local spill, overlapping flame shapes and a few rising sparks. Keep the raid direction cue visible. Use one consistent bevel scale on the workstation, stockpile and tower corners. Darken distant trees and separate the mountain layers with blue haze. Reserve the brightest whites for masks and the core of the fire. Check daylight as well.
4. **Rehearse the crush.** Repeat the [seed 8402 two-tower defense](../BUILD35.md). Check the gate and both sides of the fire. If masks merge, vary head heights and poses first. If the view is blocked, test fading foreground clutter and framing. Treat anything that changes spacing or pathfinding as a separate balance change.
5. **Expand after the fight works.** Build the Brute and Sapper next, then the other three classes and their alternate characters. Carry fired clay, warm copper, slate and turquoise through player-built pieces, ruins, the class portraits and victory screen. Keep simple HUD symbols at small sizes.

## What counts as ready

- Capture a short approach, clash, recovery and dawn at 1280 × 720. Use the real camera. The existing Vanguard stands about 125 pixels tall. Avoid close-up renders when evaluating gameplay.
- Show the moving fight to someone unfamiliar with the new art. With labels hidden, have them point out the runner and the enemy about to connect. Repeat with the HUD on and in grayscale. Ask them to identify the four classes from behind.
- Compare frame times at one enemy, a dozen, the recorded peak of 72 and a separate 500-actor stress scene. Use the same device, camera, seed and renderer. Record 95th-percentile frame time, draw calls and visible actors against Fort 35. Check the look on lower-end hardware before increasing the budget.
- Start within the current source mesh budgets. The common Raider has 9,784 triangles, one material and 18 joints. The base Vanguard has 19,026 triangles, one material and 19 joints. Use broad painted color changes, controlled roughness and baked edge highlights. Share surfaces across raiders and avoid a light per enemy.
- Keep the [existing animation names](../../../scripts/fort_art.gd), including the moving clip called `Walk` for a galloping hound. Preserve [distance-based animation updates](../../../scripts/world.gd) and [server impact timing](../../../scripts/fort_horde.gd). Confirm the replacement assets work in the Windows export as well as in the editor.

The first review should be ten seconds of ordinary gameplay with a crowded fire, a runner crossing the screen and the dwarf turning to meet it.
