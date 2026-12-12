# Fort | Make the first night worth retelling

**Art and gameplay review · 11 December 2026 · Godot 4.5.2 · working tree based on 511446c**

[Open the illustrated fieldbook](Fieldbook.html) · [Inspect the 66 raid trials](RaidTrials.csv) · [Blender study](HearthCompass.blend) · [glTF export](HearthCompass.glb)

## The decision

Spend the next milestone on **one stretch of ground between the hearth and the first gate**. The player should be able to tell a friend “We knew they would come through the east pass. I left a gap, you built a tower behind it, and we held with one repair left.” Every part of that story should be visible in the game.

Fort has enough raw material for this. The dwarves have personality, the sky changes beautifully, timber falls when the last wood comes out, and the crew can build real rooms, doors and elevated positions. Even the pathfinding distinguishes a gap from a sealed wall. The problem is that the first raid gives misleading information, then crowds out the decisions those systems are good at. The first image of home also looks far less crafted than the dwarf who lives there.

My recommendation is a **dwarven beacon fortress**. Use the hearth as the visual signature, the shared objective and the raid compass. Keep the massed attacks, free building, expeditions, up to eight players and endless play. Make the first victory teach a repeatable skill before adding more content.

| Decision | First change | How to tell it worked |
|---|---|---|
| **Do first** | Bind spawns to the warning, then test the starting axe threshold on a single approach. | A player who builds where directed sees a better result. |
| **Make it visible** | Finish the hearth, one gate, the worker poses and the first enemy pair. | A player can read the danger and their own character through the crowd. |
| **Give it a future** | Show the damage at dawn and send the crew on one consequential salvage trip. | Players choose a destination because they remember the last night. |

## Evidence from play

I ran the current project from source. The title reports 33. Local changes include the new horde, navigation field and dwarf rigs. This review describes that combination. The packaged release may behave differently.

- **Vanguard, rendered game.** I used a temporary Godot input driver to walk through the starter keep, inspect the planner, fell an Elder Oak, bank 12 wood, try an invalid location, build two towers, inspect the upgrade and character screens and start the night early. The towers cost 36 wood and 16 stone together, leaving 24 wood and 12 stone. Both covered the fire. I used the axe, Ground Slam and repairs from beside the hearth. This deliberately tests a static defense. I left roughly 135 seconds of optional preparation unused.
- **Scout, rendered game.** I walked north and claimed the unguarded Moon Lost Caravan at about 13 simulated seconds on a known route. It put 15 wood, 15 stone and 4 crystal directly into shared stock. I verified the result on a fresh world. In a separate inspection I repositioned the player at the beast den, fought its occupants, opened the workshop, advanced to tier four and inspected a dragon roost and the opening of night ten.
- **Limits.** These were scripted actions in the game, with pauses between commands, fixed-step capture and a separate headless balance harness. Late-game scenes were staged. I did not play ten consecutive nights or run a human party. Audio output was disabled for capture. The sound recommendations come from the implementation and need a listening session. Router mapping and autosaves were off. No existing save was loaded.

### What happened during the first raid

| Night clock | What I saw | Why it matters |
|---|---|---|
| 0–10 s | The director announced SOUTH. Of the first 68 raiders, 16 spawned south. | A player who trusts the warning can place defenses on the wrong side. |
| 15 s | The game called a breather with 107 active raiders and two killed. | The end of spawning coincides with the start of close combat. |
| 25 s | 110 active, 18 killed, 940 hearth HP. | The screen still looks recoverable. The second assault is already under way. |
| 30 s | The dwarf was down. The hearth had 208.5 HP left. | The rescue timer was still counting down. |
| 30.63 s | The hearth fell with 54 seconds left. 142 spawned, 32 killed, 13 wood spent repairing, both towers at 240/240. | The fort absorbed 1,264 total damage. No building damage registered. The defeat screen recommended overlapping defenses and repairs, both already in use. |

Spawn sectors were north 38, east 29, south 35 and west 40. The cause is explicit in [the director](../../scripts/fort_raid_director.gd). It chooses a heading, then rolls a full-circle angle whenever there are fewer than four lanes. The first night is already at the base pressure multiplier of 1.0. The fort-strength surcharge did not cause this defeat.

