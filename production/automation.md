# How the AI work runs

## Scheduled tasks (America/Toronto)

| Task | When | What it does |
|---|---|---|
| Daily update | 8:47 AM | Reports what changed, what is next, what needs Augusto |
| Roadmap work run | 1:23 and 7:23, AM and PM | Starts at most one thread for the next item of `production/rival-plan.md` |
| Weekly research check | Monday 3:39 AM | Updates `docs/research/ai-game-dev.md` |

The tasks fire into the thread "Set up autonomous daily workflow". To change or
stop one, ask in that thread.

## Rules for each work thread

1. Take work from `production/rival-plan.md`: the first item that is not done, that
   no open thread owns, and whose stage is open in `production/roadmap.md`. Mark it
   done in the same PR, with the proof. One item is one thread.
   Items A1 to A10 wait until the "Build first playable planet" thread releases `src/`.
2. Do not edit files that another open thread or PR edits.
3. Build on the newest unmerged branch that you depend on, and name it in the PR.
4. Done means: `bash tools/ci/check.sh` passes, the `verify` skill is complete,
   and a PR is open that names the plan item or roadmap proof it moves forward.
5. Never report success without output from a real run.
6. Merge your own PR when it is done. First merge `main` into your branch. Merge
   only when "Required checks" passes on the current head.

## Limits

From Augusto (2026-12-31):

- A thread may merge its own pull requests.
- Installs on `ajse-nitrok` are allowed.
- No extra money. Free resources and free AI tools only.
- The game will be sold later. For now: small scope, playable, fast.
- Third person camera by default, with a first person option.
- At most 4 players until a larger design runs without performance problems.

Claude's own defaults:

- No Higgsfield or other paid credits, also not credits that already exist.
- Only assets with a licence that permits sale, recorded in `assets/LICENSES.md`.
- At most 3 work threads at a time. No new work while more than 6 PRs are open.
