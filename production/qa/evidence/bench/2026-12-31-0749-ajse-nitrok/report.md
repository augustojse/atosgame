# Performance report 2026-12-31T08:00:57Z

## Targets

| Measure | Target | Result | State |
|---|---|---|---|
| 95th percentile frame, slowest scene | 16.7 ms or less | 14.4 ms | met |
| Start to play | 15 s or less | 8.7 s | met |
| Frames above 50 ms | 0 | 1 (longest frame 51.3 ms) | **not met** |
| Peak game memory | 4096 MB or less | 369 MB | met |

The run measured 669 s of play. The hitch target in the plan is for a 10 minute route.

## Scenes

| Scene | Seconds | Average fps | Median ms | 95th ms | 99th ms | Worst ms | Hitches | Render CPU ms | GPU ms | Draw calls | Triangles |
|---|---|---|---|---|---|---|---|---|---|---|---|
| crash site, turning | 8 | 119.6 | 9.1 | 13.7 | 14.0 | 14.3 | 0 | 1.6 | 6.5 | 423 | 512075 |
| near the Orrun, turning | 8 | 120.9 | 7.7 | 13.6 | 14.0 | 19.2 | 0 | 1.6 | 6.1 | 376 | 379625 |
| walking forward | 8 | 118.4 | 8.6 | 13.8 | 15.9 | 24.0 | 0 | 1.6 | 6.2 | 376 | 385454 |
| long run from the crash site | 600 | 108.1 | 9.8 | 14.4 | 15.9 | 51.3 | 1 | 1.4 | 7.1 | 421 | 538210 |
| flight from ground to space | 45 | 169.8 | 5.9 | 10.2 | 12.3 | 31.7 | 0 | 0.8 | 4.2 | 80 | 30425 |

- Peak video memory: 332 MB.
- A jump to a new area takes 1.6 s to build.

## Conditions

| Item | Value |
|---|---|
| date | 2026-12-31T08:00:57Z |
| commit | aa9ac68 |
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
| ram available before mb | 5174 |
| shader cache before | yes |
| load average start | 0.37 0.28 0.69 1/1616 2023481 |
| load average end | 1.41 1.30 1.10 1/1499 2024659 |

## Fixed screenshots

| Shot | Chunks | Draw calls | Triangles | Video MB |
|---|---|---|---|---|
| 01-crash-site | 321 | 443 | 624480 | 215 |
| 02-orrun | 315 | 447 | 364285 | 223 |
| 03-on-the-orrun | 318 | 429 | 441764 | 225 |
| 04-fen | 312 | 438 | 527987 | 234 |
| 04-steppe | 327 | 448 | 396134 | 234 |
| 05-night | 321 | 308 | 359659 | 234 |
| 08-canyon | 336 | 248 | 243177 | 270 |
| 09-elder-belltree | 327 | 318 | 523639 | 277 |
| 06-climb-300m | 231 | 276 | 457313 | 277 |
| 07-orbit-2000m | 78 | 129 | 90157 | 276 |