The assault counter uses the size of the entire enemy dictionary, including wildlife and site actors. The siege strip filters those out and refreshes every 0.2 seconds. I captured 70 at the top versus 52 across the four sectors. Align the population definition and update time before using either number for tuning.

### What the controlled runs changed

Each row below has three raid seeds. These **diagnostic trials** measure a scripted strategy. Human win rates remain unknown. Budget means a fraction of today's 3,500 solo threat points. It is not a direct count of bodies. A sector confines spawns to the announced 90° arc.

| Vanguard setup | Dawn reached | Median hold | Median peak raiders within 6 m of center |
|---|---:|---:|---:|
| Current, two towers | 0/3 | 32.2 s | 62 |
| Current, four towers | 0/3 | 35.3 s | 47 |
| Full budget, one sector, two towers | 0/3 | 35.0 s | 62 |
| Half budget, all angles, two towers | 1/3 | 67.9 s | 29 |
| Half budget, one sector, no towers | 0/3 | 52.2 s | 35 |
| Half budget, one sector, two towers | 3/3 | 85 s | 10 |

**The useful target is a meaningful difference between a prepared and an exposed approach.** Direction alone did little at full pressure. At half pressure, a prepared Vanguard could kill 161–164 raiders and survive, more total kills than the number that spawned before the original loss. The horde can still look enormous. Change how many can make contact at once.

| Role with two towers and a single announced sector | 35% budget | 42% budget | 50% budget |
|---|---:|---:|---:|
| Vanguard | 3/3 | 3/3 | 3/3 |
| Warden | 3/3 | 0/3 | 0/3 |
| Engineer | 3/3 | 2/3 | 0/3 |
| Scout | 0/3 | 0/3 | 0/3 |

The most actionable difference is the **second swing**. At tier one a normal night-one raider has (55 + 6) × 0.6 = 36.6 HP. The starting axe deals 32, or 45 for Vanguard. A basic swing can catch three targets and has a 0.75 s cooldown. Vanguard can clear three fresh raiders in a swing. Everyone else needs a second hit or help. The character sheet I opened as Vanguard still said 32.

I held everything else constant for a Warden and injected three Damage ranks, raising the axe to 37.76. Across the 42% and 50% conditions combined, 0/6 survivals became 6/6. This demonstrates a sharp threshold in this setup. It does not establish the right starting stats. A stationary policy also wastes the Scout's mobility, preparation speed and larger pack. Compare a moving Scout with a stronger starting build before judging that role.

## Build order

The following numbers are proposed test targets. Estimates are focused person-days for a first playable version using the existing Godot project, excluding external playtest recruitment and full asset production. Work through the checkpoints in order. Art exploration can run alongside the first two.

### 1. Make the raid tell the truth · 2–4 days

1. The host picks the first sector at day start and announces it visually at the keep. Give the player a useful warning before spending anything. Lock the displayed sector through night one. If additional fronts open later, announce them before the next assault. Recheck actual spawn angles after terrain avoidance and show the source direction separately from live positions.
2. Drive the crest, compass, map and objective from a shared raid record containing the announced fronts, live raid-only count and current state. Serialize the forecast for saves and late joins. Keep fauna, unrelated guardians and neutral creatures out of the total. Handle a persistent boss explicitly.
3. Separate **incoming**, **contact**, **regroup** and **last stand**. Introduce a short regroup only after the close attackers clear, the hearth has taken no hit for 3 seconds and the next group is far enough out. If that never happens, delay the release or skip the call. Keep dawn on time. Never describe a new spawn gap as safety.
4. On loss, replace generic advice with the first breached sector, rushers that reached the fire, structural damage and one relevant suggestion. Hide the rescue countdown at defeat. Offer a same-seed retry with the existing party and protect the prior save.

**Exit check** — For 20 seeds the forecast must match every first assault. A joining player must see the same sector and count. No “regroup” while a raider is striking home. At least one measured 6–8 second repair opportunity in a successful introductory night.

### 2. Give preparation a payoff · 4–7 days

