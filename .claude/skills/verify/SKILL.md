---
name: verify
description: "Proves a change works before a commit or PR: runs the required checks, runs the game, keeps a screenshot. Use after any change to code, assets or CI."
---

# Verify

A parse check is not a run, and unit tests can pass while the feature is broken.

1. Run `bash tools/ci/check.sh`. Fix every `FAIL` line. Do not delete or weaken a test.
2. If the change is visible to a player, run the game and exercise that change.
   Procedure per engine: `.claude/docs/run-and-observe.md`. In the cloud there is
   no display: use a virtual one (`xvfb-run`) or the headless browser.
3. Keep a screenshot in `production/qa/evidence/` and look at it yourself.
4. Try one thing that must fail (bad input, edge of the world, second player leaving).
5. In the PR, list the commands you ran, their result, the screenshot path, and
   what you did not test. Frame rate from a cloud machine says nothing about the
   target PC: say so.
