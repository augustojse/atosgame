# Co-op test (B1), 2026-12-31

All peers ran on one cloud computer. No test used 2 real computers or a real network.

## 4 players (`tests/integration/coop_test.gd`)
- All 4 see all 4 positions, facing and glider state.
- A fifth computer cannot join.
- A player who leaves disappears for the others.
- When the host leaves, the others are told and play alone.

## Network, after 400 harvested items
| Measure | Value |
|---|---|
| Host upload, 3 clients | about 115 KiB/s (0.9 Mbit/s) |
| Upload of one client | 1.5 KiB/s |
| Full world state | 15 KiB, every 0.5 s and after each action |
| Motion state | 584 B, about 20 times a second |

The full state is most of the host upload, and it grows with harvested items and buildings.
To send only changes is the next step before play over the internet.

## 2 real game windows
The host saw the other player at 2.5 m (`coop-host-view.png`). The host then left, and the
client went back to its own game. No script errors.
