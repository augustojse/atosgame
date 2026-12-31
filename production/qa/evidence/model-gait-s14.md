# STAGE1-S14: astronaut movement and start time (2026-12-31)

## Causes
- Feet slid: the stride of the pack's clips did not match 2.2 rad/m.
- Climb boots did not move: the rig hangs each boot from the root bone, not from the leg.
- The climb and glide used a jump clip that lifts the whole body.
- Start time grew with frame time, because the build needs a number of frames.

## Fix
- Walk and run are made in code with two-bone leg reach. A planted foot goes back at the walking speed.
- The boots move with the ankles. The gloves are smaller. The hands reach the glider struts.
- The world is not drawn while the loading cover is up.

## Results
| Measure | Before | After |
|---|---|---|
| Planted foot speed at 4.0 m/s (PC test, cloud test) | 1.66 m/s | under 0.25 m/s |
| Start to play, cloud machine with software drawing | 52.6 s | 7.5 to 8.9 s |

Side view: `model-gait.png` (rows: walk, run, climb, glide).
The cloud start time shows the direction only. The PC must measure the real value.
A person must judge the feel of the movement.
