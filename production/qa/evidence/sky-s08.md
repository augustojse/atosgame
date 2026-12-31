# STAGE1-S08: light and sky (cloud check)

## Changes
- Clouds in the sky shader (three noise layers). They fade out above the air.
- A weak second night light, so steep canyon walls are visible.
- Glow blooms more at night.
- Shadows and fog existed before this item (fog height rule: `art-s06.md`).

## Commands and results
- `bash tools/ci/check.sh`: all checks passed.
- Screenshot tour: no script or shader errors. `sky-02-orrun.png`, `sky-05-night.png`, `sky-08-canyon.png`.
- Edge case: from orbit, no clouds are drawn in the sky (`07-orbit` tour shot).

## Not tested
- Frame time on the PC. Run `bash tools/bench.sh --gpu 1 --minutes 10`.
- No person judged the look.
