# The Orrun (Stage 1 giant creature)

Status: Draft by Claude, not reviewed. Parent: `stage-1-first-world.md`.

## Overview

The Orrun is a calm, six-legged grazer, 30 m at the shoulder and 55 m long. It carries a garden on its back.
Skyseed pods grow only in that garden. The *Lark* needs 3 skyseeds. The player cannot kill the Orrun.

## Player Fantasy

"The mountain is alive. I can walk on it if I respect it."

## Detailed Rules

### Behavior states

| State | When | What the player can do |
|---|---|---|
| Walking (3 m/s) | most of the day | Glide onto it from high ground |
| Grazing | 4 stops on the loop, 90 s each | Climb a leg slowly |
| Drinking | at the lake, once per loop, 120 s | Walk up the lowered neck |
| Resting | at night, kneels | Easiest climb, but the night is cold |
| Shaking | stress reaches 100, lasts 4 s | Hold on or fall |
| Alarmed | after a shake, 60 s | No boarding |

The loop is 3 km: about 17 minutes of walking plus 8 minutes of stops and drinking.

### Stress

- Stress rises when the player sprints or jumps on the hide, or cuts near the head.
- Stress falls when the player walks, crouches or stands still.
- Before a shake, the Orrun gives a low call and its ridge plates rise for 2 s. This is the warning.
- During a shake, the player holds the grab button. This costs stamina.

### Climbing and harvest

- Moss ridges are handholds. Bare plates are not climbable.
- The garden has 5 pods. The player picks a ripe pod by hand. A pod grows again in 1 day.

### Physics and animation

- Six legs, each with foot placement on the real terrain.
- The body tilts with the ground, at most 8° except during a shake.
- Head and tail react with delayed secondary motion. The Orrun looks at a nearby player.
- The player's position is local to the creature's body, so the player does not slide off a walking Orrun.
- A foot that comes down near the player pushes the player back. It never kills at full health (60 damage).

## Formulas

```
stress(t+dt) = clamp(stress + (gain_sprint × sprinting + gain_jump × jumps/dt
               + gain_cut × cutting_near_head - calm × not_sprinting) × dt, 0, 100)
shake_stamina_cost = shake_drain × 4 s
```

With the values below, 10 s of sprinting on the hide starts a shake. A shake costs 60 stamina.

## Edge Cases

- If the player falls during a shake, the glider opens on demand.
- If the Orrun's route meets a player building, the game blocks placement within 15 m of the route.
- If the player is under a foot, the game pushes the player out. The player never goes through the terrain.
- If the player waits at night, pods stay harvestable.
- If the Orrun leaves the loaded area, the game keeps its route position by time, not by physics.

## Dependencies

Movement and moving surfaces, glider, stamina, navigation on the fixed loop, creature animation.

## Tuning Knobs

| Knob | Start value |
|---|---|
| gain_sprint | 10/s |
| gain_jump | 15 per jump |
| gain_cut | 25/s |
| calm | 5/s when not sprinting |
| shake_drain | 15/s |
| walk speed | 3 m/s |

## Acceptance Criteria

1. The player boards the Orrun in each of the three ways (glide, leg, neck).
2. The player stands still on a walking Orrun for 60 s without drift.
3. Feet touch the ground without visible sliding on a 20° slope.
4. The warning comes 2 s before each shake.
5. No player action reduces the Orrun's health; it has none.
