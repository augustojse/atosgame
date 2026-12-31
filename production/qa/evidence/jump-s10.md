# STAGE1-S10: jumps on slopes, and a log for slow frames (2026-12-31)

## Cause of the lost jumps

The finest terrain chunk under the player sometimes had no collision shape.
The detail selection hid the chunk, and the game removed its shape.
A scratch run in real time showed 18 of 20 standing jumps with no ground under the player.

## Fix

The player now stands on `Planet.ground()`. It returns the drawn triangle under a direction.
The terrain has no collision shapes. Trunks and the Elder Belltree still have them.

## Checks

| Command | Result |
|---|---|
| `bash tools/ci/check.sh` | 53 tests, 0 failed |
| Scratch jump script, real time, 5 cases of 20 jumps | 0 misses (before: up to 18 of 20) |
| `--shots` tour in xvfb | No script or shader errors. See `floor-08-canyon.png` |
| Bench with the hitch limit set to 9 ms for one run | The report lists each slow frame with its work |

Failing input: `test_a_cliff_cannot_be_walked_up` walks into a canyon wall.

Not tested: the target PC. Cloud frame times say nothing about the PC.
The canyon left wall at night is still dark.