- Start a branch experiment at 42% and 50% of the **first solo night's budget only**, with the real sector. Leave the global horde factor alone. It affects several caps and the kill XP calculation. Also test a constant full-night budget spread over smaller arrivals to isolate pacing from total count.
- Compare the existing opening against one where an ordinary first-night raider falls to one clean starting hit for every class. Use a tutorial enemy variant or a narrow health adjustment. Keep tougher enemies visually distinct. Do not silently grant permanent stats. Recheck tower hit counts, XP, kill rewards and the transition to night two.
- Stage three recognizable beats. First, a small group announces the lane and leaves room for a mistake. Second, introduce the ember runner behind the regular line. Third, combine the two and let the player choose between intercepting and repairing. Meter arrivals by travel time and live pressure. Test a queue around the hearth that limits simultaneous swings while the rest seek another opening. Preserve destructible routes and server authority.
- Give a common enemy an audible foot plant and a readable 0.3–0.45 s windup before its first damaging contact. Cancel on stagger, death or lost range. The current ground melee can deal damage immediately when ready. Time the player impact to the existing animation. Try a brief local impact accent, a short buffered input and a reduced-flash setting. Never pause the multiplayer simulation for a hit.
- Compare building a short funnel with two towers, two towers alone, a mobile kit and an unprepared control, all on the same material and time budget. Record damage prevented, time to first contact, downs, repair windows and dawn HP. A wall that diverts a crowd has value even when it takes zero damage.

**Exit check** — All four roles have a viable first night in human play. A prepared route consistently outperforms a blind control. A player survives a correct read plus one missed intercept. Keep later nights, bosses and 2/4/8-player scaling unchanged until independently tested.

### 3. Finish the hearth, one gate and the approach · 6–10 days

**Art direction.** Think of a fortress built by smiths who replace a broken stone with a better one. Give every large form a heavy base, one broad face, a cut corner and a deliberate metal joint. Reserve gold edges for things the player can change. Use the diamond cut through the brass as the crew's signature. It should be visible from behind the dwarf, on a banner in the rain and as a 16-pixel map icon.

| Visual job | Treatment | Check in play |
|---|---|---|
| Home | Blue basalt #384354, forged copper #B56132, warm flame with a pale center, gold #F4B456. A suspended ember makes a landmark taller than the crowd. | Cover the HUD. Find home from each trail at 40 m, day and night. |
| Safe construction | Oxidized teal #1B6467, chipped edges, visible braces, fitted stone feet. Let repaired parts retain a bright band or patched plank. | From the normal camera, distinguish blueprint, staffed, damaged and upgraded states. |
| Incoming threat | Illuminate a single brass arc and staggered chevrons toward the approach. Repeat that shape on the wall lamp. Use a short directional horn, text and a map wedge. | In grayscale, still identify both the target side and a blocked placement. |
| Characters | Keep the dwarf rigs, strong beards and class colors. Enlarge the readable back motif, add a restrained rim in shadow and give each role a distinct idle and work pose. | Identify allies, runner and common raider in a one-second capture with labels hidden. |
| Landscape | Fewer, larger grass masses with quiet paths. Break the sawtooth mountain rhythm with a low saddle and one distinctive mass per bearing. Reduce horizontal banding and pitch-black gaps in distant ridges. | A returning player can orient from the horizon. A moving enemy reads against the ground. |

**Blender production order**

1. Finish the beacon first. The supplied [study](HearthCompass.blend) contains a fire bed, four keystones, inlaid compass, standards, floating ember, lookout shells and separate Signal_N/E/S/W meshes. The [GLB](HearthCompass.glb) contains all signal meshes. In the game, hide all four until the host announces a sector. The study displays east. Godot supplies the flame, sparks, lighting and environment.
2. Turn the two shells into reusable corner posts, lintels, roof sections and lamps. Author on the existing 4 m building grid, 5 m storey, 20 m room and 0.6 m starting deck. Keep supports, doors and openings consistent with player-built geometry. Do not bake the whole decorative courtyard into every save.
3. Make one distinctive Watchtower with an obvious aiming head, scaffold, finished silhouette and two upgrade stages. Preserve the Turret and Up2/Up3 nodes. Reuse the cuff, bolts and stone feet for the workbench, store and gate. Give stock a visible low/full state. One readable prop is worth more than five floating labels.
4. Build a clear first enemy pair. Put ordinary raiders low and broad, with dark silhouettes and subdued materials. Give a runner a pitched-forward gait, two high trailing embers and a short rising sound. Keep hit flashes local. Make a silhouette sheet at actual encounter distances before sculpting small details.
5. Finish one Elder Oak and a stretch of trail. Paint broad color shifts into trunk, foliage and roots. Keep the hit/fell animation and align the fall with visible contact. Replace square airborne specks near the camera with soft fading motes. Use that same path for the menu's live view back toward home.

