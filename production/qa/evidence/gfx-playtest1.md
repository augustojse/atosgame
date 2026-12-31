# Graphics pass after the first playtest (cloud check)

Each picture shows the old build on the left and the new build on the right. Both use Forward+ on a software driver.
Files: `gfx-01-day.png`, `gfx-05-night.png`, `gfx-06-300m.png`.

| Model | Triangles before | After |
|---|---|---|
| Belltree | 570 | 726 |
| Spire | 68 | 80 |
| Fern tree | 178 | 224 |
| Elder Belltree | 2096 | 2508 |
| Fiber, reedwood, stone | 57, 80, 44 | 73, 96, 52 |
| Glowsap, ferrite, bulbfruit | 68, 96, 114 | 80, 108, 132 |

The Orrun back grid has 29% more cells. The astronaut has tanks, shoulder plates and knee plates.

- View: far giants draw a simple copy beyond 450 m. The draw distance grows from 1700 m to 3400 m with height. Fog is thinner.
- Light: cloud shadows, contact shadows (SSAO), longer sun shadows, lamps on glow plants, a suit lamp.
- Tests: `bash tools/ci/check.sh`, 110 tests, 0 failed.
- Not tested: frame rate, start time and the look on the PC. A cloud machine cannot measure them.
- To measure one part: run the game with `-- --no-ssao` or `-- --no-shadow-blend`.
