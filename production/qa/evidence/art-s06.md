# STAGE1-S06: art guide (cloud check)

## Changes
- `design/art-guide.md`: shape, palette, light, fog, glow, and how to check a screenshot.
- Fog thins with height. The land is now visible from 300 m (`art-06-climb-300m.png`).
- Steppe fiber has amber seed heads. Ferrite has ember tips. Each region now has a common glow.

## Commands and results
- `bash tools/ci/check.sh`: all checks passed.
- Screenshot tour: no script errors. `art-02-orrun.png`, `art-05-night.png`, `art-06-climb-300m.png`.
- Failing input: fog at a negative altitude uses the ground density (the function clamps it).

## Not tested
- No person judged the look.
- No check on the target PC.
