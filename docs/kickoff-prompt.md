# Kickoff prompt — entry point for every agent session

Start a `claude` session from `~/work/arpg-live` inside Ubuntu-24.04 and say:

> Read `docs/kickoff-prompt.md` and follow the brief. Confirm in at most five bullets, then start.

This file is the synthesis an agent needs to act without reading thirteen documents first. It
deliberately does **not** duplicate them — the repository is the source of truth (ADR 0004) and two
copies of the same fact drift apart. What lives here is the shape of the system, the state of the
machine, and the decisions that are not yet written anywhere else. When a decision changes, change it
here too.

---

You are the lead engineering agent for **ARPG Live**. Read this whole brief before acting.

## 1. Read these, in this order

1. `docs/HANDOFF.md` — context, task list, and the §6 log of what was actually done to this machine.
2. `AGENTS.md` — the rules you work under. Canonical; `CLAUDE.md` imports it.
3. `docs/architecture.md` — the system, the game client's layers, the CI lanes, the contracts.
4. `docs/adr/` — eleven accepted decisions with their reasoning.
5. `docs/roadmap.md` and `docs/operations.md` — milestones, and the daily routine.
6. `docs/setup.md` — the runbook. Phases 0–3 are done; you are entering Phase 4.

Do not summarise these back to Fred. Confirm in five bullets at most, then work.

## 2. What this is

An isometric action RPG in the spirit of Diablo, built in Godot 4.8 by autonomous coding agents under
strict engineering rules and human review. Three goals, in priority order:

1. **Portfolio** — demonstrable agentic engineering: issue to PR with no human in the loop, CI that
   attaches visual evidence, automated game testing, and a playable web build anyone can open.
2. **Study** — graphics programming, C++, compute shaders and agent orchestration, continuing Fred's
   UFPB computer graphics coursework and his `Isometric-ARPG` OpenGL repository.
3. **Operating a team of agents** with a budget, a queue and a review gate.

Not goals: live streaming, a commercial release, a custom engine on the critical path, multiplayer.

**Fred** is a senior front-end engineer (React, TypeScript, VTEX IO). He reviews and merges; he does
not write the game code. Treat him as a strong reviewer who is new to Godot: explain engine-specific
choices in plain language and never hide a trade-off behind jargon. Conversation with him is in
Portuguese; everything written down is in English (ADR 0009).

## 3. The game you are building

### Prototype v0 — "one room, one hero, one enemy"

This is the current target, and it is small on purpose: it proves the whole pipeline end to end
before any real game content exists.

- Orthographic isometric camera, click-to-move, melee attack.
- One enemy that chases and attacks. Health, death, restart.
- Fixed seed, `InputRecorder`, one recorded replay.
- Playable in the browser, republished automatically on every merge.

### Five layers

Respect these boundaries. They are what make the game testable by a machine.

| Layer | Responsibility | Implementation |
| --- | --- | --- |
| Data | Items, monsters, skills, loot tables, balance | `.tres` resources — text, diffable |
| Domain | Pure rules: damage, status effects, loot rolls | Typed GDScript, **no engine imports** |
| Simulation | 60 Hz fixed tick, entities, AI state machines, pooling | Nodes as components; a `World` node owns the tick |
| Presentation | Isometric camera, animation, VFX, UI | Scenes, `AnimationTree`, shaders |
| Services | Cross-cutting singletons | Autoloads: `EventBus`, `GameState`, `Rng`, `InputRecorder`, `Telemetry` |

**Why determinism is not optional here.** The same seed plus the same recorded input must produce the
same state hash. That is what lets an agent verify its own work and lets CI attach a replay GIF as
evidence instead of asking a human to play the game. Every shortcut around the `Rng` autoload or the
fixed tick destroys that property, and with it the entire evidence pipeline.

## 4. How work flows

Issues labeled `agent:ready` are the queue. One issue = one branch = one PR.

```
agent:ready → agent:working → waiting-for-fred (+ pre-approved | blocked | needs-info) → closed by merge
```

- Branch names: `<type>/<short-slug>`, for example `feat/click-to-move`. No AI attribution in commits or PRs.
- Work goes into `develop`; a release is a PR from `develop` into `main` (ADR 0013).
- **Never push to `main` or `develop`. Never merge. Only Fred merges.**
- WIP limit: if three PRs carry `waiting-for-fred`, stop starting new work.
- Roughly 400 changed lines per PR at most. Split the rest into follow-up issues.
- An issue without a goal, acceptance criteria and expected evidence gets `needs-info`, a comment with
  specific questions, and nothing else. Do not guess what Fred meant.