**Study limitations.** The comparison uses identical camera poses within each pair and hides the HUD. The study also changes station and sign positions, roof caps, labels, light, fog, shadows of the new geometry, paving, particles, ridge scale and antialiasing. It is an art mockup. The signal is manually selected. Existing collision, building validation and interact distances were never moved in gameplay. A production version must derive them from the same anchors, keep the current walkable bed or deliberately retest it, and preserve upper-floor clearance and old saves. Bake small-light detail and merge materials before use. The study uses extra lights and added about 110 draw calls in the matched player shot.

### 4. Teach the loop through the world · 3–6 days

**First minute.** Start with a clear Solo option, Host and Join. Move IP, port and router details under the relevant multiplayer path. Let the chosen dwarf work in the actual courtyard. The current title says build 33, project metadata says 25 and four players, and part of the README requires 29. Put display version, network compatibility and party size in one place.

- **0–15 seconds.** Light the assigned edge of the hearth. Show one task, “Prepare the east approach.” The starter stock of 48 wood and 28 stone already buys two towers. Accept early building or gathering. Make the opening stock visible at the bins.
- **15–60 seconds.** Show one legal tower position and its coverage, with an optional barricade offset that leaves an obvious gap. Prompt “Move closer and hold E” after placement. The preview appears 4.3 m ahead but work starts within 3.8 m. That small step is a preventable interruption. Offer a first-use ghost, keep free placement and let experts dismiss it.
- **Rest of daylight.** Point to a short trip for a particular upgrade. Show a homeward time estimate while away and a warning before dusk. Preserve early-ready voting. Switch guidance based on actions completed. Today a 35-second timer replaces the basics with the horse goal regardless of what the player did.
- **At the stockpile.** Distinguish what was just banked, what the crew can afford and what is missing. Credit externally earned crystals to the travel milestone once, or explicitly say “crystals carried home.” Prevent double credit through trading, reclaiming or save reload. Show the player how to use a new unlock.
- **During danger.** Clear unrelated harvest badges, landmark receipts, repair hints on undamaged objects and giant world-space labels. Give one high-priority threat a consistent marker at the edge. Keep a small directional wedge and one text line. Test 720p, 1080p, ultrawide, larger type, reduced flash and remapped inputs.
- **Camera.** The oak hid the dwarf when I turned home. Backing into my finished tower compressed the 6.2 m spring arm to roughly 0.8 m. Add a small shoulder shift, fade a blocking friendly surface locally and blend back to the normal arm length. Keep solid-world collision and test roof interiors, stairs, mounted travel and aiming.

Use B as the entry point for quick defenses and pieces, with a clear route to K for castle projects. Keep quick hotkeys. Show supplies, site validity and work as separate states. In the planner, shrink the map to an inset until requested and show the selected room's outline, price shortfall, blocked entrance or missing support directly on the preview. Maintain shared payment, refunds and confirmation for removal.

**Exit check** — Four of five first-time players can identify home and the advertised approach within 10 seconds, finish a defense without instructions from a tester in 90 seconds and explain the first result. Watch a second five-player group after revision. Log time lost to menu navigation, rejected placements and camera occlusion.

### 5. Give the crew a reason to go out tomorrow · 4–8 days for one route

The current loop already has eight hearth tiers, five shuffled outer biomes, 67 wilderness destinations, pets, meals, equipment, research, elites and a persistent milestone boss. The opportunity is to connect those rewards to a place the player cares about.

