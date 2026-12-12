# Fort 38 · The Far Realms

## What to try

Start with a cabin, build the next bay by hand, then run a market out of it. Try a second expedition using just the Guild workplaces for trade, forestry, quarrying and research. The question for that playtest is where the castle still earns a room of its own. The keep remains the hub for upgrades, linked wings and curtain walls in this build.

See the [building guide](../../../RELEASE_NOTES_38.md) for controls and prices.

## Building

![Two-storey guildhall assembled in the game](Hall.jpg)

[Lanterns at night](Night.jpg) · [Cabin site preview](Plans.jpg) · [Finished cabin](Cabin.jpg) · [Guild palette](Guild.jpg)

The demonstration hall contains 114 pieces. The camera, supplies, player positions and plot clearance were staged. The test submitted actual piece placements to the host and checked structural support. The hall is an example of free building, separate from the eight master plans. The cabin sequence used a live solo game, a stocked treasury and a cleared nearby encounter. It selected a plan, found a site, built the cabin, undid the placement and built a market.

## The first two expansions

[Foundry at Rustscar](Forge.jpg) · [Elderwood lantern oak](Oak.jpg) · [Stormglass orrery](Orrery.jpg) · [Frostvein wyrm](Wyrm.jpg)

## A northbound trip on seed 8402

![The Choir of Caps after dusk](Spore.jpg)

From the hearth, head north. Each of the five outer rings has a landmark by each cardinal road. The first one you bind in each region pays out for the crew. The order here is specific to this seed.

| Hearth | North road distance | Sight |
| --- | --- | --- |
| 4 | 280 m | [Suncomb Sanctuary](Amber.jpg) |
| 5 | 360 m | [Ember Caldera](Ember.jpg) |
| 6 | 440 m | [The Rose Arcade](Bloom.jpg) |
| 7 | 520 m | [The Choir of Caps](Spore.jpg) |
| 8 | 600 m | [The Sapphire Crown](Ice.jpg) |

The tour moves a camera to each waypoint in the game and sets the time of day for visibility. Both video captures use scripted cameras and have no audio. These are visual reviews. They do not measure the time required to unlock each region in a normal campaign.

## Verification

- [58 gameplay scripts](Checks.csv) completed successfully across the development pass and targeted reruns with Godot 4.5.2. The ledger reports the latest successful run of each script. Earlier runs included a failed sapper assertion, an occupied host port, asset imports in progress and a headless scenery assertion. The sapper check passed twice on rerun. The scenery test now checks actual roadside landmarks that exist on a dedicated host.
- [Nine packaged multiplayer scenarios](Coop.csv) passed on Windows over loopback. The new two-player test sent duplicate market, undo and discovery requests. The host and guest ended with the same pieces, resources and unlocks. The eight-player case included a rejected ninth connection and a reconnect. One castle run failed to load a client during packaging. Three consecutive isolated runs of that scenario then passed. Separate machines and internet latency were outside this check.
- The Windows export ran the rendered building review and the five-biome tour. The final reviews completed without engine warnings or errors. A redundant sky allocation was removed and the capture harness now gives the dummy audio driver time to drain before shutting down.
- The release ZIP was unpacked in memory and every file compared with its source. Both H.264 videos decoded to completion at 1280 × 720 and 30 frames per second.

## Foliage and upgrade cost

[Frame samples and expansion timings](FrameTimes.csv) were collected during development on an RTX 5090 using Godot 4.5.2 Compatibility at 1280 × 720, seed 3434. Both passes used Fort 38. Each camera position settled for 96 frames before a three-second sample. Expansion times measure the synchronous call to change hearth level, separate from ordinary frame time.

| Tier 8 from the keep | Before foliage streaming | After |
| --- | ---: | ---: |
| Upgrade time | 1,913 ms | 330 ms |
| Godot static memory | 1,039 MiB | 372 MiB |
| Reported video memory | 242 MiB | 147 MiB |
| Grass patches | 2,737 | 193 |
| Median frame | 9.70 ms | 9.08 ms |
| 95th percentile frame | 13.82 ms | 13.52 ms |

The main improvement is the cost of expanding the world. The outer-region median stayed close to 4.88 ms. Its 95th percentile went from 8.00 to 8.21 ms. Grass now loads locally and returns to the same coordinates on a return trip. A third of a second is still a visible pause at tier 8. This was one comparison on one high-end GPU. Lower-end hardware and full campaigns with eight human players still need measurement.
