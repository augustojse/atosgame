# The Lark: repair, launch and flight (Stage 1)

Status: Draft by Claude, not reviewed. Parent: `stage-1-first-world.md`.

## Overview

The *Lark* is a two-seat survey ship. The player repairs three systems, then flies from the ground to orbit.

## Player Fantasy

"I fixed it with my own hands, and now the sky is open."

## Detailed Rules

### Repairs

| System | Needs |
|---|---|
| Hull | 10 ferrite plates |
| Engines | 6 fuel cells |
| Lift core | 3 skyseeds |

Each repair shows on the ship model.

### Flight

- Arcade flight with assistance. The ship hovers when the player releases the controls.
- Controls: throttle, pitch, yaw, roll, vertical lift, landing gear.
- Inside the atmosphere: top speed 80 m/s, air drag applies.
- Above the atmosphere: top speed 300 m/s, drag is zero.
- Climb speed has its own limit: 32 m/s inside the atmosphere and 80 m/s above it. The first build (PR #5)
  found that 80 m/s everywhere reaches 2,000 m too fast.
- Gravity decreases with height. Above 1,200 m, the assist holds orbit for the player.
- The player lands on any slope below 15°. A hard touch damages the hull but never destroys the ship in Stage 1.
- One fuel cell gives 5 minutes of thrust. The 6 repair cells fill the tank (30 minutes). A parked ship uses no fuel.
  The workbench makes more cells.

### Stage ending

At 2,000 m, the ship computer shows the star system map with one other world. A message says:
"Range not sufficient." The player can return and continue to play.

## Formulas

```
air_density(h) = max(0, 1 - h / atmosphere_top)
drag = drag_coefficient × air_density(h) × v²
g(h) = g0 × (R / (R + h))²
```

At h = 2,000 m with R = 4,000 m, gravity is 44% of surface gravity.

## Edge Cases

- If fuel is zero in the air, the ship glides down with emergency lift. It never falls like a stone.
- If the ship lands in water, it floats.
- If the player leaves the ship in the air, the game refuses above 3 m.
- If the player flies toward the Orrun, the ship assist steers away at 40 m.
- If the player flies far from the planet, the assist turns the ship back at 3 km height.

## Dependencies

Planet and atmosphere rendering, level of detail from ground to orbit, crafting.

## Tuning Knobs

Top speeds, drag coefficient, thrust, fuel time per cell, landing slope, assist strength.

## Acceptance Criteria

1. The ship does not lift before all three repairs are complete.
2. Ground to 2,000 m takes 45 to 90 s with no loading screen.
3. The planet shows as a full sphere from 2,000 m.
4. The player lands again within 50 m of the camp.
