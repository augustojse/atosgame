# Evidence: STAGE1-S01 (2026-12-31)

Cloud machine: 4 CPU cores, no GPU, software rendering (llvmpipe).

| Check | Result |
|---|---|
| `bash tools/ci/check.sh` | 22 tests, 0 failed |
| Ground to 2000 m | 48.4 s (design: 45 to 90 s) |
| Terrain chunk build, GDScript, one thread | 5.4 ms (mean of 100) |
| Visible chunks on the ground | about 410 |
| Draw calls on the ground | 330 to 490 |
| Triangles per frame on the ground | 0.4 to 0.65 million |
| Video memory | about 150 MB |

Software rendering gives 4 to 8 fps at 720p. This number does not predict a real graphics card.
The screenshots in this folder come from `tools/tour.gd`.
