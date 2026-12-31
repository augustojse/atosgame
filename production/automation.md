# How the AI work runs

## Scheduled tasks (America/Toronto)

| Task | When | What it does |
|---|---|---|
| Daily update | 8:47 AM | Reports what changed, what is next, what needs Augusto |
| Roadmap work run | 1:23 AM and 1:23 PM | Starts at most one thread for the next roadmap item |
| Weekly research check | Monday 3:39 AM | Updates `docs/research/ai-game-dev.md` |

The tasks fire into the thread "Set up autonomous daily workflow". To change or
stop one, ask in that thread.

## Rules for each work thread

1. Read `production/roadmap.md`. Work on one item of the current stage.
2. Do not edit files that another open thread or PR edits.
3. Build on the newest unmerged branch that you depend on, and name it in the PR.
4. Done means: `bash tools/ci/check.sh` passes, the `verify` skill is complete,
   and a PR is open that names the roadmap proof it moves forward.
5. Never report success without output from a real run.

## Limits (defaults, not decisions of Augusto)

- No merging of pull requests.
- Cloud only. No installs on the PC.
- No spending and no Higgsfield credits.
- Only assets with a licence that permits sale, recorded in `assets/LICENSES.md`.
- At most 3 work threads at a time. No new work while more than 6 PRs wait.
