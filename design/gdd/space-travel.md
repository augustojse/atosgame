# Space travel: planet, star system, galaxy

Status: Draft by Claude, not reviewed.

## Overview

Three ways to travel: atmospheric flight, system cruise, star jump. Each opens in a later stage.

## Player Fantasy

"That light in the sky is a place, and I can go there."

## Detailed Rules

| Mode | Stage | Range | Cost | Player activity |
|---|---|---|---|---|
| Atmospheric flight | 1 | one planet | fuel cells | pilot, land anywhere |
| System cruise | 3 | planets and moons | fuel cells | aim, watch, scan, stop for wrecks |
| Star jump | 4 | nearby stars | jump core charge | pick a star on the map |
| Deep gate | 4, late | far galaxy arms | a long quest chain | travel to rare star types |

- Planets in a system are compressed in distance. A trip takes 1-3 minutes.
- A jump hides the load of the next system.
- The crew shares one ship in co-op: one pilot, others scan, repair or walk inside.
- New worlds need ship modules: heat shield, pressure hull, cold lining. Modules come from exploration.

### Star types (Stage 4)

| Star | Planets | Hook |
|---|---|---|
| Yellow | temperate, rich life | safe start region |
| Orange and red | cold, glowing life | night ecology |
| Blue | harsh light, crystals | rare materials |
| Dead star | ruins, no weather | Long Garden history |

## Formulas

```
jump_range_ly = base_range × (1 + 0.25 × core_tier)
jump_charge   = distance_ly / jump_range_ly        (1.0 = one full charge)
```

## Edge Cases

- A player with no fuel in space sends a beacon and gets a slow emergency drift to the nearest body.
- The ship cannot jump if a crew member is outside.
- A disconnected player wakes in the ship bed.

## Dependencies

World generation, ship, crafting, multiplayer.

## Tuning Knobs

Cruise speed, trip time, base_range, core tiers, fuel costs.

## Acceptance Criteria

1. Travel between two planets needs no menu except the map.
2. All crew members stay in one place during a jump.
3. A return to a visited system gives the same planets.