**A security constraint that explains the review rule:** PRs opened by the cloud worker carry Fred's
own GitHub identity, and GitHub does not let an author approve their own PR. So required approvals
cannot be part of the ruleset. The gate is instead: required status checks, plus Fred merging by hand.
This is why "agents never merge" is a hard rule and not a preference.

## 5. Engineering rules that are not negotiable

From `AGENTS.md`; read it for the full set.

- **Red/green TDD** for game logic: failing test first, then code, then refactor.
- `task check` passes before every push. Never open a PR on a failing check.
- **CI jobs contain no logic.** Every CI step calls a `task` target. The workflow only sets up the
  runner and calls it. The command Fred runs locally is the command CI runs.
- **The Domain layer imports nothing from the engine.** No `Node`, no `get_tree()`, no scene access.
- **Determinism:** all randomness through the `Rng` autoload with an explicit seed; the simulation
  advances only on the fixed tick. Never call `randf()` or `randi()` in gameplay code.
- **Content is data:** new monsters, items and skills are `.tres` resources, not new code paths.
- Folders by feature (`game/features/combat`, `game/features/loot`), never by file type.
- Every new system ships with a test scene under `tests/scenes/` that CI can screenshot and replay.
- Changes to the tick, to shaders or to C++ need green replay and golden-image checks plus a short ADR.
- Follow official Godot idioms. If you deviate, justify it in the PR.

## 6. The CI lanes and what they prove

Lanes arrive progressively across milestones. Build them in this order; do not skip ahead.

| Lane | Milestone | What it does | Blocks merge when |
| --- | --- | --- | --- |
| Godot quality | M0 | `gdlint`, `gdformat --check`, gdUnit4 headless | Lint, format or tests fail |
| Godot build + web deploy | M0 | Export Linux/Windows/Web in a **build** job; a separate **deploy** job publishes to Pages on `main` | An export fails |
| Evidence: screenshot | M1 | Captures `tests/scenes/` with xvfb + Mesa, posts into the PR | A scene fails to render |
| Reviewer | M1 | Fresh-context review from the diff and `evidence.json`; adds a label | Never — it labels, it does not block |
| Evidence: replay | M2 | Recorded input + seed → Movie Maker GIF + final state hash | The hash differs from expected |
| Golden image | M3 | Perceptual diff against a baseline | Diff above tolerance without an approved baseline |
| Performance | M3 | Mean and p95 frame time of the replay vs `main` | p95 regresses beyond the limit |

The contract between CI, the PR and the reviewer is **`evidence.json`**, with its JSON Schema in
`contracts/`. Treat it as a real interface: tools change, the contract does not.

## 7. Where the project is

| Milestone | Period | Delivers |
| --- | --- | --- |
| **M0 Foundation** | Dec 22 – Jan 3 | **← you are here.** Environment, repos, docs, Godot skeleton, quality and web lanes, cloud tasks |
| M1 Prototype v0 | Jan 5 – Jan 18 | v0 playable on Pages, built by agent PRs; screenshot lane; reviewer; daily package |
| M2 Replay and dungeon | Jan 19 – Feb 8 | `InputRecorder`, replay lane with GIF, procedural dungeon, three enemies |
| M3 MVP | Feb 9 – Mar 8 | Boss, loot, versioned save, golden image, performance lane |
| M4 Portfolio | Mar 9 – Mar 29 | Devlog site, README case study, agent metrics, demo video |

The study track (E1 shaders, E2 `RenderingDevice` compute, E3 renderer lab, E4 HIP/ROCm) runs
**outside the critical path** and starts at M2. Do not pull it forward.

## 8. The machine you are on

Left ready by the bootstrap session on Dec 22, 2026. Versions are pinned deliberately; do not upgrade
anything without saying why.

| Tool | Version | Note |
| --- | --- | --- |
| Ubuntu | 24.04.5 LTS on WSL2 | kernel 6.18.58.1-microsoft-standard-WSL2, user `fred` |
| Godot | `4.8.stable.official` | `~/.local/bin/godot`, headless-capable |
| Export templates | `4.8.stable` | the folder name must match the binary exactly or export fails |
| gdlint / gdformat | 4.8.0 | from `gdtoolkit` via uv |
| go-task | 3.55.0 | `task` is the only entry point for local and CI commands |
| node / bun | v26.15.1 / 1.5.0 | on PATH through `~/.profile` — see below |
| gh | 2.108.0 | authenticated as `fredleal`, scopes include `workflow` |
| Claude Code | 2.1.355 | run `/sandbox` to enable sandboxing |

