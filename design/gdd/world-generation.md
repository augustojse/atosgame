# World generation

Status: Draft by Claude, not reviewed. This file states what the design needs. The code work picks the methods.

## Overview

A seed creates a galaxy, its stars, planets and terrain. The same seed always gives the same result.

## Player Fantasy

"I can see a mountain, walk to it, and later see it from orbit."

## Detailed Rules

### Layers

1. **Galaxy:** star positions and types from the galaxy seed.
2. **System:** star, planets, moons, orbits.
3. **Planet:** radius, gravity, climate, water level, biome map, palette.
4. **Terrain:** large shapes first (continents, ridges), then detail near the player.
5. **Landmarks:** hand-made pieces (ruins, beacons, great trees) placed by rules.
6. **Scatter:** rocks and plants from biome tables.
7. **Player changes:** the only data that a save stores.

### World variety

Each planet combines one value from each row. The combination must change how the player moves.

| Axis | Values |
|---|---|
| Size class | moon (4 km radius), world (16 km), mega world (64 km or more) |
| Topology | shield plains, canyon webs, island chains, mountain spines, sinkhole caves, floating stone, ice shelves |
| Life scale | meadow, giant forest, mega flora (kilometer plants), herd world, colossus world |
| Sky and time | long day, permanent dusk (no spin), ringed sky, storm season, long dark winter |
| Water | dry, rivers and lakes, ocean, ice |

- Most worlds in the game lean large: giant plants, giant animals, long horizons.
- One planet has 4 to 8 **regions**. A region has its own landform, species set, palette and one landmark.
- Two planets in one system must differ in at least 3 axes.
- Size classes above the moon are targets. The engine work must prove them before the design depends on them.

Example worlds (original):

| World | Mix | What the player remembers |
|---|---|---|
| Teyra (Stage 1) | moon, hills and ridges, giant forest | the first Orrun |
| Vhal | mega world, mountain spines, long dark winter | frozen passes and beasts that migrate before the cold |
| Sunmere | world, island chains, kilometer plants | walking the roots from island to island |
| Ossary | world, floating stone, permanent dusk | gliding between hanging cliffs with glowing life below |

### Quality rules

- A landmark is visible from most points: aim for one every 500-800 m.
- Biomes change over 100-300 m, not on a hard line.
- Each planet has one idea that a player can name ("the world with the walking forests").
- Hand-made content is placed inside procedural land. Pure noise is not sufficient.

### Rendering needs

- Level of detail from grass blades to the whole planet with no visible pop.
- Far megaflora and colossi stay visible as cheap versions.
- Generation runs on background threads or the GPU and never stops the frame.

## Formulas

```
system_seed = hash(galaxy_seed, star_id)
planet_seed = hash(system_seed, planet_index)
chunk_seed  = hash(planet_seed, face, level, x, y)
```

## Edge Cases

- A generator update must not move player buildings. A save records the generator version.
- A generated landing site is rejected if the slope or water makes landing impossible.

## Dependencies

Engine terrain and streaming, save system, biome and species data.

## Tuning Knobs

Planet radius, noise layers, biome tables, landmark spacing, scatter density, view distance.

## Acceptance Criteria

1. Two machines with one seed give the same terrain heights.
2. A player change survives leave and return.
3. No frame takes longer than twice the budget during travel at maximum ship speed.
