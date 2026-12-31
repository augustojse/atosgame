# Art guide

Status: first version by Claude. Augusto has not reviewed it. Change it after you see the game.

The look: stylized low poly, rich light, strong silhouettes, fog and night glow (`design/gdd/game-concept.md`).

## Shape rules

1. Flat shading. Each triangle has one normal. No smooth shading and no textures.
2. Color comes from vertex colors. No image files.
3. A silhouette must be readable at 100 m. Use few large forms, not small detail.
4. Life curves and tapers. Stone and crystal are straight and pointed. Made objects (suit, ship, camp) are round and light in color.
5. Giant plants and creatures are at least 10 times the height of the player. Small plants stay below 3 m.
6. Round forms get 1.22 times their written number of sides (`LowPoly.FINE_SIDES`). Forms with 3 or 4 sides keep their shape.
7. Each giant kind has a far copy with half the triangles or fewer. It keeps the height and the colors.
8. Triangle budget for one plant mesh: small 200, giant 1500. The Elder Belltree is the only exception.

## Palette

Each region has one ground color, one giant color and one glow color. Values are the colors in the code (`Planet.color`, `FloraMeshes`).

| Region | Ground | Giant | Glow |
|---|---|---|---|
| Lantern Forest | `#338F70` green | `#573D66` bark, `#26ADA8` bells | `#8CFFD9` mint |
| Red Steppe | `#AD9E4D` gold | `#85668C` spires | `#FFC766` amber |
| Lantern Fen | `#4D5775` slate | `#8040B8` ferns | `#66FFBF` green |
| Highlands | `#8F858C` stone, `#E6EBF7` snow | `#85668C` spires | `#FF8C4D` ember |

- The player suit is orange `#EB993D`. No region uses it as a ground color. The player must be easy to find.
- Cliffs are banded red-violet rock. Sand is pale tan.
- A new color must come from this table, or the table changes in the same pull request.

## Light

- One sun with shadows. It is warm and orange near the horizon, and near white at noon.
- Night is blue-green, never black. The player, the ground and the ship stay readable without a lamp.
- At night a soft moon light comes from a low angle, and the ambient light is stronger than in a realistic night.
- A weak second light comes from the other side, so steep walls are not black.
- Glow blooms more at night than in the day.
- Soft cloud shadows move over the land by day.
- Small glow plants and ores light the ground near the player at night. A weak suit lamp lights the player.
- Contact shadows (SSAO) sit where objects meet the ground.

## Sky

- Soft clouds cover about half of the sky. They move slowly with game time.
- Clouds are white by day, rose at dusk and dark blue at night. They end when the ship leaves the air.
- Camp fires are the only warm lamps at night. Warm light on the ground means safe.

## Fog

- Fog gives distance. Near objects stay clear. Far ridges turn toward the sky color.
- Fog is thickest at the ground. It thins with height, so the land stays readable from the air (half at about 170 m).
- There is no fog in space.

## Glow

- Glow means "alive" or "useful". Glow does not decorate stone without a purpose.
- Every region has at least one common small thing that glows, so a night is never dark.
- Glow parts are small: tips, seed heads, buds, lamps. A whole object never glows.
- In mesh data, vertex alpha below 1 marks glow. Lower alpha is stronger.

## How to check a screenshot

1. Can you name the region from the ground and giant colors?
2. Can you find the player in one second?
3. Is one large silhouette in view?
4. At night, can you see the ground and at least one glow?
5. From the air, can you see the land under the ship?

Screenshots that follow this guide: `production/qa/evidence/art-02-orrun.png`, `art-05-night.png`, `art-06-climb-300m.png`.

## Not covered yet

Weather, ground detail that moves in wind (A5), and the player model (A6).
