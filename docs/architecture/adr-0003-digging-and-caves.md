# ADR-0003: Digging and caves

## Status

Proposed (Claude chose it, Augusto can change it). It replaces ADR-0002.
The design needs the test in step G1 before the full build.

## Date

2026-12-31

## Requirement

Augusto, after a play test: "no mans sky has digging for resource gathering, cave finding etc."

## Decision

Keep the height field. Add a **density field** in `src/core/` that is used only where the ground has a cave or a dig.
We write the mesher in C++ (GDExtension).

| Part | Design |
|---|---|
| Ground value | `density = height - altitude`, then caves, then each edit in order. Above zero is rock. |
| Voxel columns | A column of small cells below one square of the finest terrain grid. It exists only if it holds a cave or a dig. |
| Seams | The sample grid follows the drawn terrain triangles. Without caves or digs, the mesh is the same surface. |
| Mesher | Marching tetrahedra in `native/`. It needs no lookup tables. |
| Height field | The terrain chunk leaves out the squares that have a voxel column. |
| Cell size | 1 m, flat shading. Test 0.75 m if holes look too coarse. |
| Depth | 60 m below the surface. Hard rock below that. |
| Caves | 3D noise from the seed, only inside cave areas. A 2D cave map marks the areas. |
| Edits | A list of operations: centre, radius, add or remove. |
| Distance | Voxel columns draw within 256 m. Farther away, the plain height field draws. |
| Shading | Voxel columns use the terrain shader and keep the cloud shadow lines of `terrain.gdshader`. |

## Rules

- **Game logic:** a new query `ground_below(position)` follows the density downward. Players, skitters, hoppers,
  building and dropped objects use it. Code that only needs the surface keeps `height()`.
- **Dig action:** `GameSim.submit({"type": "dig", ...})`. The simulation checks reach, rate and protected places.
- **Protected places:** the *Lark*, beacons, landmarks, placed buildings and the Orrun's path.
- **Plants and rocks:** an object over removed ground goes away. Giant trunks protect the ground below them.
- **Resources:** the seed places ferrite veins below ground and glowsap in caves. Plain rock gives stone.

## Saves

- The save keeps only the edits. One edit is less than 32 bytes, so 10,000 edits are below 320 KB.
- If one column has more than 64 edits, the save keeps the changed cells of that column instead.
- Caves change the ground, so `GENERATOR_VERSION` rises. The change must convert old saves, not refuse them.

## Co-op

1. A player sends a dig request to the host.
2. The host checks it, gives it a number and sends it to all players.
3. Each PC changes its own density field and builds its own mesh.
4. A player who joins late gets the edit list.

## Performance on the target PC (GTX 1650 Mobile, 1080p)

| Measure | Target |
|---|---|
| Dig input to visible hole | 100 ms or less |
| Frame time, 95th percentile, on the bench route with a dig and a cave part | 16.7 ms or less |
| Frames above 50 ms | 0 |
| Extra memory | 300 MB or less |

All numbers are targets. Nothing in this design is measured.
Meshing runs on worker threads. GDScript is likely too slow for it (an estimate).

## Options that we did not choose

| Option | For | Against |
|---|---|---|
| [Voxel Tools](https://github.com/Zylann/godot_voxel) for the whole planet | Mature, MIT, has edits, levels of detail and save streams. [Version 1.7](https://voxel-tools.readthedocs.io/en/latest/changelog/) is current. | The game logic would read voxel data from a scene node, which breaks rule 2 of the roadmap. Most ground code changes. In our test, caves through the whole planet used 3.5 GB. |
| Keep ADR-0002 (separate cave meshes) | Small work | No digging |
| Lower or raise the height field only | Small work | No tunnels and no caves |

If step G1 fails, test Voxel Tools with a thin edit layer next. Its earlier test with a 40 m cave layer used 465 MB.

## Risks

- Cracks at column borders, mostly at cube face edges and between levels of detail.
- The mesher needs a build for Linux and for Windows. CI must build both. `check.sh` must load the library.
- Skitters and hoppers can fall into holes. The first version keeps them away from dug columns.
- A player can get stuck in a hole. All dug walls are climbable, and "return to ship" still works.

## Result in the cloud (2026-12-31, no graphics card)

- Untouched blocks and dug blocks: the mesh is within 0.1 mm of the drawn terrain.
- No gap pixels in 7 views. The same check finds a gap when a block is hidden.
- The mesher takes 0.4 ms for one block (8 m x 8 cells, 26 layers, no caves). The sample grid takes 3.4 ms once.
- The library compiles for Linux and, from Linux, for Windows. Nobody ran it on Windows.
- Frame time and dig delay need the target PC. This computer draws in software.

Pictures: `production/qa/evidence/dig-g1-hole.png` and `dig-g1-cave.png`.

## Test before the build (step G1)

One cave column and one dug hole on the real planet, on the target PC.
Pass: no visible cracks, the four targets above, and a Windows build that compiles.
