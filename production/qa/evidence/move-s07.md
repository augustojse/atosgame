# STAGE1-S07: floor contact, start push, terrain work (cloud check)

## Causes and fixes
- Floor lost on slopes: a speed that pointed up by a rounding error stopped the floor snap. The player now presses into the ground and snaps to it.
- Ship hid the player: the Elder Belltree collider started at the origin, where the player stands. It pushed a new player about 5 m toward the ship. The elder is now placed before it enters the world, and after each origin move.
- One 51.3 ms frame in 10 minutes: many finished chunks could appear in one frame. They now appear within a 4 ms budget each frame.

## Commands and results
- `bash tools/ci/check.sh`: 48 tests, 0 failed.
- Two new tests fail on the old code and pass now: start position, walking on a slope.
- Scratch walk on six slopes: off the floor in 501 of 2880 frames before, 40 after (slopes of 42 to 50 degrees).
- Screenshot: `move-01-crash-site.png`.

## Not tested
- The 51 ms frame: only a new `tools/bench.sh --minutes 10` run on the PC can confirm the fix.
