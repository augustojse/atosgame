# STAGE1-S04: white orbs, exit leaks, night light (cloud check)

## Changes
- Terrain: real per-face normals in the mesh. The shader no longer builds normals from screen derivatives.
- Terrain and low-poly shaders: color is clamped to zero or more before `pow`.
- Night: a dim moon light and a less blue ambient color.
- Day or night (HUD, cold, skitters) now depends on the place, so it matches the sky.
- The loading label is created only when it is used. This removes the leaks at exit.

## Commands and results
- `bash tools/ci/check.sh`: 33 tests, 0 failed, all checks passed.
- `godot --headless --quit-after 600`: no leak or error lines.
- Screenshot tour (`-- --shots=DIR`, llvmpipe): 10 shots, no script errors.
- Failing input: a random-bytes `save.dat`. The game logs one read error and continues (exit code 0).

## Not tested
- **The white orbs fix is not verified.** The orbs did not appear on this machine before the change.
- Exit leaks on a real GPU.
- Frame rate on the target PC. The terrain mesh now uses more video memory (about +30 to +70 MB here).
