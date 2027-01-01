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
| Shift | Sprint |
| Space | Jump. Hold in the air to glide, if you have a glider. In water, swim up |
| Ctrl | In water, dive |
| E | Interact: gather, repair, drink, board, leave. Hold to climb the Orrun or to hold on |
| Tab (or I) | Inventory: see items, eat, drink, make things |
| B | Build menu |
| T | Scan the creature that you look at |
| Esc | Menu |
| Ship: W A S D, Space, Ctrl | Fly, climb, descend |

Other keys: V changes the camera, H hides the key text, M changes sound and music, F5 saves, hold Backspace 10 s to return to your camp. The game also saves every 30 s and when you close it.

## Gamepad

| Button | Action |
|---|---|
| Left stick, right stick | Move, look |
| Press left stick | Sprint |
| A | Jump or glide. In water, swim up |
| B | In water, dive |
| X | Interact |
| Y | Inventory |
| D-pad down | Build menu |
| D-pad right | Scan a creature |
| Start | Menu |
| B | Descend (ship), back in menus |

No person tested the gamepad with real hardware yet.

## Build a base
1. Press **B** (D-pad down) and choose a piece. A preview shows where the piece goes.
2. Press **[** or **]** (LB, RB) to change the piece. The line shows the cost.
3. Press **E** (X) to place it. A red preview does not fit there.

- Floors and furniture go in the cell ahead. Walls go on the edge of your own cell that you face.
- Press **R** (Y) to turn. Press **PageUp** or **PageDown** (D-pad up) to change the level.
- Press **X** (D-pad left) to remove the piece in the preview. You get all materials back.
- A piece needs the ground or a supported piece. It can reach 4 cells from the ground.
- Press **B** again to stop.
- The build menu also makes the campfire, workbench, smelter and bed, and picks them up.

## Skills (2 of 6 so far)
You get experience (XP) from the things that you do. Every 2 levels give 1 talent point.

| Discipline | You get XP for |
|---|---|
| Harvest | Gathering plants and rocks |
| Wayfaring | New places, climbing the Orrun, gliding |

1. Press **Esc** (Start), then choose "Skills".
2. Choose a talent. Some talents need the talent above them.

To get your points back, go to the ship and choose "Learn again". The same action again and again gives less XP.

## Story and tasks

Three old survey beacons tell the first chapter. Each one is a stone with a tall gold light.
1. Press Esc (Start), then choose "Tasks". It shows the distance and the side of the next beacon.
2. Go to the stone and press E.

The top line on the screen always shows your next goal and what you still need. The village, the weekly goals and the counts appear on the "Tasks" page after you make the cutter.

The "Tasks" page keeps the logs that you read, and counts your landmarks and creature friends.

## Long trips

The build menu (B) has two camp items for trips.

| Item | Cost | Use |
|---|---|---|
| Tent | 12 fiber, 4 reedwood | It keeps you warm at night when you stand in it |
| Beacon | 3 ferrite, 4 reedwood, 2 glowsap | It shows a tall light. The screen shows the distance and the side of the nearest beacon |

## Ride a ridgehopper

1. Make friends with the herd: watch it, then give it 1 bulbfruit.
2. Stand next to an animal. Press E. If the comb prompt shows, comb it first.
3. Move as you do on foot. The animal is faster than you: 9 m/s, or 13 m/s with Shift. Space makes a high jump.
4. Press E to get off. The herd then grazes at that place.

A ride takes no stamina. The animal does not swim, so deep water puts you on foot.

## Wild animals

- Each of the 8 regions has its own kind of animal. The name, the body, the size, the colors and the temper come from the world seed.
- A shy animal runs from you. A calm animal does not care. A curious animal comes to look at you.
- Look at an animal and press T to scan it. Stay near it to learn it. Then give it food with E.
- The menu page "Creatures" shows how many kinds you scanned.

## Companion

1. Scan a wild animal and stay near it until you know it.
2. Give it food with E. It is now a friend.
3. Stand next to one of its herd and press E. A young one comes with you.

- The companion searches for ferrite or for bulbfruit within 120 m. A gold light shows the place.
- Press Tab to change what it searches for, or to send it home.
- You have one companion at a time.

## Weather and seasons

- Each region has its own weather: clear, rain or storm. It changes every 4 minutes. A new world starts clear.
- In rain or storm, you get thirsty more slowly.
- In a storm, you are cold. Cold makes stamina come back more slowly. Stand near a campfire or a tent.
- A season lasts 3 game days (90 minutes): calm, bloom (plants give 1 more) and dry (you get thirsty faster).

## Other worlds (the star map)

1. Repair all 3 systems of the Lark.
2. Board the Lark and climb above 2000 m.
3. Press E to open the star map.
4. Select a world.
5. Fly down and land. To go to a different world, do steps 2 to 4 again.

