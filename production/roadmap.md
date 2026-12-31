# Roadmap: from one planet to the galaxy

Status: current plan. All threads follow this file for the order of work.

## The goal

A 3D open world survival RPG with multiplayer, building, giant plants and creatures, and space travel.
The references are No Man's Sky (mechanics, world generation, building), Avatar: Frontiers of Pandora (plants and creatures) and A Song of Ice and Fire (lore of plants and animals).

The art style is stylized low poly with rich lighting. The camera is third person by default, with a first person option.
The game must run on Linux and Windows. The game will be sold at a later date.

## How we work now

- Keep the game small. Put playability, speed of development and frame rate first.
- Spend no extra money. Use free resources and free AI tools.
- Use only assets, tools and code with licences that permit sale.

## What is realistic

- The full vision is very large. No Man's Sky started with [a small team](https://www.gamesradar.com/uk/games/survival/light-no-fire-only-has-between-12-and-20-devs-says-lead-but-thats-ok-because-a-similar-number-worked-on-no-mans-sky-at-launch/), then got many years of updates.
- AI agents can write much of the code, the tools and the procedural generation.
- AI agents cannot judge if the game is fun. A person must play each stage.
- Models and animations of high quality are the hardest part to get. One consistent low poly style is a better target than "the best models".
- There is no release date in this file. We do not know the speed of the work until Stage 1 is complete.

## Stages

A stage starts only when the stage before it passes every proof.
"Target PC" means a mid-range gaming PC at 1080p. This target is a proposal.

| Stage | Content | Proof before the next stage |
|---|---|---|
| **1. One planet** | Exploration, survival, one giant creature, a flight to space. One player. Third person camera. | A player completes the loop from landing to space without help. The game holds 60 FPS on the target PC. One seed always gives the same planet. The player wants to play again. |
| **2. Play together** | Co-op for up to 4 players, building, save and load, the first RPG skills. | Players on two to four PCs see the same world and creature for 30 minutes without errors. A building stays after a restart. A new skill changes how the player plays. |
| **3. One star system** | Several large planets and moons with different land shapes and regions, more biomes, megaflora and megafauna, a full skill system. | A player can see a clear difference between planets. Travel between planets works with other players. The frame rate and load times stay in budget. |
| **4. The galaxy** | Travel between stars, generated star systems, long-term progression. More than 4 players only if the frame rate stays in budget. | A new star system loads from its seed. Saves keep only the changes of the player, and their size stays small. |

## Rules for Stage 1 that protect later stages

1. Generate the world from a seed.
2. Keep the game logic separate from the drawing of the game.
3. Send every player action through one path, so that a server can control it later.
4. Plan for large distances from the start. Normal position numbers lose accuracy far from the origin.
5. Keep creature, item and skill values in data files.

Note: The "Build first playable planet" work owns the engine choice and its comparison with the No Man's Sky engine. The choice must satisfy rules 1 to 4.

## Main risks

| Risk | Effect | Response |
|---|---|---|
| The scope grows before Stage 1 works | No stage is ever complete | Put new ideas in a later stage |
| Multiplayer is added late | Large parts must be written again | Follow rules 2 and 3. Test two players early in Stage 2. |
| Art and animation quality is low or mixed | The world does not feel alive | Choose one style. Test one giant creature first. Record the licence of each asset. |
| Poor frame rate on a large world | The game does not feel good | Set budgets in Stage 1 and measure them after each large change |
| Agents report success without a real test | Errors collect unseen | Run the game and keep a screenshot for each visible change |
| Ideas copy the reference games too closely | Legal and identity problems | Use the references for ideas only. Make our own names, creatures and art. |

## Decisions

| Question | Answer |
|---|---|
| Personal project or product? | A product for sale at a later date |
| How many players in one world? | 4 at most. More only after a No Man's Sky style multiplayer works without performance problems. |
| What are the specifications of the target PC? | Open. The PC `ajse-nitrok` has an i7-9750H, a GTX 1650 Mobile and 15 GB RAM (2026-12-31). |

## In progress (read this before you start work)

- 2026-12-31: the thread "Build first playable planet" owns the rest of Stage 1: saving, biome
  landforms and canyon, the Elder Belltree, night cold, glider, skitters. It edits `src/`, `data/`,
  `tests/` and `tools/bench.gd`. Scheduled runs: do not start work in these folders until this line is removed.
