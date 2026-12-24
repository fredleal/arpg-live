# AGENTS.md

Rules for every coding agent working in this repository (Claude Code, Codex or any other).
Read `docs/HANDOFF.md` for context and `docs/architecture.md` before larger changes.

## Language

- Everything committed or published is in **English**: code, comments, commit messages, issues,
  PR titles and descriptions, docs. Conversation with Fred may be in Portuguese or English.

## Workflow

- One issue = one branch = one PR. Branch name: `<type>/<short-slug>`, where type is
  `feat`, `fix`, `hotfix`, `refactor`, `docs`, `test`, `chore`, `style` or `perf`.
- Commit and PR titles: `<type>: <description>`, one logical change per commit. Put `Closes #<number>` in the PR body and
  in a commit body: GitHub closes the issue when the commit reaches `main`.
- No AI attribution in commits, PRs or issues: no `Co-Authored-By` trailer, no "Generated with" footer.
- Branch from `develop` and open PRs into `develop`. A release is a PR from `develop` into `main`. Only a
  `hotfix/` branch starts from `main`; it is merged into `main` and then back into `develop`.
- Never push to `main` or `develop`. Never merge a PR. Only Fred merges.
- Respect the WIP limit: if 3 PRs are labeled `waiting-for-fred`, do not start new work.
- Confirm scope before implementing: state what you will build, the blockers and the options. In an
  unattended run, use `needs-info` instead of guessing.
- Keep PRs small: about 400 changed lines at most. Split larger work into follow-up issues.
- Fill in the PR template completely, including "What this does and what could go wrong"
  in plain language and the evidence checklist.
- If an issue is missing acceptance criteria or expected evidence, label it `needs-info`,
  comment with specific questions and stop.

## Engineering rules

- **Red/green TDD** for game logic: write a failing test, make it pass, refactor.
- Run `task check` before every push. Do not open a PR with a failing check.
- **CI jobs contain no logic.** Every CI step calls a `task` target; the workflow YAML only sets up the
  runner and calls it. If a step needs new logic, it becomes a `task` target first. This keeps the
  command that runs locally identical to the one that runs in CI, and keeps the CI provider swappable.
- Follow the official Godot documentation idioms. If you deviate, justify it in the PR.
- Determinism: all randomness goes through the `Rng` autoload with a seed; simulation advances only
  on the fixed tick. Never call `randf()`/`randi()` directly in gameplay code.
- Content is data: new monsters, items and skills are `.tres` resources, not new code.
- **The Domain layer imports nothing from the engine.** Pure rules (damage, status effects, loot
  rolls) take data in and return data out: no `Node`, no `get_tree()`, no scene access. This is what
  lets the rules be tested headless in milliseconds, and it is the only layer that would survive an
  engine change.
- Folders by feature (`game/features/combat`, `game/features/loot`), not by file type.
- Every new system ships with a test scene in `tests/scenes/` that CI can screenshot and replay.
- Every scene must work in wide and upright screens, and gameplay reads commands, never a specific device (mouse,
  touch or gamepad).
- Small units, greppable names, no clever abstractions without a reason written down.
- Changes to the simulation tick, shaders or C++ need green replay and golden-image checks and a
  short ADR in `docs/adr/`.

## Safety

- Never read, print or commit secrets. `.env` files and tokens stay out of the repository.
- Never run destructive commands (`rm -rf` outside the working tree, `git push --force`,
  `git reset --hard` on shared branches).
- Do not install system packages or change machine settings without asking.
- Do not access anything outside this repository and its tooling.

## Learning loop

- When a review finds a recurring mistake, add a one-line rule here or in `CLAUDE.md`.
- Keep this file short. Link to docs instead of pasting them.

## Commands

| Task | Command |
| --- | --- |
| All local checks | `task check` |
| Lint GDScript | `gdlint game/` |
| Format check | `gdformat --check game/` |
| Headless export (web) | `task export:web` |
| Run tests | `task test` |
| Play the web build locally | `task preview:web` |
| Check that the web build boots | `task test:web` (once before: `task setup:browser`) |
