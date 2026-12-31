# STAGE1-S09: ground detail (cloud check)

## Changes
- Grass clumps and pebbles within 45 m of the player (`src/view/ground_detail.gd`). They move in wind.
- The blades take the ground color of their region. Plants in one group now sway out of step.
- No detail above 120 m. No shadows from the detail.

## Commands and results
- `bash tools/ci/check.sh`: all checks passed.
- Crash site: about 1750 instances. Building them took 29 ms over 12 frames in the cloud (about 2.4 ms each frame).
- Screenshot tour: no script or shader errors. `ground-01-crash-site.png`, `ground-04-steppe.png`.
- Edge case: at 500 m height, all detail is removed (test).

## Not tested
- Frame time on the PC. Run `bash tools/bench.sh --gpu 1 --minutes 10`.
- The motion of the wind was not watched, only still images.
