# Megaflora and megafauna

Status: Draft by Claude, not reviewed. All names are original.

## Overview

Each world has an ecology. Giants shape the land, and smaller life depends on the giants.

## Player Fantasy

"Nothing here was made for me, and all of it makes sense."

## Detailed Rules

### Size tiers

| Tier | Size | AI detail | Example |
|---|---|---|---|
| Small | under 1 m | flocking, ambient | glimmer mites |
| Medium | 1-4 m | needs, herd, flee and hunt | skitter, ridgehopper |
| Large | 4-15 m | territory, warnings, can be befriended | thornback |
| Colossus | over 30 m | scripted route plus reactions; a walking place | Orrun |

### Teyra species (Stage 1)

| Name | Kind | Role | Behavior |
|---|---|---|---|
| Orrun | colossus | carries the skyseed garden | see `orrun-colossus.md` |
| Skitter | medium | night scavenger | packs, fears fire |
| Ridgehopper | medium | grazer on the steppe | herds, flees |
| Veil moth | small/medium | pollinates bell trees | follows light |
| Belltree | megaflora | 60-120 m forest canopy | bells close at night, open to wind |
| Lantern fern | flora | fen light, glowsap | glows, dims when touched |
| Drift pod | flora | floating seed cloud | slow lift for the glider |
| Bulbfruit vine | flora | food | regrows |

### Later worlds (Stage 3 seeds)

| World type | Megaflora | Colossus |
|---|---|---|
| Ocean world | kelp towers | a floating reef ray that surfaces |
| Desert world | stone cacti with inner water | a burrowing sand whale |
| Low-gravity world | kilometer vines | sky jellies that carry ruins |
| Frozen world | heat-root groves | a slow furnace beast that others shelter beside |

### Rules for lifelike life

- Every creature has at least: eat, drink or rest, react to threat, react to the player.
- Every large creature warns before it attacks.
- Animation is procedural first: foot placement, spine bend, head look, secondary motion. Keyframes set the style.
- Plants react: sway in wind, bend or close near the player, glow at night.
- Ecology has visible links, for example: moths gather at bell trees, ridgehoppers flee before the Orrun arrives.

### Procedural variation (Stage 3)

Species come from hand-made body plans (biped, quadruped, hexapod, flyer, swimmer) with changed
proportions, parts, colors and behavior values. Colossi stay hand-designed. This avoids random-looking animals.

## Edge Cases

- A creature far from all players updates only its position by time.
- A creature never spawns in view or inside a player camp.
- Harvest never removes a species from a world.

## Dependencies

World generation, animation, navigation, Kinship talents.

## Tuning Knobs

Population per area, active AI radius, aggression, warning time, respawn time.

## Acceptance Criteria

1. A player can watch any species for 2 minutes and see two different activities.
2. Large creatures give a visible and audible warning before an attack.
3. The creature budget keeps the frame rate target in the densest forest.
