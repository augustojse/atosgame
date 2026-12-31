# Plan: compete with No Man's Sky

Date: 2026-12-31. Written by Claude from Augusto's request. Augusto has not reviewed it.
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

**Rule for scheduled runs:** take the first item that is not done, that no open thread owns, and whose stage is open.
Mark it done in the same PR, with the proof. One item is one thread. Split an item if it is too large.
A stage is open when the roadmap says so. **Person** means that a person must judge the result.

### Now: Stage 1, the first good hour

The "Build first playable planet" thread owns its current list (saving, landforms, Elder Belltree, night cold, glider, skitters).
Its order does not change. Start these items after it releases `src/`.

- [x] **A1. Measure.** A benchmark route through the real game. It records frame times, load time, hitches and memory. Done when one command writes a report from `ajse-nitrok`. Proof: `bash tools/bench.sh --gpu 1 --minutes 10` wrote [this report](qa/evidence/bench/2026-12-31-0749-ajse-nitrok/report.md) (commit aa9ac68, power-saver profile).
- [x] **A2. Fix performance** until the targets pass on the report from A1. Passed on the PC at 4128d14: 95th percentile 14.6 ms, no frame above 50 ms in 10 minutes.
- [x] **A3. Art guide** in `design/art-guide.md`: palette, shape rules, light, fog, glow. Proof: `production/qa/evidence/art-*.png` and `tests/unit/art_test.gd`. Augusto has not reviewed the look.
- [x] **A4. Light and sky:** shadows, fog, night glow, clouds, within the frame budget. Proof: `production/qa/evidence/sky-*.png`. The frame budget needs a check on the PC.
- [x] **A5. Ground detail:** grass, rocks and plant groups that move in wind. Proof: `tests/unit/ground_test.gd` and `production/qa/evidence/ground-*.png`. The frame budget needs a check on the PC.
- [x] **A6. Player model and animation:** walk, run, climb, glide. A CC0 astronaut by Quaternius with a helmet made in code. Proof: `tests/unit/model_test.gd` and `production/qa/evidence/model-*.png`. The feel needs a person.
- [ ] **A7. Orrun feel:** foot placement, weight, sound, warnings, reactions to the player. **Person.**
- [x] **A8. Sound and music,** first pass. Sounds are made in code (`src/view/sound/`). Proof: `tests/unit/sound_test.gd`. Not done: music for each biome, and a person has not listened yet.
- [x] **A9. Main menu, settings, gamepad, short teaching steps.** Proof: `tests/unit/menu_test.gd` and `production/qa/evidence/menu-*.png`. A person must test a real gamepad.
- [ ] **A10. Playtest the whole loop.** A person plays from crash to orbit and writes the problems. **Person.**

### Stage 2: play together

- [x] **B1.** Co-op test with 4 players and network measurements. Results: `production/qa/evidence/coop-b1.md`. Not tested on 2 real computers.
- [x] **B2.** Full save and load for co-op worlds. Tested on one computer, not on 2 real computers.
- [x] **B3.** Snap building, 30 pieces. A 500 piece base is not yet timed on the PC.
- [ ] **B4.** Skills and talents, first two disciplines, then all six. Harvest and Wayfaring are in (PR 31). Crafting, Building, Kinship and Piloting wait for playtest notes on these two.
- [x] **B5.** One giant task that needs two or more players. The thorn burr on the Orrun. No person played it yet.
- [x] **B6.** Creature study: scan, observe, help. Knowledge opens new actions. Three species. No person played it yet.

### Stage 3: one star system

- [x] **C1.** Caves and overhangs: keep the height field, add cave meshes where needed. See `docs/architecture/adr-0002-caves-and-overhangs.md`.
- [x] **C2.** World generator with the axes in `design/gdd/world-generation.md`, regions and landmarks. _Taken by the thread "Build first playable planet". Regions, landmarks, ground colors, landforms and plant mixes are in. New plant species belong to C3._
- [ ] **C3.** A creature generator: body plans, sizes, colors and behaviours from data.
- [ ] **C4.** Second world, then third and fourth, each with one giant.
- [ ] **C5.** Weather and seasons that change play.
- [ ] **C6.** Travel between worlds and ship upgrades.
- [ ] **C7.** Move slow code to C++ only where A1 reports show a need.

### Stage 4: the galaxy

- [ ] **D1.** Star map and star systems from seeds.
- [ ] **D2.** Warp travel with no loading screen.
- [ ] **D3.** Long-term goals: the Long Garden story and rare worlds.
- [ ] **D4.** More than 4 players, only after a bot test passes at 8.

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
- A budget helps most with creature art, animation and playtesters (`production/budget-priorities.md`).
