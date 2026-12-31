# Co-op multiplayer (Stage 2)

Status: Draft by Claude, not reviewed. Augusto set the limit of 4 players. Hosting by one player is Claude's pick.

## Overview

2 to 4 players, one player hosts. A later goal is large shared worlds in the style of No Man's Sky.
That goal needs a performance proof first and is not part of any stage yet.

## Player Fantasy

"My friend calms the giant while I climb it."

## Detailed Rules

- The host is the authority for world, creatures, inventory and building.
- The world save belongs to the host. A character belongs to its player.
- Friendly damage is off by default.
- Gathered nodes are shared: first come, first served. Discovery XP is shared.
- Camp permissions: host sets who can remove pieces.
- Night ends by sleep only when all players are in beds.

## Edge Cases

- If the host leaves, the session saves and ends.
- If a guest drops on a creature, the guest returns at the last bed.
- Two players who take the same item: the host decides, the other gets a short message.

## Dependencies

Simulation separated from display, one action path (roadmap rules 2 and 3).

## Tuning Knobs

Max players, creature stress per extra player, interest radius, save interval.

## Acceptance Criteria

1. Two players see the same Orrun position within 1 m for 30 minutes.
2. A guest joins a running world in under 30 s on a normal home connection.
