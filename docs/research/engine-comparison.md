# Engine comparison and recommendation

Date: 2026-12-31. It tests the choice in `docs/architecture/adr-0001-engine-and-world-architecture.md`.

## Recommendation

**Stay on Godot 4.8 and extend it with C++ (GDExtension) only where a measurement requires it.**
Do not build our own engine now.

The reasons:

- The measured limits are far above the needs of Stage 1.
- C++ extensions remove the first limit (terrain build) without a change of engine.
- The test extension compiled for Linux and, from Linux, for Windows. I did not run it on Windows.
- Godot has the MIT licence, so we can also change the engine source if necessary.
- An AI can build, test and run it from a terminal. The download is one small binary.

## Measured

Full tables and limits: `prototypes/engine-bench/README.md`. PC: GTX 1650 Mobile with the NVK driver.

- GDScript builds one terrain chunk in 5.9 ms on one thread. C++ needs 2.0 ms.
- With all threads, GDScript builds about 890 chunks per second. C++ builds about 3200.
- 100 000 low-poly trees in MultiMesh cells with two LODs took 7.6 ms per frame.
- 250 000 trees without LOD took 17.3 ms, which is just above the 60 FPS limit (16.7 ms).
- One node for each tree costs CPU time: 6.7 ms for 20 000 nodes.

Rule from the last point: draw scatter (trees, rocks, grass) with MultiMesh cells, not with one node each.

The test does not include animated creatures, physics, textures, network or streaming.
Animated giant creatures are the largest unmeasured risk.

## The limits that make us change

Measure on the target PC at 1080p, with a release build and a real game scene.

| Level | Limit | Change |
|---|---|---|
| 1 | The terrain queue makes the player wait more than 0.5 s at top speed, or game scripts use more than 4 ms of a frame (95th percentile) | Move that part to a C++ GDExtension |
| 2 | 95th percentile frame time is above 16.7 ms, the profiler shows the renderer as the cause, and LOD, MultiMesh, shadow limits and a compute shader path do not correct it | Change the Godot source for that part |
| 3 | Level 2 is still true after the source change | Build the same test scene in Unreal or in a small own renderer, and compare |

## How No Man's Sky does it

- Hello Games uses its own engine. A team of four [started the game](https://en.wikipedia.org/wiki/Hello_Games).
- All content comes from a 64-bit seed, so the same place is the same for every player
  ([development history](https://en.wikipedia.org/wiki/Development_of_No_Man%27s_Sky)).
- Planets are cubes projected onto spheres, built from voxels.
- The pipeline is: voxel generation, polygon build, texturing, then population and simulation
  ([GDC 2017 talk by Innes McKendrick](https://www.gdcvault.com/play/1024265/Continuous_World_Generation_in__No_Man_s_Sky_)).
  I read the summary of the talk, not the full talk.

What we copy: seeds, cube-sphere planets, generation on worker threads, and saves that keep only changes.

One difference: our design uses a height field. A height field cannot make caves or let a player dig.
Voxels can. If the game needs digging or caves, test [Voxel Tools for Godot](https://github.com/Zylann/godot_voxel/releases)
before the terrain code grows. Its version 1.7 supports Godot 4.5 and later as an extension.

### Multiplayer in No Man's Sky

- Since the Beyond update, [8 to 32 players can meet](https://www.nomanssky.com/beyond-update/), by platform and place.
  The shared hub (Space Anomaly) holds 16.
- A [party is 2 to 4 players](https://nomanssky.fandom.com/wiki/Multiplayer) (community wiki).
- Other players appear as you travel. The world itself needs no transfer, because each PC builds it from the seed.
- I found no official description of the network protocol.

### How we can grow past 4 players

1. Keep one host that owns the changes (ADR-0001).
2. Send only the seed, the changes and the objects near each player.
3. Add a headless Godot server as an option, so that no player PC carries the load.
4. Test with bots at 8 and then 16 players, and measure host CPU and upload.

The player limit stays 4 until such a test passes.

## Existing engines

| Engine | Scale | Linux and Windows | Cost for a sold game | Fit for an AI | Verdict |
|---|---|---|---|---|---|
| Godot 4.8 | Own floating origin, or a [double build](https://docs.godotengine.org/en/stable/tutorials/physics/large_world_coordinates.html). No Nanite or World Partition | Yes | None (MIT) | Very good | **Use** |
| Unreal 5.8 | Best built-in tools for large worlds (Nanite, World Partition) | Yes | [5% royalty above 1 million USD](https://ai-game.dev/blog/unity-pricing-unreal-royalties-2026) | Weak: large install, binary assets | Level 3 candidate |
| Unity 6 | Entity system for large counts, own floating origin | Yes | [Free below 200 000 USD a year, then 2310 USD a seat](https://ai-game.dev/blog/unity-pricing-unreal-royalties-2026) | Medium: needs an account licence | No clear gain |
| Bevy | Code first, `big_space` crate | Yes | None | Good text project, but the API changes often | No |
| O3DE | Built for large 3D | Yes | None | Large build | No: smaller community |

The closest existing engine to the large-world features of No Man's Sky is Unreal.
No engine gives the seeded galaxy. We must write that part in every case.
Unreal Engine 6 is [announced](https://gamingonlinux.com/2026/05/unreal-engine-6-is-all-about-generative-ai-fortnite-and-the-verse/page=3/),
with early access expected at the end of 2027.

Check the official licence pages before a sale. The prices above come from a third-party page.

## Our own engine

It is possible. It is not the fast way to a playable game.

| For | Against |
|---|---|
| Full control of streaming, precision and GPU culling | We must write or join: renderer, input, asset import, animation, physics, audio, network, UI and tools |
| No parts that the game does not use | No editor, so every content change needs our own tool |
| Free libraries exist (SDL3, Vulkan, Jolt, ENet) | GPU drivers differ. Each must be tested on real hardware |
| AI agents can write much of the code | A person must judge the picture and the feel. Errors in graphics code are hard for an agent to see |

The parts that made No Man's Sky special are the world generator and the content rules.
We can write those inside Godot, in C++ where necessary. If we later move, the seed logic in C++ can move too.

If you want to start an own engine, use `docs/research/engine-prompt.md`.

## Where a budget would help

For the engine: a second test PC with Windows and a mid-range GPU from AMD or NVIDIA.
Paid engine licences would not help now. See `production/budget-priorities.md` for the full list.
