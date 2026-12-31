# Building and camp (Stage 2 and later)

Status: Draft by Claude, not reviewed. Stage 1 has only the camp in `survival-and-crafting.md`.

## Overview

Modular building that snaps to a grid, then power, farming and bases on many worlds.

## Player Fantasy

"This is our place, and we can see it from far away."

## Detailed Rules

- Pieces snap on a 2 m grid aligned to the local ground; free rotation in 15° steps.
- Simple support rule: a piece needs ground or a supported neighbor. Span limit: 4 pieces from support.
- Removal returns all materials.
- Tiers: reedwood, stone, alloy. Each tier adds span and weather protection.
- Stage 3 adds power (wind, sun, sap), lights, storage links, farm plots and a landing pad.
- Building on a calm large creature is a later experiment, not a promise.

## Formulas

`max_span = 4 + material_bonus + talent_bonus` (material 0/1/2, talent 0/1).

## Edge Cases

- Placement is refused on creature routes and inside another player's protected camp.
- If support is removed, the game warns first, then turns unsupported pieces into pickups.

## Dependencies

Crafting, save system, world generation, multiplayer permissions.

## Tuning Knobs

Grid size, span limit, piece budget per base (start: 2,000), rotation step.

## Acceptance Criteria

1. A new player builds a closed 4 × 4 m hut in under 3 minutes.
2. A base survives a restart with every piece in place.
