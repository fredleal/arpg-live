# Architecture

The agent works during Fred's work hours and Fred decides in his free time. Fred touches the
system at two points only: the issues he prepares and the merges he approves.

## System overview

```
 Fred ──writes issues──▶ GitHub Issues/Project ──label agent:ready──▶ Claude Code cloud task
  ▲                                                                   (issue worker)
  │                                                                        │ opens PR
  │ daily package ("Agent diary" issue + Discord #agent-diary)                 ▼
  │                                                   GitHub Actions: lanes ─▶ evidence ─▶ reviewer agent
  │                                                                        │
  └──────────────────────── Fred reviews and merges ◀──────────────────────┘
                                         │
                                         ▼
                              GitHub Pages (playable web build)

 Local PC (lab): Claude Code in WSL2 · Godot editor + MCP (godot-ai) · Ollama (gpt-oss-20b)
                 · Discord channel into a running local session · GPU checks
```

## Components

| Component | Role | Runs on |
| --- | --- | --- |
| GitHub Issues + Project | Work queue and state (labels) | GitHub |
| Issue worker | Implements one `agent:ready` issue, runs `task check`, opens a PR | Claude Code cloud scheduled task (GitHub trigger) |
| Daily package | Summarizes PRs, blockers, questions and usage; posts to the "Agent diary" issue; a workflow forwards it to Discord | Claude Code cloud scheduled task (weekdays 18:00) |
| CI lanes | Lint, tests, exports, screenshots, replays, performance | GitHub Actions |
| Reviewer | Fresh-context review against the checklist; adds `pre-approved` or requests changes. A release has its own (ADR 0021) | `anthropics/claude-code-action` in GitHub Actions |
| Local lab | Interactive work, Godot editor via MCP, GPU-only checks, local model scripts | Fred's PC, WSL2 |
| Discord channel | Talk to a running local Claude Code session from the phone (bot DMs) | Official Claude Code channel plugin |
| Discord notifications | Daily package and CI alerts in the `ARPG Live` server (`#agent-diary`, `#ci-alerts`) | Discord webhooks called from GitHub Actions |
| Local model | Commit-message drafts, log summaries in git hooks and scripts (zero Claude tokens) | Ollama on Windows, `gpt-oss:20b` |

## Game client (Godot 4.8)

The game is data-driven, runs on a fixed tick and is deterministic. That lets an agent verify its own
work: the same seed and the same recorded input produce the same state hash, with a video for Fred.

| Layer | Responsibility | Implementation |
| --- | --- | --- |
| Data | Items, monsters, skills, loot, balance | `Resource` files (`.tres`), text |
| Simulation | Rules and state: actors, damage, enemy decisions, loot rolls; advances by a 60 Hz tick | `game/sim/`: plain typed classes, no engine (ADR 0015) |
| Bridge | Sends commands in, passes state and events out | The `World` node: one step per physics frame, fewer or more when paused or at another speed (ADR 0018) |
| Presentation | Orthographic isometric camera, animation, VFX, UI | Scenes, `AnimationTree`, shaders |
| Services | Saving files, sound, `Telemetry` | `game/core/`, autoloads only when needed |

Presentation can be replaced without touching a rule, and the simulation can be rewritten in another language
and checked against the same recordings.

### Prototype v0: "one room, one hero, one enemy"

- Orthographic isometric camera, click-to-move, melee attack.
- One enemy that chases and attacks; health, death and restart.
- Fixed seed, `InputRecorder`, one recorded replay.
- Playable in the browser, published automatically on every merge.

v0 is small on purpose: it proves the whole flow (issue → agent → PR → CI → package → merge → deploy).

## CI lanes

| Lane | Milestone | Tools | Blocks merge when |
| --- | --- | --- | --- |
| Godot quality | M0 | gdtoolkit (`gdlint`, `gdformat --check`); gdUnit4 headless via `godot-gdunit-labs/gdUnit4-action` (ADR 0010) | Lint, format or tests fail |
| Godot build + web deploy | M0 | `godot --headless --export-release` (Linux, Windows, Web) in a **build** job; a separate **deploy** job publishes to Pages on `main`; a **staging** job publishes `develop` (ADR 0013) (ADR 0011) | An export fails |
| Evidence: screenshot | M1 | Capture `tests/scenes/` with xvfb + Mesa (Compatibility renderer); post in PR comment | A scene fails to render or prints an error |
| Reviewer | M1 | claude-code-action, fresh context, receives only the diff and `evidence.json` | Asks for changes, or did not run (ADR 0007) |
| Evidence: replay | M2 | Recorded input + seed, Movie Maker mode → GIF, final state hash | Hash differs from expected |
| Golden image | M3 | Perceptual diff against baseline | Diff above tolerance without an approved baseline |
| Performance | M3 | Mean and p95 frame time of the replay vs `main` | p95 regresses beyond the limit |

Reusable lanes live in `ci-workflows`. `template-saas-ecommerce` is the pilot for the web lane
(Playwright, Storybook snapshots) and receives the same improvements.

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
| CI evidence | CI → PR and reviewer | `evidence.json` (JSON Schema in `contracts/`) |
| Daily package | Agent → Fred | Markdown generated from JSON |
| Agent task | Fred → agent | Issue form `.github/ISSUE_TEMPLATE/agent-task.yml` |

## Security

- The cloud issue worker never pushes to `main` or `develop`, only to `<type>/<slug>` or `claude/` branches; rulesets on both require a PR and green checks.
- PRs created in the cloud carry Fred's GitHub identity, so required approvals cannot be used (an author cannot approve their own PR). The rule is: required checks + Fred merges. Agents never merge.
- Local sessions run in WSL2 under a dedicated user, with `.claude/settings.json` allow/deny rules. No `--dangerously-skip-permissions`.
- Secrets live in GitHub environments and the local password manager, never in the repository.