Prototype **the broken bell**. After night one, leave a scar on the threatened entrance and reveal a cracked warning bell. The nearby caravan offers the missing casting. The crew can take the safe salvage home for a repair reserve or finish restoring the bell for an earlier warning on that side. Reuse the existing chest, domain rewards and project work. Both paths must be viable. Give the choice a physical consequence at dusk and keep the normal forecast useful either way.

- Let the Scout tag the incoming trail, the Engineer mark a structure for helpers, the Vanguard secure a breach and the Warden rally around it. Add a single contextual ping for build, danger or revive. Keep every essential action available to a solo player. Show who contributed what at dawn.
- Use food as an expedition decision. Show the cooking pot as soon as someone brings back game. Recommend one meal based on the next trip or raid. Show its duration against time remaining. Let pets carry routine supplies once the player understands a resource.
- Connect biome identity to an encounter rule and a visible construction reward. Test a charred pass with intermittent orange ground cracks, a high route around them and blackened iron facing for the completed gate. A frost dragon in the Cinder Wastes currently follows tier parity. Either explain that contrast visually or choose guardians by biome.
- Stage the long arc as the first held gate, first complete hall, first expedition trophy and first Colossus. Keep the post-boss endless option. Watch the marginal payoff from improvements once fort strength starts raising raid cost. Display the projected increase before confirmation and check that a purchase improves survival across matched seeds.

**Exit check** — At dawn the crew can name what failed, choose a route for a reason and point to the change on return. A late joiner can identify the selected goal. Its state survives a host save and reload.

## Technical checks before multiplying assets

| Measurement | Observed in the source build | Next step |
|---|---|---|
| Fixed keep view at midday | Tier one 4,053 draws and 6.35M primitives. Tier four 7,750 and 28.56M. | Keep fixed camera captures for tiers 1, 4 and 8. Track both draw submission and geometry. |
| Tier four with resources hidden for diagnosis | 2,851 draws, 26.67M primitives. | Combine resource materials, instance distant trees and rocks by small cells, swap to interactive actors nearby. Preserve individual harvest and save IDs. |
| Tier four without MultiMesh batches with unlimited or >110 m range | 7,577 draws, 4.61M primitives. | Split broad foliage and rubble batches spatially. Add distance LOD and a cheap shadow proxy. This toggle removed geometry. The timing benefit of an actual optimization still needs measurement. |
| Tier four without sun shadows | 2,873 draws, 7.06M primitives. | Compare cascade distances and caster ranges. Keep contact shadows near dwarves and cover. These diagnostic changes overlap. |
| Synthetic tier-three siege | 500 injected raiders, 48 defenses, overhead view. Two 5 s windows averaged 33.6 and 34.8 FPS, p99 45.8 and 44.0 ms. | Separate crowd animation, simulation and drawing. The current 1/2/4-frame animation stride and offscreen skip already help. Profile pose changes and skinning by distance before adding a cheaper far mesh. Preserve authoritative hits, pathing and nearby readability. |

Godot Compatibility, 1280 × 720, RTX 5090, source/debug run. The keep comparisons held world simulation still. The stress scene used four local player objects, high-health fixtures and suppressed extra waves. Other world actors remained. These are diagnostics on one PC. Confirm on a release build and a named midrange target before setting minimum specs. Provisional goals are 60 FPS in normal play on the chosen target, and 95th percentile frame time under 33 ms in the extreme scene. Profile 1% lows on actual combat separately. Godot reported texture and object/resource cleanup warnings at shutdown. Check repeated world changes and memory trend before attributing a runtime leak.

The source art supports selective reuse. Blender inspection found a one-mesh Vanguard with 24 actions and a one-mesh Raider with five. The exported oak already consolidates its source parts into five meshes. Inspect runtime imports before deciding where to simplify. Test the GL compatibility vertex-color conversion on each new asset family to avoid mismatched color.

**Networking.** The four-process loopback balance check passed, including late join, knockdown and dawn. The eight-player plus overflow check passed twice in isolation after one failure under concurrent test load. On the first run the rejoining client restored its character, health and inventory, then failed the combined crew-count and roster assertion. Log both values independently with peer ID and snapshot revision. Check whether other clients exit before the last assertion. Repeat under delayed traffic. These tests do not measure human teamwork, WAN latency or eight-player frame rate.

