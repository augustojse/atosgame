# ADR-0002: Caves and overhangs

## Status

Superseded by [ADR-0003](adr-0003-digging-and-caves.md): Augusto asked for digging.

## Date

2026-12-31

## Decision

Keep the height field for the terrain. Do not use voxel terrain now.
Make caves and overhangs as separate meshes with collision, placed by the world seed, where a world needs them.

## The test

We built [Voxel Tools](https://github.com/Zylann/godot_voxel) (commit 6e52093, MIT) as a GDExtension for Godot 4.8 on Linux.
The test made a planet of radius 4 km with hills. One case had caves (3D noise). The view distance was 4 km.
It ran on a cloud computer with 4 cores and no graphics card.

| Case | Time until the terrain is ready | Memory of the process objects |
|---|---|---|
| Voxel planet, no caves | 2.8 s | 294 MB |
| Voxel planet, caves in the top 40 m | 3.7 s | 465 MB |
| Voxel planet, caves through the whole ball | 19 s | 3.5 GB |
| For scale: our whole game with the height field | 6.2 s | 157 MB |

The last row is not a fair match: it also loads plants, creatures and sound, and it is a different terrain.

Picture: `production/qa/evidence/c1-voxel-caves.png`. Caves and overhangs look good.
Some edges are jagged where two levels of detail meet.

## Reasons

- The game logic asks for the ground height in many places: players, creatures, building, plants and co-op.
  Voxel terrain replaces that with physics queries on meshes. This changes most of the game.
- Memory grows fast if caves are not limited to a thin layer.
- The GDExtension edition has had less testing than the module edition, as its own documents say.
- We must build or download a native library for each platform.
- The documents of Voxel Tools say that six height maps are the more efficient way to make a planet.

## When to look again

- The game must let players dig or change the shape of the ground (No Man's Sky does this).
- A world needs large connected cave systems that separate meshes cannot give.

## Not tested

The target computer, frame rate, collision, edits, and co-op.
