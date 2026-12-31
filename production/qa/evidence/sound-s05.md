# STAGE1-S05: sound, brighter night, jump fix (cloud check)

## Changes
- Sound and music are made in code. The repository has no audio files and needs no audio licence.
- Key M: sound and music on, music off, all off. Volumes and biome sounds are in `data/audio.json`.
- Night: more moon and ambient light (`05-night.png`, `08-canyon.png`).
- Jump: the player often left the ground for single frames while walking. A jump press then did nothing. The player now stays on the ground, and a jump works for 0.15 s after an edge.
- The terrain "settled" check could be true too early. The loading cover could then close too soon.

## Commands and results
- `bash tools/ci/check.sh`: 38 tests, 0 failed, all checks passed.
- Screenshot tour with `--verbose`: 10 shots, no script errors, no leaked instances.
- Failing input: sound off (key M twice). No sound plays (test `test_the_game_plays_sounds_and_can_be_muted`).

## Not tested
- No person heard the sounds. The volume balance is a guess.
- No check on the target PC: frame rate, load time and audio output.
