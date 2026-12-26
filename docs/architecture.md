# Architecture

The agent works during Fred's work hours and Fred decides in his free time. Fred touches the
system at two points only: the issues he prepares and the merges he approves.

## System overview

```
 Fred ──writes issues──▶ GitHub Issues/Project ──label agent:ready──▶ Claude Code cloud task
  ▲                                                                   (issue worker)
  │                                                                        │ opens PR into `night`
  │ daily package ("Agent diary" issue)                                    ▼
  │                                              GitHub Actions: lanes ─▶ evidence ─▶ reviewer agent
  │                                                                        │ CI merges into `night`
  └──── Fred reviews `night` and merges into `develop`, then `main` ◀──────┘
                                         │
                                         ▼
                 staging on Vercel (`develop`) and GitHub Pages (`main`)

 Local PC (lab): Claude Code in WSL2 · Godot editor + MCP (godot-ai) · Ollama (gpt-oss-20b)
                 · Discord channel into a running local session · GPU checks
```

## Components

| Component | Role | Runs on |
| --- | --- | --- |
| GitHub Issues + Project | Work queue and state (labels) | GitHub |
| Issue worker | Implements one `agent:ready` issue, runs `task check`, opens a PR | Claude Code cloud scheduled task (GitHub trigger) |
| Daily package | Summarizes PRs, blockers, questions and usage; posts to the "Agent diary" issue | Claude Code cloud scheduled task (weekdays 18:00) |
| CI lanes | Lint, tests, exports, screenshots, replays, performance | GitHub Actions |
| Reviewer | Fresh-context review against the checklist; adds `pre-approved` or requests changes. A release has its own (ADR 0021) | `anthropics/claude-code-action` in GitHub Actions |
| Local lab | Interactive work, Godot editor via MCP, GPU-only checks, local model scripts | Fred's PC, WSL2 |
| Discord channel | Talk to a running local Claude Code session from the phone (bot DMs) | Official Claude Code channel plugin |
| Discord notifications | Not built yet: daily package and CI alerts in the `ARPG Live` server (`#agent-diary`, `#ci-alerts`) | Discord webhooks called from GitHub Actions |
| Local model | Commit-message drafts and log summaries (zero Claude tokens); no hook or script of the repository calls it | Ollama on Windows, `gpt-oss:20b` |

## Game client (Godot 4.8)

The game is data-driven, runs on a fixed tick and is deterministic. That lets an agent verify its own
work: the same seed and the same recorded input produce the same state hash, with a GIF for Fred.

| Layer | Responsibility | Implementation |
| --- | --- | --- |
| Data | Items, monsters, skills, loot, balance | `Resource` files (`.tres`), text |
| Simulation | Rules and state: actors, damage, enemy decisions, loot rolls; advances by a 60 Hz tick | `game/sim/`: plain typed classes, no engine (ADR 0015) |
| Bridge | Sends commands in, passes state and events out | The `World` node: one step per physics frame, fewer or more when paused or at another speed (ADR 0018) |
| Presentation | Orthographic isometric camera, animation, VFX, sound, UI | Scenes; bodies move in code (`BodyPose`); no shaders of its own yet |
| Services | The player's save, recordings, the log of a run | `game/core/`, autoloads only when needed |

Presentation can be replaced without touching a rule, and the simulation can be rewritten in another language
and checked against the same recordings.

### Prototype v0: "one room, one hero, one enemy"

- Orthographic isometric camera, click-to-move, melee attack.
- One enemy that chases and attacks; health, death and restart.
- Fixed seed, `Recording`, one recorded replay.
- Playable in the browser, published automatically.

v0 was small on purpose: it proved the whole flow (issue → agent → PR → CI → package → merge → deploy). The game
now starts in a dungeon (`README.md`).

## CI lanes

| Lane | Milestone | Tools | Blocks merge when |
| --- | --- | --- | --- |
| Godot quality | M0 | `task quality:*`: gdtoolkit (`gdlint`, `gdformat --check`), gdUnit4 headless (ADR 0010), simulations | Lint, format, tests or simulations fail |
| Godot build + web deploy | M0 | `task export` (Linux, Windows, Web) in a **build** job; **deploy** publishes `main` to Pages, **staging** publishes `develop` (ADR 0011, 0013) | An export fails |
| Evidence: screenshot | M1 | `task test:web` opens `game/tests/scenes/` of the web build in Chromium; pictures and changed scenes in a PR comment | A scene fails to show or prints an error (changed pictures do not block) |
| Reviewer | M1 | claude-code-action, fresh context: the PR description, the diff and `task map` | Asks for changes, or did not run (ADR 0007) |
| Evidence: replay | M2 | `task replay:gif` plays recordings in the web build → GIF, final state hash | Hash differs from expected |
| Metrics | M3 | `task metrics:compare`: size, drawing, code, start time and time per tick of a PR and its base | Never |
| Golden image | M3 | `task golden` pictures eight test scenes and compares them with the approved pictures ([golden.md](golden.md)) | A pixel of a half-size picture differs from the approved one (pull requests) |
| Performance | M3, not built (#226) | A limit on the time per tick (the numbers are already in the Metrics lane) and a check of the frame time | It regresses beyond the limit |

Two invariants keep the lanes portable, and both also make them simpler:

- **No logic in CI.** Every step calls a `task` target. The workflow sets up the runner, installs
  Godot with `chickensoft-games/setup-godot`, and calls `task`. Nothing else. The command that runs
  on Fred's machine is the same command that runs in CI, so "passes locally, fails in CI" stops being
  a category of bug, and the CI provider stays replaceable.
- **Build never knows about deploy.** A build job produces an artifact and uploads it; a deploy job
  consumes it. Moving off GitHub Pages later changes the deploy job and nothing else.

## Contracts

| Contract | Direction | Format |
| --- | --- | --- |
| CI evidence | CI → PR | The preview comment: link, screenshots, changed scenes, numbers |
| Daily package | Agent → Fred | Markdown (`docs/agent-prompts/daily-package.md`) |
| Agent task | Fred → agent | Issue form `.github/ISSUE_TEMPLATE/agent-task.yml` |

## Security

- The cloud issue worker never pushes to `main`, `develop` or `night`, only to `<type>/<slug>` or `claude/` branches; rulesets on `main` and `develop` require a PR and green checks.
- PRs created in the cloud carry Fred's GitHub identity, so required approvals cannot be used (an author cannot approve their own PR). The rule is: required checks + Fred merges. Agents never merge; into `night`, CI does (ADR 0026).
- Local sessions run in WSL2 under a dedicated user, with `.claude/settings.json` allow/deny rules. No `--dangerously-skip-permissions`.
- Secrets live in GitHub environments and the local password manager, never in the repository.
