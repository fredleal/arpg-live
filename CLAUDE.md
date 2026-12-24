@AGENTS.md

## Claude Code specifics

- Start every new session by reading `docs/HANDOFF.md` §4 (current state). Cloud issue workers skip it: their
  issue, `AGENTS.md` and `task map` are enough.
- Use plan mode before any change touching more than 3 files.
- Prefer subagents for broad exploration so the main context stays small.
- Large logs (CI output, Godot errors): summarize first, then act on the summary.
- When you finish a task, append a dated entry to `docs/HANDOFF.md` §6. Cloud issue workers skip this: several
  run at once and would conflict, so their PR is the log entry.
- Permissions live in `.claude/settings.json`. Do not run with `--dangerously-skip-permissions`.
