# Fort 40 · Hearth & Home

[Guide and controls](../../../RELEASE_NOTES_40.md) · [Gameplay checks](Checks.csv) · [Packaged co-op checks](Coop.csv) · [Frame timings](FrameTimes.csv) · [Frame samples](Samples.csv)

![A staged five-dwarf performance at the Gilded Stag](Band.png)

## From the catalogue to a crowded inn

The scripted run starts a solo game with a funded stockpile and resources cleared around a plot. It opens **O**, selects [the Gilded Stag](Inn.png) with the mouse, pins a site with **V** and clicks to place the building. It waits for the roof to finish rising and visits the [bar in the gameplay camera](Visitor.png). The test equips a lute from Social and plays a note after closing the panel. Four local characters join for the performance. A save is written to a separate test folder and read back into a new world. The room survives and the players' poses reset.

[The catalogue](Catalogue.png) shows all 15 designs across the three finishes. The [cottage cutaway](Cottage.png) and [bedroom](Bedroom.png) show the five-piece starter interior. The layout check also tests placing a rug underneath furniture, moving a loaded coffer and losing a floor to damage. The [games table](Games.png) shows an actual solo hand in progress.

The [stable and garden](Husbandry.png) use staged animal and crop growth. The [fishing capture](Angling.png) uses a live cast at an accessible lake. Growth and brewing checks advance simulation time. These are scripted play checks. A full evening with a human group has yet to be measured.

## Verification

- 68 Godot 4.5.2 gameplay scripts passed across the main run and targeted rechecks. Early parallel runs collided on a shared host port. Hosting tests were then serialized. An older sapper routing assertion failed on one run and passed on a rerun without changes to enemy routing.
- The four Hearth & Home scripts also passed with rendering in the exported Windows executable. A three-dimensional pose check and turn validation cover solo and multiplayer table play.
- The two-player home test starts a host and guest in separate processes. The guest joins a furnished world, sows barley, plays cards, equips a drum, plays a note and builds a chair. The guest cannot change the host's table finish. The deck of undealt cards stays on the host.
- The first packaged four-player restore runs exposed a race while a client waited for the host's seed. The host now sends the seed before world creation. The corrected package passed twice, including the check that the seed stays the same across the initial full state. The same package passed an eight-player join, capacity and reconnect test, plus lobby, construction plan and village runs. These Windows processes used loopback on one PC. Independent machines and internet latency were outside this run.

## Performance

The 1280 × 720 Compatibility renderer benchmark used an RTX 5090, eight local dwarf fixtures with player physics disabled and 90 warm-up frames per view. Other development tests were active. The furnished tavern measured a 5.39 ms median and 8.05 ms 95th percentile. The dense 320-piece view measured 6.40 ms and 9.60 ms. The open catalogue measured 7.23 ms and 10.72 ms. Its preview stopped rendering after close. A single frame exceeded 16.67 ms among 4,523 measured frames.

Cold scene startup peaked at 169 ms. Staging 320 furnishings together took about 78 ms. The first distant camera cut reached 41 ms. The same distant view with and without furniture reported 3,112 draw calls. These are development measurements on one high-end GPU.
