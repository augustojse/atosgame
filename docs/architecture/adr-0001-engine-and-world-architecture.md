# ADR-0001: Engine and world architecture

## Status

Proposed (Claude chose it, Augusto can change it)

## Date

2026-12-31

## Summary

The game needs planet-scale worlds, co-op, Linux support and an AI that can build and test it from a terminal.
We use Godot 4.8 with GDScript, keep universe positions in 64-bit numbers and render around a floating origin.

## Engine choice

| Need | Godot 4.8 | Unreal 5 | Unity 6 | Bevy |
|---|---|---|---|---|
| Large worlds | Own floating origin, or a double-precision engine build | Built in | Own floating origin | Crate (`big_space`) |
| Terminal build and test | Yes, one binary of about 140 MB | Heavy install | Needs a license sign-in | Yes, Rust build |
| Text project files | Yes | Binary Blueprints and maps | Partly | Code only |
| Linux | Yes | Yes | Yes | Yes |
| Co-op | Built-in ENet API | Strongest | Packages | Third-party crates |
| License | MIT, no fees | Royalty above a revenue limit | Seat fees above a revenue limit | MIT/Apache |
| Stable API | Yes | Yes | Yes | Breaks often |

Unreal has better rendering tools (Nanite, World Partition). An AI cannot run or inspect it in this cloud setup.
The license terms for Unreal and Unity can change. Check them before a commercial release.

## World architecture

1. **Universe positions** use `DVec3` (three 64-bit floats). The engine `Vector3` is 32-bit in the official build.
2. **Floating origin.** The scene moves so that the camera stays near (0, 0, 0). We do not need a custom engine build.
3. **Terrain** is a cube-sphere quadtree. Chunks are built on worker threads from a seed. Skirts hide the cracks.
4. **Game logic is separate from drawing.** `src/core/` has no scene nodes.
5. **One action path.** Every player action goes through `GameSim.submit()`. A co-op host runs the same function.
6. **Co-op model.** The host owns survival, resources and creatures. Each player owns their own movement and origin.
7. **Data files.** Tuning values are in `data/*.json`.
8. **Physics** uses Jolt for bodies near the player. Far objects use the terrain height function.

## Language

GDScript first. If profiling shows a slow hot spot, move that part to a C++ GDExtension.

## Consequences

- A double-precision build stays possible. It needs a compiled editor, export templates and extensions.
- Each client has its own origin, so network messages must use universe positions.
- This machine has no GPU. Frame rates here come from software rendering and do not predict a real PC.

## Sources

- [Godot: large world coordinates](https://docs.godotengine.org/en/stable/tutorials/physics/large_world_coordinates.html)
- [Godot 4.8 stable](https://godotengine.org/download/archive/4.8-stable/)
