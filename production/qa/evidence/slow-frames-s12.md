# STAGE1-S12: plant and grass work on worker threads (2026-12-31)

## Cause

The PC report for 402d5b5 showed 3 frames above 50 ms.
Two frames built plant cells on the main thread. One built a grass cell.

## Fix

`CellJobs` computes each cell on a worker thread. The main thread only makes the nodes.

## Main-thread time, cloud machine, headless bench with a 60 s route

| Longest time in one frame | Before | After |
|---|---|---|
| Grass | 13.7 ms | 0.1 ms or less |
| Terrain and plants | 12.8 ms | 11.0 ms |
| All of `_process` | 17.3 ms | 11.4 ms |

The times come from one run each, with the hitch limit set to 9 ms.
Not tested: the target PC. The PC must run the 10-minute bench.
