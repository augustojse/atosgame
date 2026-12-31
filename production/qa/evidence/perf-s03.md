# Evidence: STAGE1-S03, crash site performance (2026-12-31)

## Report from the PC test (bc63316, GTX 1650, NVK, 1080p)
Crash site 45 to 53 fps, 99th percentile 78 to 104 ms. Other scenes 92 to 172 fps.

## Measured on the cloud machine (4 cores, headless, CPU only)

| Measure | Before | After |
|---|---|---|
| First terrain load | 11.4 s | 4.7 s |
| Frames over 30 ms during the load | 153 | 0 |
| Terrain selection, per frame | 1.8 ms | 0.01 ms |
| Nearest resource search, per tick | 1.0 ms | 0.05 ms |
| Plant cells, full build in one frame | 84 ms | 3 ms budget per frame |

Cause: the build queue was sorted with a script callback in every frame during the load.
The benchmark also started to measure while the terrain still loaded.
The graphics card result is not measured yet.
