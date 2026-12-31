# Stage 1: First World (build spec)

Status: Draft. Written by Claude. Augusto has not reviewed it.
Companion specs: `survival-and-crafting.md`, `orrun-colossus.md`, `ship-and-launch.md`.

## Overview

The player crash-lands a small survey ship, the *Lark*, on the moon-sized planet Teyra.
The player explores, stays alive, builds a camp, climbs a walking giant called an Orrun,
and repairs the ship. Stage 1 ends when the player flies the *Lark* into orbit.
Stage 1 is single-player. The code must not block co-op in Stage 2 (see Dependencies).

## Player Fantasy

"I am very small, the world is very big and alive, and I learn to live in it."
The high point is the moment the player stands on the back of the Orrun and sees the planet curve.

## Detailed Rules

### The planet

| Property | Value | Reason |
|---|---|---|
| Shape | Sphere, gravity points to the center | Flight to space must be seamless |
| Radius | 4 km (about 25 km around) | Big to walk, small to build and test |
| Gravity | 9.8 m/s² at the surface | Familiar movement |
| Atmosphere top | 1,200 m above sea level | A launch takes about 1 minute |
| Day length | 30 min (20 day, 10 night) | One play session sees 2 or more days |
| Generation | One fixed seed | Testable, same world for every player |

### Biomes

| Biome | Share of land | Look | Main resources | Danger |
|---|---|---|---|---|
| Bell Forest | 35% | 60-120 m trunks with hanging bell-shaped crowns | reedwood, fiber, bulbfruit | Low |
| Glass Steppe | 30% | Open grass, pale crystal ridges | ferrite, stone | Wind, little water |
| Lantern Fen | 20% | Shallow water, glowing ferns at night | glowsap, water | Skitters at night |
| Highlands | 15% | Cliffs, floating seed clouds | ferrite, stone | Falls, cold |

### Topology

Each biome has its own landform, so the player knows the place by its shape:
tall trunks on rolling hills (Bell Forest), flat plains with ridges (Glass Steppe),
a wide shallow basin (Lantern Fen), and cliffs with one deep canyon (Highlands).

### Handmade points inside the procedural planet

1. Crash site, at the edge of the Bell Forest, 150 m from fresh water.
2. The Orrun walking route: a 3 km loop through forest, steppe and one lake.
3. A lookout ridge 400 m from the crash site. The player sees the Orrun from it.
4. Three old survey beacons. Each beacon reveals one biome on the map.
5. The Elder Belltree, one tree about 250 m tall. The player sees it from most of the forest.
   It is a landmark only. Add it after the other items work.

### Player movement

| Action | Value |
|---|---|
| Walk / sprint | 4 m/s / 7 m/s |
| Jump height | 1.2 m |
| Climb (marked surfaces and creature hide) | 1.5 m/s |
| Swim | 2.5 m/s |
| Glider sink / forward speed | 2 m/s / 11 m/s |
| Camera | Third person by default, first-person toggle |

The player stands correctly on a moving surface (creature back, ship floor).

### First 15 minutes

1. Wake next to the broken *Lark*. The ship computer lists three repairs.
2. Drink at the stream. This teaches water.
3. Gather fiber and stone, then craft a cutter. This teaches crafting.
4. Climb the lookout ridge. The Orrun walks past. No text is necessary.
5. Build a campfire before night. This teaches building and warmth.

### Goal chain

| Step | Goal | Gate | Target time (first play) |
|---|---|---|---|
| 1 | Survive the first night | campfire | 20 min |
| 2 | Set up a camp | workbench | 40 min |
| 3 | Repair the hull | 10 ferrite plates | 70 min |
| 4 | Make fuel | 6 fuel cells | 90 min |
| 5 | Reach the Orrun's back | glider or climb | 120 min |
| 6 | Grow the lift core | 3 skyseeds | 130 min |
| 7 | Launch to orbit | all repairs | 150 min |

## Formulas

`curve_drop(d) = d² / (2 × R)` is the horizon drop at distance `d` on radius `R`.
With R = 4,000 m and d = 400 m, the drop is 20 m. A 30 m Orrun stays visible from the ridge.

`walk_time = 2 × π × R / walk_speed` = 6,283 s (about 105 min) around the planet.

## Edge Cases

- If the player dies, the player wakes at the last bed or the *Lark*. A pack stays at the death point.
- The death pack never disappears. The map shows it.
- If the player is stuck, a "return to ship" command works after a 10 s wait.
- If the player saves on the Orrun, the load puts the player on the Orrun.
- If the player leaves the atmosphere without the *Lark*, this is not possible: the glider cannot gain that height.

## Dependencies

- Survival and crafting, Orrun, ship and launch (companion specs).
- Engine needs: spherical gravity, origin rebasing or large coordinates, moving-platform physics, foot IK.
- Co-op readiness: keep input, simulation and display separate. Keep all world changes in one list of changes.

## Tuning Knobs

Planet radius, gravity, day length, atmosphere top, movement speeds, biome shares, seed.
All values live in data files, not in code.

## Acceptance Criteria

1. A new player finishes the goal chain without outside help in 2 to 3 hours.
2. The player walks around the planet and returns to the start point.
3. The player flies from the ground to orbit with no loading screen.
4. The game holds 60 frames per second at 1080p on a mid-range gaming PC (the roadmap target).
5. A simple single-slot save restores position, inventory, placed objects and repair state.
   A full run takes about 2.5 hours, so Stage 1 needs this before the roadmap's Stage 2 save system.

### Smallest first playable

Build in this order. Each step is playable.

1. Walk, sprint and jump on the sphere.
2. Gather and craft the cutter; water and food meters.
3. One Orrun on its loop that the player can climb.
4. The *Lark* flies to orbit (repairs can be skipped by a debug key).
5. Night, camp building, repairs, goal chain.
