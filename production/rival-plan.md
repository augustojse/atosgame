# Plan: compete with No Man's Sky

Date: 2026-12-31. Written by Claude from Augusto's request. Updated after Augusto's first play test.
This plan adds targets and work items to `production/roadmap.md`. The stage order and the stage proofs do not change.

## The honest answer

A small team with no budget cannot match No Man's Sky in the **amount** of content.
The game has [ten years of free updates](https://en.wikipedia.org/wiki/No_Man%27s_Sky).
We can compete in a **smaller space**, and we can be better at one thing: **living giants**.

| We will not match | We can match | We can be better |
|---|---|---|
| The number of features | Smooth frame rate on a mid-range PC | Giant creatures that are places: climb, live on and study them |
| 32 players in one session | Seamless flight from ground to space | Fewer worlds, each with hand-made landmarks and one clear idea |
| VR and many consoles | A clear and consistent art style | Creature behaviour and ecology that change what the player does |
| Voice, music and animation volume | A good first hour | Co-op for 4 that needs teamwork on a giant |

Players name [repetitive generation, bugs, boredom and shallow play](https://vaporlens.app/app/275850/no_mans_sky) as common complaints.
These complaints are our targets. The source gives counts of mentions, not a study.

## No Man's Sky today

Versions 7.0 to 7.16 and earlier 2026 updates ([news](https://www.nomanssky.com/news/), [update summary](https://nmsguide.com/guides/nms-updates-2026-whats-new)):

- Space stations to own, player alliances, orbital bases, ship interiors (corvettes), warp to any visible star.
- Creature companions (up to 30) and creature battles, faction campaigns, settlements, fishing, expeditions.
- [Up to 32 players](https://gametree.me/blog/no-mans-sky-multiplayer/) in one session on new platforms.
- [Minimum PC](https://www.explosion.com/game-guides/no-mans-sky-system-requirements/): Windows 10, Core i3, 8 GB RAM, GTX 1060 3GB or UHD 630.

## Targets for each area

"Today" is `main` on 2026-12-31. "Target PC" is `ajse-nitrok` (GTX 1650 Mobile) at 1080p.

| Area | Atos today | Measurable target | Better than No Man's Sky? |
|---|---|---|---|
| Performance | aa9ac68: slowest 95th percentile 14.4 ms, start 8.7 s, 369 MB, 1 frame above 50 ms in 10 minutes | 95th percentile frame at or below 16.7 ms. Start to play in 15 s or less. No hitch above 50 ms in a 10 minute route. Game uses 4 GB RAM or less. | Possible, because the game is smaller |
| World generation | One 4 km moon, four biomes | Stage 3: 4 worlds that differ in 3 axes or more. 4 to 8 regions for each world. A landmark every 500 to 800 m. | In identity, not in number |
| Visual design | Flat low poly shapes, simple light, empty ground | A written art guide. Night glow, fog, shadows and clouds. 8 of 10 testers can name the region from one screenshot. | A different style, not more detail |
| Creatures and animation | One code-made giant | Stage 3: 3 giants and 12 smaller species. Feet stay on the ground within 0.3 m. Each species has 4 behaviours or more. | **Yes. This is the main goal.** |
| Plants | A few generated plant types | 6 plant types for each biome. One giant plant that the player can climb in each world. | Yes, for giant plants |
| Movement and exploration | Walk, sprint, jump, climb | Glider and swim. Something new in view or within 60 s of travel. | Yes, for climbing |
| Digging and caves | No digging | Dig and fill in co-op, caves to find, edits saved. Targets in ADR-0003. | No. No Man's Sky has it. |
| Survival and crafting | Stage 1 recipes | A new player completes the goal chain in 2 to 3 hours with no help. | No. Keep it short. |
| Building | Four camp objects | Stage 2: 30 snap pieces. A base of 500 pieces holds the frame target. | No |
| Skills and talents | None | 6 disciplines. First talent point in 20 minutes. Two players can differ clearly. | Yes, more character identity |
| Danger and combat | Little or none | Skitters, weather and falls in Stage 1. Each death has a cause that the player can name. | No |
| Ship and space | Flight to orbit | Stage 3: travel between worlds with no loading screen. Ship upgrades change the handling. | No |
| Galaxy | None | Stage 4: 1000 star systems from seeds. A new system is ready in 10 s. Save file at or below 10 MB after 20 hours. | No |
| Multiplayer | A first network layer | 4 players for 60 minutes with no desync or crash. Each player uploads 1 Mbit/s or less. | No in count. Yes in teamwork. |
| Sound and music | None | Every player action and creature has a sound. Each biome has ambient sound and music. | Possible for creature sound |
| Story and goals | One goal line | The player always knows one next goal. 3 beacons tell the first chapter. | Possible |
| Menus and access | A HUD with key help | Main menu, settings, key mapping, gamepad, text size and color options. | No |
| Stability and saves | Saving is in progress | No crash in a 2 hour test. A save from an old version still loads. | Yes |

## Work items in order

**Rule for scheduled runs:** take the first item that is not done, that no open thread owns, and whose conditions are met.
Read the sections from top to bottom: first **P**, then **G**, then **U**. Do not take items from **Done**.
Mark an item done in the same PR, with the proof. One item is one thread. Split an item if it is too large.
**Person** means that a person must judge the result.

### P. Augusto's play test (2026-12-31)

Two threads already own these items.

| Item | Note from Augusto | Proof when done | Owner |
|---|---|---|---|
| [ ] **P1** | The world randomly turns white | The cause is named. Screenshots over a 10 minute run keep the ground colors. | "Build first playable planet". Cause: idle chunks were freed. Fix merged (PR 43). PC check open. |
| [ ] **P2** | The text at the screen edge is cut off (seen in the screenshot) | All text fits at 1280x720, 1920x1080 and after a window resize. | "Build first playable planet". Fix merged: the window fits the screen. PC check open. |
| [ ] **P3** | The controls are too messy | 10 game actions or fewer on screen: move, look, jump, sprint, interact, use tool, inventory, build, scan, menu. **Person.** | "Build first playable planet". Done: 9 actions on screen. **Person** check open. |
| [ ] **P4** | The player needs an inventory | One inventory screen shows, uses and crafts items with mouse or gamepad. | "Build first playable planet". Done: Tab opens the inventory. |
| [ ] **P5** | The player needs a build menu | One build menu replaces the build shortcut keys. | "Build first playable planet". Done: B opens the build menu. |
| [x] **P6** | Models are too simple | 20 to 30% more triangles on the player, creatures and plants. The counts are in the PR. | "Improve models, lighting and view distance" |
| [x] **P7** | The graphics need work: dynamic lighting | Sun shadows move with the day. Campfires, glow plants and tools light the ground. | "Improve models, lighting and view distance" |
| [x] **P8** | LODs to see farther | The view reaches twice as far as before. No visible jump between detail levels. | "Improve models, lighting and view distance" |

P6, P7 and P8 pass only if the frame target holds in a full A1 report. The code is merged. The A1 report on the PC is still open.
P8 limit: the planet has a 4 km radius, so the horizon hides far land from the ground. Giants draw twice as far only from high places.

### G. Digging and caves

Design: `docs/architecture/adr-0003-digging-and-caves.md`. Start G1 now if no thread edits `chunk_builder.gd`.

- [ ] **G1. Test** (_Taken by the thread "Build digging and caves test", 2026-12-31. Scheduled runs: do not start it._ Built; it waits for `bash tools/dig_test.sh --gpu 1` on the PC.): one cave column and one dug hole on the planet, with a C++ mesher. Pass: no visible cracks, the frame and memory targets on the PC, and a Windows build. If it fails, record why and test Voxel Tools with a thin layer.
- [ ] **G2. Density and edits** in `src/core/`: `ground_below`, the dig action, protected places, save and conversion of old saves. Unit tests.
- [ ] **G3. Dig tool:** dig and fill with the cutter, a preview circle, sound and dust. Stone and ferrite go to the inventory. Needs P4. **Person.**
- [ ] **G4. Co-op:** the host orders the edits. Test with 4 players, including a late join.
- [ ] **G5. Caves:** cave areas from the seed, entrances, glowsap and veins, darkness with a suit lamp.
- [ ] **G6. Find caves:** the scan shows cave entrances and ore near the player.

### U. Content that follows the No Man's Sky updates

The order follows the named updates of No Man's Sky, oldest first, and skips what we already have or do not want.
Items that were C3 to D4 are now inside this list. Each U item opens when **P** is done.

- [ ] **A7. Orrun feel:** foot placement, weight, sound, warnings, reactions. **Person.**
- [ ] **A10. Playtest the whole loop** from crash to orbit. **Person.**
- [ ] **B4.** The other four skill disciplines, after playtest notes on the first two.
- [x] **U1. A ride** (Pathfinder): ride a ridgehopper. Base parts that suit long trips. _Done (thread "Build first playable planet", 2026-12-31): ride, tent and beacon._ **Person** check of both.
- [x] **U2. Story and tasks** (Atlas Rises): the three beacons tell the first chapter. A small task board. _Done (thread "Build first playable planet", 2026-12-31)._ **Person** check of the words.
- [x] **U3. Water** (The Abyss): swim, dive, underwater plants and creatures. Done 2026-12-31: `tests/unit/water_test.gd`, `production/qa/evidence/water-dive.png` and `water-gather.png`. The fish are scenery. Underwater caves and large sea animals are not built. Person check: air time and dive control.
- [x] **U4. Creature generator** (Visions, Origins): body plans, sizes, colors and behaviours from data. Done 2026-12-31: `tests/unit/wildlife_test.gd`, `production/qa/evidence/wild-herd.png` and `wild-plans.png`. 4 body plans, 3 tempers, one herd at a time. Person check: the shapes.
- [x] **U5. Companions** (Companions): tame a small creature that helps to find ore or food. Done 2026-12-31: `tests/unit/wildlife_test.gd`, `production/qa/evidence/companion.png`. The companion is a young one of a friendly wild kind. Person check: is the search useful.
- [x] **U6. Weather** (Origins): storms and seasons that change play. Done 2026-12-31: `tests/unit/weather_test.gd`, `production/qa/evidence/weather-storm.png` and `weather-rain.png`. No thunder sound and no snow. Person check: how often and how it looks.
- [x] **U7. Second world, then third and fourth** (NEXT, Worlds), each with one giant. Was C4. _Taken by the thread "Build first playable planet", 2026-12-31. Scheduled runs: do not start it._ Part 1 done: Vesh, the second world (`tests/unit/travel_test.gd`, `production/qa/evidence/vesh-ground.png`). Each world now has its own kind of giant (`core/giants.gd`, `production/qa/evidence/giants.png`), and the galaxy gives a third and more worlds. Done with U20 (the floating giant of Vesh).
- [x] **U8. Travel between worlds and ship upgrades** (NEXT, Living Ship). Was C6. Part 1 done: solo travel between Teyra and Vesh. Co-op travel done: the host flies and the crew follows (`coop_test.gd`). Ship upgrades done (`module_test.gd`).
- [x] **U9. Village** (Frontiers): one small settlement with people who give tasks. Done 2026-12-31: `tests/unit/village_test.gd`, `production/qa/evidence/village.png`. The people stand still. Person check: the words and the gifts.
- [x] **U10. Danger** (Desolation, Sentinel): a derelict ship to search, and one guard enemy with a simple fight. Done 2026-12-31: `tests/unit/wreck_test.gd`, `production/qa/evidence/wreck-guard.png`. No weapons and no fight animation. Person check: the fight.
- [x] **U11. Fishing and cooking** (Aquarius). Done 2026-12-31: `tests/unit/fishing_test.gd`, `production/qa/evidence/fishing-bite.png`. No rod model or line in the world. Person check: the wait and the bite window.
- [ ] **U12. Fossils and relics** (Relics): dig them up. Needs G3.
- [ ] **U13. The galaxy** (Atlas Rises, Worlds Part II): star map and systems from seeds. Was D1. Part 1 done: a star map with 4 systems and 8 worlds, 6 from seeds (`core/galaxy.gd`, `galaxy_test.gd`). Each far world now has one of 4 land shapes (`data/galaxy.json`, `shapes_test.gd`). Open: more systems, stars and planets visible in the sky.
- [ ] **U14. Warp travel** with no loading screen (Forsaken). Was D2. Part 1 done: a warp animation covers the load of a flight (`view/warp_cover.gd`). Open: no load at all (build the new world in the background).
- [ ] **U15. Long-term goals** and rare worlds: the Long Garden story. Was D3. Part 1 done: garden stones on 6 far worlds open a dead star with the world Nhal and the garden heart (`galaxy_test.gd`). Open: more goals, more rare worlds.
- [ ] **U16.** More than 4 players, only after a bot test passes at 8. Was D4.
- [ ] **U17.** Move slow code to C++ only where A1 reports show a need. Was C7.

Next ideas from the named updates (added 2027-01-01). None of them needs digging or PC results to start. The order is Claude's pick.

- [x] **U18. Ship upgrades** (Synthesis, Orbital, Voyagers): modules from wrecks and far worlds, such as a longer star jump or a heat shield. Done when 2 modules change what the Lark can do. Done 2027-01-01: boost thrusters and jump coil (`tests/unit/module_test.gd`). No heat shield. Person check: flight with the boost.
- [x] **U19. A trade station** (Cosmos, NEXT): one station above a world, where surplus items buy parts that are hard to find. No money system and no alliances. Done 2027-01-01: one station above each world, 6 trades (`data/station.json`, `tests/unit/station_test.gd`).
- [x] **U20. A giant that behaves differently** (Worlds, Origins): one kind that walks in the sea or flies slowly, with its own way up. Closes the open part of U7. Done 2027-01-01: the giant of Vesh floats, and players climb its tendrils (`float_m` in `data/giants.json`, `tests/unit/drifter_test.gd`).
- [x] **U21. Large sea animals** (The Abyss): one large, calm swimmer to follow and study. Done 2027-01-01: the Deepsail (`src/core/swimmer.gd`, `tests/unit/swimmer_test.gd`).
- [x] **U22. A photo view** (Foundation and later): hide the text, free the camera, save a picture. It also makes the daily update easier to show. Done 2027-01-01: Esc, then "Photo view" (`view/photo_view.gd`, `production/qa/evidence/photo-view.png`). Not tried with a gamepad.
- [x] **U23. Weekly goals** (Expeditions): a short list of goals from the date, with a small reward. No server and no events. Done 2027-01-01: 3 goals per week on the Tasks page (`data/weekly.json`, `tests/unit/weekly_test.gd`).

### How each update maps

Source: the [update table on Wikipedia](https://en.wikipedia.org/wiki/No_Man%27s_Sky) (39 entries when read).
The [official release log](https://www.nomanssky.com/release-log/) has 57 entries, with expeditions and new platforms.

| No Man's Sky update | What it added | Our plan |
|---|---|---|
| Foundation | Bases, freighters, game modes | Bases done (B3). No freighters. |
| Pathfinder | Base sharing, ground vehicles | U1 |
| Atlas Rises | Story, missions, co-op | U2, U13. Co-op done (B1). |
| NEXT | Full multiplayer, fleets, new planets | U7, U8. No fleets. |
| The Abyss | Underwater | U3 |
| Visions | New creatures, fossils | U4, U12 |
| Beyond | More players, VR, automation | U16. No VR. No automation now. |
| Synthesis | Inventory, ship upgrades | P4, U8 |
| Living Ship | Living ships, story | U8, U15 |
| Exo-Mech | Mech suit | Skip. Climbing giants is our focus. |
| Desolation | Abandoned ships | U10 |
| Origins | More life, weather, volcanoes | U4, U6 |
| Next Generation, Prisms | Better visuals | P6 to P8 |
| Companions | Pets | U5 |
| Expeditions, The Cursed, Swarm | Timed events | Skip until the game is sold |
| Frontiers | Settlements | U9 |
| Sentinel, Outlaws | Ground and space combat | U10. No space combat now. |
| Endurance | Freighter bases | Skip |
| Waypoint | Switch port, relaxed mode | Settings already exist (A9). No port. |
| Fractal, Interceptor, Echoes, Omega | VR, more enemies, pirates, events | Skip |
| Orbital | Space stations, ship design | Later, after U8 |
| Worlds Part I and II | New planet generation, water worlds | U7, U13 |
| Aquarius | Fishing | U11 |
| Relics | Fossils | U12 |
| Beacon | Many settlements | Skip. One village (U9). |
| Voyagers, Breach | Walk-in ships, ship parts | Later, after U8 |
| Remnant, Xeno Arena | Heavy cargo, creature battles | Skip |
| Cosmos, Forsaken | Stations, alliances, trade, warp | U14. The rest is later. |

### Done

- [x] **A1. Measure.** A benchmark route through the real game. It records frame times, load time, hitches and memory. Done when one command writes a report from `ajse-nitrok`. Proof: `bash tools/bench.sh --gpu 1 --minutes 10` wrote [this report](qa/evidence/bench/2026-12-31-0749-ajse-nitrok/report.md) (commit aa9ac68, power-saver profile).
- [x] **A2. Fix performance** until the targets pass on the report from A1. Passed on the PC at 4128d14: 95th percentile 14.6 ms, no frame above 50 ms in 10 minutes.
- [x] **A3. Art guide** in `design/art-guide.md`: palette, shape rules, light, fog, glow. Proof: `production/qa/evidence/art-*.png` and `tests/unit/art_test.gd`. Augusto has not reviewed the look.
- [x] **A4. Light and sky:** shadows, fog, night glow, clouds, within the frame budget. Proof: `production/qa/evidence/sky-*.png`. The frame budget needs a check on the PC.
- [x] **A5. Ground detail:** grass, rocks and plant groups that move in wind. Proof: `tests/unit/ground_test.gd` and `production/qa/evidence/ground-*.png`. The frame budget needs a check on the PC.
- [x] **A6. Player model and animation:** walk, run, climb, glide. A CC0 astronaut by Quaternius with a helmet made in code. Proof: `tests/unit/model_test.gd` and `production/qa/evidence/model-*.png`. The feel needs a person.
- [x] **A8. Sound and music,** first pass. Sounds are made in code (`src/view/sound/`). Proof: `tests/unit/sound_test.gd`. Not done: music for each biome, and a person has not listened yet.
- [x] **A9. Main menu, settings, gamepad, short teaching steps.** Proof: `tests/unit/menu_test.gd` and `production/qa/evidence/menu-*.png`. A person must test a real gamepad.
- [x] **B1.** Co-op test with 4 players and network measurements. Results: `production/qa/evidence/coop-b1.md`. Not tested on 2 real computers.
- [x] **B2.** Full save and load for co-op worlds. Tested on one computer, not on 2 real computers.
- [x] **B3.** Snap building, 30 pieces. A 500 piece base is not yet timed on the PC.
- [x] **B5.** One giant task that needs two or more players. The thorn burr on the Orrun. No person played it yet.
- [x] **B6.** Creature study: scan, observe, help. Knowledge opens new actions. Three species. No person played it yet.
- [x] **C1.** Caves and overhangs decision (ADR-0002). Replaced by ADR-0003.
- [x] **C2.** World generator with the axes in `design/gdd/world-generation.md`, regions and landmarks. _Taken by the thread "Build first playable planet". Regions, landmarks, ground colors, landforms and plant mixes are in. New plant species belong to U4._

## Checks that stay for every item

1. `bash tools/ci/check.sh` passes, and the `verify` skill is complete.
2. A visible change has a screenshot.
3. A change to drawing or world code has a new A1 report. Without the PC, the PR says "not measured".
   Compare full runs only. Short runs on `ajse-nitrok` gave 55 to 120 fps for the same scene.
4. Every new asset has a licence record in `assets/LICENSES.md`.

## Limits of this plan

- No dates. We do not know the speed of the work yet.
- Targets are proposals. Change them after the first measurements and playtests.
- Agents cannot judge fun, weight or beauty. Without a person, A7 and A10 stay open.
- Augusto asked for these items before the roadmap stage proofs pass. The roadmap stages stay the goal.
- A budget helps most with creature art, animation and playtesters (`production/budget-priorities.md`).
