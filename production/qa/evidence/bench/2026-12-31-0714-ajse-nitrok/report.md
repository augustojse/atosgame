# Performance report 2026-12-31T07:25:39Z

## Targets

| Measure | Target | Result | State |
|---|---|---|---|
| 95th percentile frame, slowest scene | 16.7 ms or less | 14.4 ms | met |
| Start to play | 15 s or less | 8.6 s | met |
| Frames above 50 ms | 0 | 3 (longest frame 59.3 ms) | **not met** |
| Peak game memory | 4096 MB or less | 369 MB | met |

The run measured 669 s of play. The hitch target in the plan is for a 10 minute route.

## Scenes

| Scene | Seconds | Average fps | Median ms | 95th ms | 99th ms | Worst ms | Hitches | Render CPU ms | GPU ms | Draw calls | Triangles |
|---|---|---|---|---|---|---|---|---|---|---|---|
| crash site, turning | 8 | 113.7 | 9.4 | 13.5 | 13.6 | 14.2 | 0 | 1.3 | 6.5 | 456 | 457504 |
| near the Orrun, turning | 8 | 119.5 | 8.8 | 12.9 | 13.4 | 15.4 | 0 | 1.3 | 6.2 | 375 | 380786 |
| walking forward | 8 | 118.7 | 9.2 | 13.2 | 13.9 | 18.5 | 0 | 1.3 | 6.4 | 374 | 384336 |
| long run from the crash site | 600 | 105.3 | 10.0 | 14.4 | 15.4 | 59.3 | 3 | 1.3 | 7.3 | 383 | 480944 |
| flight from ground to space | 45 | 168.8 | 5.7 | 10.2 | 11.7 | 18.9 | 0 | 0.8 | 4.3 | 80 | 30425 |

- Peak video memory: 333 MB.
- A jump to a new area takes 1.6 s to build.

## Conditions

| Item | Value |
|---|---|
| date | 2026-12-31T07:25:39Z |
| commit | 6b8bcc7 |
| gpu | NVIDIA GeForce GTX 1650 (NVK TU117) |
| cpu | Intel(R) Core(TM) i7-9750H CPU @ 2.60GHz |
| ram total mb | 15825 |
| system | Ubuntu 26.10 26.10 |
| godot | 4.8-stable (official) |
| resolution | 1920x1080 |
| power profile | power-saver |
| mains power | yes |
| cpu governor | powersave |
| cpu busy before percent | 0 |
| ram available before mb | 5098 |
| shader cache before | yes |
| load average start | 1.36 1.96 2.56 1/1624 2022416 |
| load average end | 1.57 1.57 1.99 2/1594 2022637 |

## Fixed screenshots

| Shot | Chunks | Draw calls | Triangles | Video MB |
|---|---|---|---|---|
| 01-crash-site | 321 | 443 | 624480 | 215 |
| 02-orrun | 315 | 448 | 364404 | 223 |
| 03-on-the-orrun | 318 | 429 | 441764 | 225 |
| 04-fen | 312 | 438 | 527987 | 234 |
| 04-steppe | 327 | 448 | 396134 | 234 |
| 05-night | 321 | 308 | 359659 | 234 |
| 08-canyon | 336 | 249 | 244525 | 270 |
| 09-elder-belltree | 327 | 318 | 523639 | 277 |
| 06-climb-300m | 231 | 276 | 457313 | 276 |
| 07-orbit-2000m | 78 | 129 | 90157 | 276 |
