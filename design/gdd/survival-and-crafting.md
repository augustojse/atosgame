# Survival, gathering, crafting and camp (Stage 1)

Status: Draft by Claude, not reviewed. Parent: `stage-1-first-world.md`.

## Overview

Four values (health, stamina, water, food), night cold, gathering, crafting and a small camp.
Survival gives a reason to explore. Survival must not interrupt exploration often.

## Player Fantasy

"I prepare well, so I can go far."

## Detailed Rules

### Needs

- Water is more urgent than food, and water is easier to find.
- After a drink or meal, the value does not drain for a grace period.
- At zero water or food, health falls to a floor of 10 and stops. Needs alone never kill in Stage 1.
- At zero water or food, maximum stamina is half.
- Night lowers warmth. When cold, stamina returns at half speed. A fire removes cold.
- Health returns slowly when water and food are both above 30.

### Combat and danger

Stage 1 has little combat. The cutter pushes small animals away. Skitters (dog-sized, night, Lantern Fen)
attack in packs of 3 and run from fire.

### Gathering

| Resource | Source | Tool | Yield per node | Respawn |
|---|---|---|---|---|
| Fiber | reeds, vines | hand | 3 | 1 day |
| Stone | loose rocks | hand | 2 | 2 days |
| Reedwood | fallen branches, young stalks | cutter | 4 | 2 days |
| Ferrite | rust-colored outcrops | cutter | 3 | 3 days |
| Glowsap | lantern ferns | cutter | 2 | 1 day |
| Bulbfruit | low vines | hand | 2 | 1 day |
| Water | streams, lake, rain collector | flask | 1 drink per use | none |

The player never cuts a living megaflora trunk in Stage 1.

### Crafting

| Item | Recipe | Station |
|---|---|---|
| Cutter | 3 stone, 4 fiber | hand |
| Flask (3 drinks) | 6 fiber, 2 reedwood | hand |
| Campfire | 4 stone, 5 reedwood | build |
| Workbench | 10 reedwood, 6 stone | build |
| Smelter | 15 stone, 5 ferrite | build |
| Ferrite plate | 3 ferrite, 1 reedwood | smelter |
| Fuel cell | 4 glowsap, 1 fiber | workbench |
| Glider | 12 fiber, 8 reedwood, 4 glowsap | workbench |
| Roast bulbfruit | 1 bulbfruit | campfire |
| Bed | 8 reedwood, 10 fiber | build |

The ship needs 10 plates (30 ferrite, 10 reedwood) and 6 fuel cells (24 glowsap, 6 fiber).
This is 10 ferrite nodes and 12 glowsap nodes, about 20 minutes of gathering.

### Camp

- Stage 1 has four placed objects: campfire, workbench, smelter and bed. Each sits on flat ground.
- Walls, floors and roofs arrive in Stage 2 (`building.md`).
- Removal returns 100% of the materials.
- Inventory: 24 slots, stack of 50. Stage 1 has no weight limit.

## Formulas

```
water(t) = 100 - max(0, t - grace_water) × 100 / drain_water
food(t)  = 100 - max(0, t - grace_food)  × 100 / drain_food
fall_damage = max(0, v_impact - safe_speed) × fall_scale
```

`t` is minutes since the last full drink or meal. A partial drink restores 35 water.
A bulbfruit restores 15 food; a roast bulbfruit restores 30 food.
With the values below, a 4 m fall is safe and a fall above about 23 m is fatal.

Stamina: maximum 100. Sprint costs 12/s, climb 6/s, swim 4/s. It returns at 20/s after 1 s.

## Edge Cases

- If stamina is zero during a climb, the player slides, then falls. The glider still opens.
- If the inventory is full, the item stays in the world.
- If the ground is too steep for a placed object, the preview turns red and shows the reason.
- If the player uses all nodes near the camp, respawn restores them. No resource can run out.

## Dependencies

Planet and movement (`stage-1-first-world.md`), skills later (`progression-and-skills.md`).

## Tuning Knobs

| Knob | Start value | Safe range |
|---|---|---|
| drain_water | 40 min | 25-60 |
| drain_food | 60 min | 40-90 |
| grace_water / grace_food | 6 / 10 min | 3-20 |
| safe_speed | 9 m/s | 7-12 |
| fall_scale | 8 | 5-12 |
| health floor at zero needs | 10 | 1-30 |

A "relaxed" setting stops all drain.

## Acceptance Criteria

1. With full values, the player explores for 30 minutes without a forced drink.
2. Zero water never reduces health below 10.
3. Each recipe consumes the listed items and gives one result.
4. A campfire removes cold within 5 m.
5. Removal of a placed object returns all materials.