**Budget for the milestone.** Roughly 19–35 focused person-days for the five prototypes above, with profiling and validation throughout. Prove steps 1–2 in the first 6–11 days before committing to a wider art pass. If time is tight, keep the beacon, readable sector, a single defense and a useful loss report. Defer the bell, new regions, additional equipment, major renderer changes and a full character rebuild.

## Implementation map

| Work | Start here | Regression coverage |
|---|---|---|
| Forecast, budget, breach and impact | [Director](../../scripts/fort_raid_director.gd), [balance](../../scripts/fort_balance.gd), [horde](../../scripts/fort_horde.gd), [field](../../scripts/fort_field.gd), [host simulation](../../scripts/world.gd) | Add sector, travel-time, hit threshold and no-false-breather assertions alongside [raids](../../tests/raid_test.gd) and [horde navigation](../../tests/horde34_test.gd). |
| Character and build feedback | [Player](../../scripts/player.gd), [HUD](../../scripts/fort_hud.gd), [defense work](../../scripts/fort_construction.gd), [siege indicators](../../scripts/fort_siege_indicators.gd), [readability](../../scripts/fort_readability.gd) | Recheck blocked and unaffordable ghosts, tower reach, sign camera and key prompts. Review [siege](../../tests/siege22_test.gd) and [building pieces](../../tests/fort29_test.gd). |
| Beacon, grid and materials | [Keep](../../scripts/fort_castle_art.gd), [fire](../../scripts/fort_campfire.gd), [growth](../../scripts/fort_hearth_growth.gd), [pieces](../../scripts/fort_pieces.gd), [art loader](../../scripts/fort_art.gd), [lighting](../../scripts/fort_vista.gd) | Verify floor height, gate gaps, all eight spawn anchors, tier-two station move, camera clearance and tower pivot names. |
| Rewards and salvage | [Encounters](../../scripts/fort_encounters.gd), [expedition](../../scripts/fort_expedition.gd), [cooking](../../scripts/fort_cooking.gd), [save format](../../scripts/fort_save.gd) | Claim once with simultaneous inputs, reconnect at dusk, load an older expedition and check earned travel progress. |
| Performance and crew | [Scenery batches](../../scripts/fort_landscape.gd), [groundcover](../../scripts/fort_foliage.gd), [network host](../../scripts/main.gd), [sound](../../scripts/fort_sound.gd) | Repeat [stress probe](../../tests/perf34_probe.gd), [late join](../../tests/balance_network_driver.gd) and [eight-player test](../../tests/crew_network_driver.gd). Confirm sound priority with headphones and speakers. |

## Trial notes

The [CSV](RaidTrials.csv) contains 22 conditions × 3 director seeds (8402, 4257, 2491). The opening shell was present. The test requested terrain seed 1314299075 after world creation. Some scenery, AI timing and wildlife have independent randomness. The initial rendered playthrough used the same terrain seed and director seed 8402 with 30 fixed frames/s. The controls used 60 fixed frames/s, so small timing differences are expected.

For the staged trials the dwarf started at X 1.65, Z 1.98. The two completed towers were at X 4, Z ±8.5. The four-tower stress case mirrored them at X −4. Each case retained 24 repair wood and 12 stone, independent of the staged build cost. A control with no towers isolates tower effects. It leaves the value of alternative purchases untested. The driver faced a nearby enemy every 0.1 seconds, held attack and repair, attempted Slam against four nearby raiders, Rally below 82 HP and Field Turret when available. It did not move deliberately after dusk, spend earned points, cook or craft. The extra Warden test alone granted three damage ranks at the start.

For the experimental director, scale planned threat at night start and at each pulse. For the sector variants, use the chosen lane center ±45° for every spawn. Leave individual HP, damage and active cap intact. The budget fraction changes how quickly enemies are released. Tracking measured proximity within 6 m of the world origin every 0.1 s. The CSV breather field counts sampled seconds with a nearby raider during that call. A surviving hearth at 85 seconds counts as a win. The controlled tests do not sample the full space of tactics or seeds.

Before using an existing automated check as a visual baseline, verify its flags. In this checkout the standard test flag skips the starter shell, disables wildlife and enlarges the flat center. Capture the normal opening separately.