Stars streak past you while the game builds the new world.

Each far world has its own land: islands, high ranges, wide plains or broken land. The star map names it.

## Ship modules

1. Get ship parts. The crates of the wrecked ship hold 2. Each new garden stone gives 1.
2. Stand beside the Lark.
3. Press Tab and select "Fit" for a module.

| Module | Cost | Result |
|---|---|---|
| Boost thrusters | 6 ferrite plates, 1 ship part | The Lark flies 60 percent faster. |
| Jump coil | 2 fuel cells, 2 ship parts | A flight to another star costs nothing. |

## Weekly goals

Press Esc, then "Tasks". You see 3 goals for this week. Each goal gives a small reward when you complete it. New goals start each Thursday (UTC).

## The trade station

1. Repair the Lark and fly up.
2. Above 1200 m, the screen shows the distance to the trade station.
3. Fly to the ring with lights and press E. Near the station, E opens the trades, not the star map.
4. Select a trade.

There is one station above each world. It takes materials and gives other materials or ship parts.

## The Deepsail

A large, calm swimmer lives in deep water. Press Esc, then "Tasks", to see where it is.

1. Swim close to it and press T to scan it.
2. Stay near it for 30 seconds.
3. Bring 3 raw fish next to it and press E.

Then you do not lose air near it.

## The floating giant of Vesh

The Orrun of Vesh floats above the ground. Long tendrils hang below it.

1. Walk to a tendril.
2. Hold E to climb it.

The climb is long. Start with full stamina.

## Photo view

1. Press Esc.
2. Select "Photo view".
3. Move the camera with WASD, Space and Ctrl. Look with the mouse.
4. Press E to save a picture. The screen shows the file path.
5. Press Esc to return.

The text is hidden. In solo play the world stops.

## The Long Garden (long-term goal)

1. Fly to a world of another star.
2. Walk to the gold light near the camp.
3. Press E to read the garden stone.
4. Do the same under all 3 stars. The dead star appears on the star map.
5. Fly to Nhal and read the garden heart.

- Press Esc, then "Tasks", to see your progress.
- Nhal has low gravity, dim light, grey ground, no rain and a ring of broken pillars.

- The Atos system has Teyra and Vesh. A flight between them is free.
- 3 more stars have 2 worlds each. A flight to another star uses 1 fuel cell.
- To make a fuel cell, use a workbench: 4 glowsap and 1 fiber.
- Your pack, skills and repaired ship go with you. Each world keeps its own buildings, animals and gathered plants.
- Each world has its own size, gravity, colors, sea, region names and animals.
- Each world has its own kind of Orrun: 4, 6 or 8 legs, with its own colors, head and back garden. You climb each kind in the same way.
- In co-op, only the host opens the star map. The whole crew goes. The others arrive on the ground near the camp.
- A player who joins a host on another world loads that world first.
- A player who is not connected during a flight does not take their pack to the new world.
- A young animal that follows you stays on its own world. It is there when you return.

## The village (Greenhold)

1. Press Esc, then "Tasks", to see where the village is.
2. Walk to the orange light, about 240 m from the camp.
3. Stand next to a person and press E. They say what they need.
4. Bring it and press E again. You get their gift.

- Mara gives cooked food. Tovi gives ferrite plates. Ilo gives fuel cells. The plates and cells repair the Lark.
- Each person has 2 tasks. The village lamp keeps you warm.

## The wrecked cargo ship

1. Make a cutter first.
2. Walk to the red light, about 900 m from the camp. The "Tasks" page shows the direction.
3. Press E next to the guard machine to strike it. It takes 3 strikes.
4. Press E next to a crate to open it.

Warning: The guard hits you. Run more than 35 m from the wreck to escape.

- The 3 crates hold ferrite plates, fuel cells, food and glowsap. Each player opens each crate one time.
- The guard starts again after one game day.

## Fishing and cooking

1. Make a fishing rod in the inventory (3 reedwood, 4 fiber).
2. Stand at the water and press E.
3. Wait for "A bite!", then press E again within 2 seconds.
4. Cook at a campfire: cooked fish (1 fish) or fish stew (2 fish, 2 bulbfruit).

- A raw fish is not food. The "Eat" button in the inventory uses the best food first.
- If you are thirsty, E drinks first.

## Water

1. Swim into deep water.
2. Hold Ctrl (gamepad: B) to dive.
3. Press E next to a plant on the sea floor to gather it.
4. Press Space to swim up.

- You have 45 seconds of air. The "Air" bar shows the air that is left.

Warning: If the air bar is empty, you lose health until your head is above water.

- Kelp gives fiber. A reefbulb gives glowsap. You do not need the cutter for these plants.
- Schools of small fish swim in deep water. They are only scenery.
- The nearest deep water is about 200 m from the camp.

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