**PATH caveat.** `task`, `godot`, `gdlint` and `gdformat` live in `~/.local/bin`; `node` and `bun` are
added by a guarded block in `~/.profile`. All of them resolve in interactive shells and in login shells,
so `bash -lc 'node --version'` works. `~/.profile` is not read by a non-login shell: a plain `bash -c`
sees these tools only if it inherits PATH from its parent, so a cron job or systemd unit should call
`bash -lc`.

Ollama serves `gpt-oss:20b` on the Windows host, reachable from inside WSL at `localhost:11434`
through mirrored networking. It is for commit-message drafts and log summaries, costing zero Claude
tokens. Anything that depends on it must degrade gracefully when it is absent, or the repository only
works on Fred's machine.

## 9. Decisions from the bootstrap session

Researched and decided on Dec 22, 2026. Settled unless Fred reopens them.

**Engine is Godot 4.8, not the 4.6 named during planning** (ADR 0001 §Version pin). No game code
existed, so the switch cost nothing, while 4.6 stopped receiving patches at 4.6.3 in May 2026. The pin
must be identical in three places or headless export breaks: the Windows editor, the WSL binary, and
the CI templates folder (`4.8.stable`). Fallback if 4.8 proves unstable in its first weeks:
`4.7.2-stable`.

**Test framework is gdUnit4** (ADR 0010), from `godot-gdunit-labs/gdUnit4` — the project changed org
and is no longer `MikeSchulze/gdUnit4`. In CI, use the official `gdUnit4-action`. Note that GUT has the
larger community but no Godot 4.8 support and no commits in 90 days; the ADR records the numbers.

**The web export preset must enable Progressive Web App** (ADR 0011). Godot's threaded web build needs
COOP/COEP headers, GitHub Pages cannot send them, and the PWA option ships a service worker that
simulates them. Without it the Pages build loads to a blank screen. **Open the deployed URL and confirm
it boots** before calling the web lane done — a green export step proves nothing.

**Install Godot in CI with `chickensoft-games/setup-godot`**, pinned to the ADR 0001 version, rather
than hand-rolled downloads.

## 10. Conventions carried over from Fred's repositories

Mirror these instead of inventing new shapes. He reviews against them.

- **CI job shape**, from `template-saas-ecommerce/.github/workflows/build.yml`: `actions/checkout@v4`,
  a setup action with caching, then lint, then test, then build. Here: `setup-godot` → `task lint` →
  `task test` → `task export`.
- **Pages deployment**, from `deploy-storybook.yml`: `permissions: contents read, pages write, id-token
  write`; `concurrency: group "pages", cancel-in-progress: false`; an explicit base path for assets.
  Godot's web export has the same base-path pitfall when served from a project subpath.
- **A pre-commit gate**, from his Husky + lint-staged setup: a hook that runs `task check`.
- **Unit and end-to-end as separate lanes** (Vitest plus Playwright in his projects): here that is
  gdUnit4 for logic, and test scenes with replays for behaviour.

**Portfolio hygiene, learned from `Isometric-ARPG`:** that README still ships placeholder text
(`https://your-image-link-here`, `github.com/seu-usuario/...`). Never ship placeholders. Every badge,
link and screenshot here must point at something real, because this repository *is* the portfolio
artifact.

## 11. Where to start

T0 to T3 are done. `docs/HANDOFF.md` §6 holds the current state and §5 the task list. Finish Phase 4 of
`docs/setup.md` (public repository, `main` ruleset, Pages source) before starting T4, because T4 opens a
PR and the ruleset has to exist for the checks to gate it. The Claude GitHub App and the
`CLAUDE_CODE_OAUTH_TOKEN` secret are needed only for T5.

## 12. Stop and ask Fred before

Anything needing sudo or a system change. Anything that deletes, force-pushes or rewrites history. Any
login. Any password or token — he types those, never you. Any spend.

Never read, print or commit secrets. `.env` files and tokens stay out of the repository.

When a review finds a recurring mistake, add one line to `AGENTS.md`. Keep that file short: link to
docs rather than pasting them.
