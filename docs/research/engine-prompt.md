# Prompt: build a custom engine for Atos

Status: a prompt only. Nobody started this engine. The recommendation is to stay on Godot
(`engine-comparison.md`). Use the prompt in a new, empty repository, so that the game continues.

```text
<context>
Build "Atos Engine", a custom engine for a stylized low-poly survival and exploration RPG
with seamless travel from ground to space to galaxy, and co-op for up to 4 players.
The game will be sold. All names, creatures, art and code are original.
Read design/gdd/ and production/roadmap.md from the augustojse/atosgame repository first.
The game already runs on Godot 4.8. This engine must prove that it is better, or stop.
</context>

<stack>
C++20, Vulkan 1.3, CMake. Linux and Windows. SDL3, volk, VMA, EnTT, Jolt Physics, ENet,
FastNoise2, cgltf, ozz-animation, miniaudio, Dear ImGui, Tracy.
Only licences that permit sale. Record each in THIRD_PARTY.md. No paid tools or assets.
Use a library where one exists. Build only what this game needs.
</stack>

<architecture>
1. Universe positions are 64-bit. Draw relative to the camera, with reversed-Z depth.
2. Planets are cube-sphere quadtrees with LOD, built on worker threads from a seed.
   The same seed and version give the same world on Linux and Windows.
3. The GPU culls and draws scatter with indirect draws.
4. Game logic runs without a window. Rendering only reads it.
5. Every player action goes through one command path that a host can check.
6. Creature, item, biome and skill values are data files with hot reload.
7. Saves hold the seed and the player changes only.
8. The terrain interface permits voxels, so that caves and digging can come later.
9. A headless mode renders a screenshot to a file, so that an agent can check the picture.
</architecture>

<gate>
After M2, stop. Compare with Godot on the same PC and report both:
- 250 000 trees of 72 triangles with one shadow light at 1080p. Godot 4.8 needed 17.3 ms
  without LOD, and 8.5 ms with LOD and a 900 m tree range (GTX 1650 Mobile, NVK).
- Terrain chunks of 65 x 65 vertices per second. Godot with a C++ extension built 3227.
Continue only if the engine is at least 2 times better on a number that the game needs.
</gate>

<milestones>
M1 Window, Vulkan renderer, debug camera, headless screenshot, tests in CI for Linux and Windows.
M2 One seeded planet with LOD from surface to orbit, plus the tree test. Then the gate.
M3 Lighting, shadows, atmosphere, fog, night glow, water.
M4 Character, third and first person, physics, glTF import.
M5 Creature animation and simple AI, including one giant creature that the player can climb.
M6 Survival, crafting, building, save and load.
M7 Co-op for 4 players, with a host that owns the world changes.
M8 A star system with different planets and ship travel, then a galaxy.
</milestones>

<budgets>
Target: 1080p at 60 FPS on a GTX 1650 class GPU. 95th percentile frame time under 16.7 ms.
No frame over 33 ms during streaming. Under 4 GB RAM and 2 GB video memory.
</budgets>

<done>
A milestone is done when it builds on both systems without warnings, tests pass (with seed
determinism), Vulkan validation shows no errors, and you give a screenshot and measured
frame times from a real run. If you could not run or measure something, say so.
</done>

<working_rules>
Start with M1 only. First write docs/architecture.md and the M1 task list.
Make a small commit for each working step. Work only inside this repository.
Ask before you add a dependency outside the list or delete a file that you did not make.
Stop after each milestone and report: what works, the measurements, and the next step.
If the same failure stays after 3 attempts, stop and report it.
</working_rules>
```
