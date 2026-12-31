# AI coding practices for this game

Last checked: 2026-12-31.

## What we apply

| Practice | Where | Source |
|---|---|---|
| One command runs all checks, the same in CI and for agents | `tools/ci/check.sh` | [claude.dev, 2026-12-16](https://claude.dev/blog/rethinking-claude-code-best-practices/) |
| A `verify` skill that runs the real program and shows output | `.claude/skills/verify/` | same |
| CLAUDE.md states what done means and what is off limits, with reasons | `CLAUDE.md` | same |
| At most 3 parallel threads, never two on the same files | `production/automation.md` | same |
| One feature per session, commit, then test as a user would | `production/automation.md` | [Anthropic engineering](https://anthropic.com/engineering/effective-harnesses-for-long-running-agents) |

## What the repository already has

It is the Claude Code Game Studios template (MIT): 49 agents and about 78 skills.
We do not need more agents now. More agents cost more usage.

## Third-party candidates

I read the project pages only, not the code. **Nothing is installed.**
Read the code and pin a commit before any install.

| Project | Licence | Note | Verdict |
|---|---|---|---|
| [gdUnit4](https://github.com/godot-gdunit-labs/gdUnit4) | MIT | Godot test framework. Lists Godot 4.7 support. | Use if the engine is Godot |
| [godot-mcp](https://github.com/Coding-Solo/godot-mcp) | MIT | 6.3k stars. Runs and edits a local Godot. Many open issues. | Not needed in the cloud; the Godot command line is enough |
| [ziva-sh/godot-skills](https://github.com/ziva-sh/godot-skills) | MIT | Six skills. No stars. Promotes a paid product. | Read for API pitfalls only |
| [MindsMaster/godot-claude-code-skills](https://github.com/MindsMaster/godot-claude-code-skills) | MIT | 16 skills, tested against Godot in CI. 1 star. | Review later if we use Godot |
| [godot-kit](https://github.com/someamount2190/godot-kit) | MIT | Run, screenshot, inspect loop. No stars. Runs Python and GDScript. | Idea only |

## Limits of AI work

- An agent cannot judge if the game is fun. A person must play.
- A cloud machine cannot measure frame rate on the target PC.
