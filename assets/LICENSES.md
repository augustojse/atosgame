# Asset licences

Add one line for each art, audio or font file. `tools/ci/check.sh` fails without it.

Format: - `assets/path/file.glb`: source URL, author, licence

Rules:

- The licence must permit use in a game that is sold.
- This repository is public, so the licence must also permit redistribution of the
  file itself. CC0 does. Mixamo and Sonniss do not: do not commit their raw files.
