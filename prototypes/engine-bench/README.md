# Engine benchmark

A throwaway test for `docs/research/engine-comparison.md`. It measures two things:

- `cpu.gd`: the build time of terrain chunks (65 x 65 vertices) in GDScript and in a C++ GDExtension.
- `gpu.gd`: the frame time of many low-poly trees with one shadow light.

## Run

1. Get `godot-cpp` into `godot-cpp/` from <https://github.com/godotengine/godot-cpp>.
2. Run `godot --headless --dump-extension-api`.
3. Run `scons target=template_release custom_api_file=$PWD/extension_api.json`.
4. Run `mkdir -p .godot && echo 'res://bench.gdextension' > .godot/extension_list.cfg`.
5. Run `godot --headless --path . -s res://cpu.gd`.
6. Run `godot --path . --rendering-method forward_plus -s res://gpu.gd`.

Note: On a laptop with two GPUs, add `--gpu-index 1` to step 6. Check the `gpu=` line.

## Results, 2026-12-31

Godot 4.8 stable, editor binary. Extension built as `template_release`.

PC: `ajse-nitrok`, i7-9750H (12 threads), GTX 1650 Mobile, open-source NVK driver, Ubuntu 26.10.
The window was 2112 x 1188.

| Terrain build | GDScript | C++ extension |
|---|---|---|
| PC, one thread, ms per chunk | 5.86 | 2.05 |
| PC, worker pool, chunks per second | 894 | 3227 |
| Cloud (4 threads), one thread, ms per chunk | 3.13 | 1.32 |
| Cloud (4 threads), worker pool, chunks per second | 974 | 2335 |

The two versions gave the same vertices (largest difference 0.0 m).

| Trees on the PC | Count | Frame ms | GPU ms | Render CPU ms | Draw calls |
|---|---|---|---|---|---|
| MultiMesh cells, one mesh | 10 000 | 9.41 | 4.13 | 0.28 | 53 |
| | 50 000 | 12.38 | 5.32 | 0.42 | 107 |
| | 100 000 | 13.49 | 6.96 | 0.58 | 174 |
| | 250 000 | 17.25 | 11.65 | 1.24 | 377 |
| MultiMesh cells, two LODs, trees end at 900 m | 100 000 | 7.62 | 4.40 | 0.84 | 158 |
| | 250 000 | 8.48 | 4.88 | 1.12 | 236 |
| | 500 000 | 6.27 | 4.76 | 1.27 | 227 |
| One node per tree | 1 000 | 3.90 | 2.60 | 0.57 | 19 |
| | 5 000 | 4.25 | 3.08 | 2.44 | 25 |
| | 10 000 | 5.04 | 3.47 | 3.48 | 27 |
| | 20 000 | 7.83 | 3.86 | 6.72 | 28 |

Screenshot: `production/qa/evidence/engine-bench-gtx1650-100k-lod.png`.

## Limits of this test

- One run for each case. Frame time changes between cases are not all explained.
- Flat ground, one material, no textures, no animation, no physics, no network, no post effects.
- No streaming over time, so no measure of frame spikes.
- Not run on Windows. The extension did compile for Windows from Linux (`scons platform=windows`, MinGW-w64).
