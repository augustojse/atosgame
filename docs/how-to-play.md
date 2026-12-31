# How to run and play the Stage 1 build

For a 20 minute test with questions, see [playtest.md](playtest.md).

## Run
1. Download [Godot 4.8 for Linux](https://github.com/godotengine/godot-builds/releases/download/4.8-stable/Godot_v4.8-stable_linux.x86_64.zip).
2. Unzip the file.
3. In the repository folder, run `/path/to/Godot_v4.8-stable_linux.x86_64 --path . --import` once.
4. Run `/path/to/Godot_v4.8-stable_linux.x86_64 --path .`

To get a newer build, run `git pull`, then repeat steps 3 and 4.

## Menu
The game starts with a menu: continue, new game, host, join, settings and quit.
Press Esc (or Start) in play to pause. The pause menu also makes and builds things.
Settings: volume, look speed, reversed look, full screen.
To skip the start menu, add `-- --no-menu` to the run command.

## Controls

| Key | Action |
|---|---|
| W A S D, mouse | Move and look |
| Shift, Space | Sprint, jump |
| E | Gather, board, leave. Hold to climb a leg of the Orrun or to hold on |
| Q, F, C | Drink, eat, fill the flask |
| 1 to 6 | Craft: cutter, flask, ferrite plate, fuel cell, roast bulbfruit, glider |
| Space (hold in the air) | Glide, if you have a glider |
| X | Remove a camp object and get the materials back |
| F5 | Save. The game also saves every 30 s and when you close it |
| M | Sound and music on, music off, all off |
| Backspace (hold 10 s) | Return to your camp if you are stuck |
| F1 to F4 | Build: campfire, workbench, smelter, bed |
| R | Repair the Lark |
| T | Scan the creature that you look at |
| V, H, Esc | Camera, help, menu |
| F9 | Debug: repair the Lark at once |
| Ship: W A S D, Space, Ctrl | Fly, climb, descend |

## Gamepad

| Button | Action |
|---|---|
| Left stick, right stick | Move, look |
| A, X | Jump or glide, gather or climb |
| B, Y | Descend (ship), repair |
| LB, RB | Drink, eat |
| D-pad up, D-pad left | Fill the flask, remove a camp object |
| D-pad right | Scan a creature |
| Press left stick, press right stick | Sprint, camera |
| Back, Start | Help, menu |

No person tested the gamepad with real hardware yet.

## Build a base
1. Press **B** (D-pad down) to start build mode. A preview shows where the piece goes.
2. Press **[** or **]** (LB, RB) to choose one of 30 pieces. The line shows the cost.
3. Press **E** (X) to place it. A red preview does not fit there.

- Floors and furniture go in the cell ahead. Walls go on the edge of your own cell that you face.
- Press **R** (Y) to turn. Press **PageUp** or **PageDown** (D-pad up) to change the level.
- Press **X** (D-pad left) to remove the piece in the preview. You get all materials back.
- A piece needs the ground or a supported piece. It can reach 4 cells from the ground.
- Press **B** again to stop.

## Skills (2 of 6 so far)
You get experience (XP) from the things that you do. Every 2 levels give 1 talent point.

| Discipline | You get XP for |
|---|---|
| Harvest | Gathering plants and rocks |
| Wayfaring | New places, climbing the Orrun, gliding |

1. Press **Esc** (Start), then choose "Skills".
2. Choose a talent. Some talents need the talent above them.

To get your points back, go to the ship and choose "Learn again". The same action again and again gives less XP.

## Regions and landmarks

Teyra has 8 regions. The top line of the screen shows the name of your region. Each region has one giant landmark.

Each region has its own ground color and shape. The camp region, Lantern Reach, keeps the usual hills.

| Region | Ground |
|---|---|
| Glass Shelf | Wide, low, ice-blue shelf |
| Howling Spine | Sharp ridges that also rise from the sea |
| Mosswater | Green land that water cuts into |
| The Pale Crown | Pale land with deep hollows |
| Emberstep | Red steps |
| Thornfield | Stone pillars, on land and in the sea |
| Farlight | Gold dunes |

Each region also has its own mix of plants. For example, Glass Shelf has many spires, and The Pale Crown has many fronds.
The first one, the Old Arch, stands about 500 m from your camp. When you reach a landmark, you get Wayfaring experience.
The menu page "Creatures" shows how many landmarks you found.

## Study the creatures

There are three creatures: the ridgehopper (the yellow steppe, 75 to 150 m from your camp), the skitter (fen, at night) and the Orrun.

To find the ridgehoppers, open the menu page "Creatures". It gives the distance and the direction.

1. Look at a creature from 45 m or less. Press T.
2. Stay within 30 m for 30 seconds. Do not run.
3. Bring its food and press E. The Orrun takes food at its head.

| Creature | After you watch it | Food | After you feed it |
|---|---|---|---|
| Ridgehopper | It does not run when you walk near | 1 bulbfruit | Comb it for 4 fiber each day |
| Skitter | Your push reaches two times farther | 2 bulbfruit | Skitters do not hunt you |
| Orrun | You see its stress when you ride it | 3 glowsap | Your run and jumps do not upset it |

The menu page "Creatures" shows what you know. If you free the thorn burr, the Orrun also trusts you.

## Task for 2 players: the thorn burr

A red thorn burr grows near the tail of the Orrun. You do not need it for the ship.

1. Both players climb onto the Orrun.
2. One player stands at the glowing moss near the head. Hold E.
3. The other player stands at the burr, with a cutter. Hold E.
4. Keep E down for 15 seconds together.

Each player gets 3 skyseeds and Wayfaring experience. The burr grows again after one day.

Warning: if one player cuts alone, the Orrun starts to shake.

## Co-op for up to 4 players (early)
1. On the first computer, choose "Host co-op" in the menu.
2. On each other computer, choose "Join co-op", type the address of the host, then press "Join".

- The port is UDP 24565. Both computers must be on the same network, or the host must open the port.
- You see the other players as astronauts with a number.
- All players share the world. Only the host saves it.
- The host's save keeps the place and inventory of each player who joined. They get them back when they join again.
- If the host leaves, each other player goes back to their own game.
- Command line: add `-- --host` or `-- --join=HOST_ADDRESS`. Add `-- --new` to start a new game.

Not done yet: player names and chat.

## Tests and screenshots
- Tests: `godot --headless --path . --fixed-fps 60 -s res://tests/run_tests.gd`
- Screenshots: `xvfb-run -a godot --path . -- --shots=/tmp/shots`
- Performance report: `bash tools/bench.sh --gpu 1` (ajse-nitrok). The report goes to `production/qa/evidence/bench/`.
- 10 minute route: `bash tools/bench.sh --gpu 1 --minutes 10`
- Close every other Godot program first. The command refuses to measure while one runs.

## Not in this build
Beacons and map, swimming stamina, the Orrun neck ramp, ship fuel use, hull damage.
