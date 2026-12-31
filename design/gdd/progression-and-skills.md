# Progression, skills and talents

Status: Draft by Claude, not reviewed. Augusto left the reference system open. This file recommends one.

## Overview

The player improves disciplines by doing things, then spends points in a small talent web for each discipline.

## Player Fantasy

"I become a better explorer, and my friend becomes a different one."

## Comparison

| System | Example | Good | Bad for this game |
|---|---|---|---|
| Use-based skills | Valheim, Skyrim | Natural, no menus, fits survival | Invites repetitive grinding; death penalties hurt |
| One huge passive tree | Path of Exile | Deep builds | Overwhelming; needs a combat-heavy game |
| Fixed classes and trees | World of Warcraft | Clear co-op roles | Locks players early; weak for exploration |
| Horizontal masteries | Guild Wars 2 | New abilities, no power creep | Little sense of growth early |
| Blueprints and gear | No Man's Sky, Subnautica | Rewards exploration | Little character identity |

**Recommendation:** use-based levels + small talent webs + horizontal unlocks.
It keeps survival natural, gives identity in co-op, and does not make old planets trivial.

## Detailed Rules

### Disciplines (level 1 to 30)

| Discipline | Gains XP from | Example talents |
|---|---|---|
| Wayfaring | new places, climbing, gliding | longer glide, wall rest, fall roll |
| Harvest | gathering, scanning plants | gentle harvest (plant survives), ore sense |
| Crafting | first and repeat crafts | cheaper recipes, field repair |
| Building | placed structures | longer spans, powered lights |
| Kinship | observing and helping creatures | calm call, read warnings earlier, ride small beasts |
| Piloting | flight, landings | precise landing, cheaper jumps |

- Each level with an even number gives 1 talent point in that discipline (15 points at level 30).
- Each web has about 20 talents in 3 branches. A player cannot take all of them.
- Every third talent is a new action, not a number.
- Respec is free at the ship. Death removes no XP.
- Levels belong to the character and travel between worlds.
- Recipes and ship modules come from exploration (beacons, scans), not from levels.
- No discipline is a gate for the main path. A solo player can finish every stage.

## Formulas

```
xp_total(n) = round(100 × (n - 1)^1.8)          total XP to reach level n
xp_gain     = base_xp × max(0.2, 1 - 0.1 × repeats)
```

`repeats` counts the same action on the same object type in the last 10 minutes.
Level 2 needs 100 XP. Level 10 needs about 5,200 XP. Level 30 needs about 43,000 XP.
Power limit: all talents together raise any number (damage, speed, yield) by 50% at most.

## Edge Cases

- A repeated action never gives less than 20% XP.
- In co-op, players near a shared discovery each get full XP.
- A removed or changed talent refunds its point after an update.

## Dependencies

Survival, building, creatures, ship, save system.

## Tuning Knobs

XP curve base and power, repeat penalty, level cap, point interval, power limit.

## Acceptance Criteria

1. A first talent point arrives in the first 20 minutes of Stage 2.
2. Two players with 10 hours each can have clearly different abilities.
3. Fifty identical actions in a row give less XP per action than the first.
4. Respec returns all points.
