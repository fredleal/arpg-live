# AGENTS.md

Rules for every coding agent working in this repository (Claude Code, Codex or any other).
Read `docs/architecture.md` before larger changes. `docs/HANDOFF.md` has the history; read it only when you need it.

## Language

- Everything committed or published is in **English**: code, comments, commit messages, issues,
  PR titles and descriptions, docs. Conversation with Fred may be in Portuguese or English.

## Workflow

- One issue = one branch = one PR. Branch name: `<type>/<short-slug>`, where type is
  `feat`, `fix`, `hotfix`, `refactor`, `docs`, `test`, `chore`, `style` or `perf`.
- Commit and PR titles: `<type>: <description>`, one logical change per commit. Put `Closes #<number>` in the PR body and
  in a commit body: GitHub closes the issue when the commit reaches `main`.
- No AI attribution in commits, PRs or issues: no `Co-Authored-By` trailer, no "Generated with" footer.
- Agents branch from `night` and open PRs into `night`, where CI merges what passes (ADR 0026). A person branches
  from `develop` and opens PRs into `develop`. A release is a PR from `develop` into `main`. Only a
  `hotfix/` branch starts from `main`; it is merged into `main` and then back into `develop`.
- Never push to `main`, `develop` or `night`. Never merge a PR. Only Fred merges into `develop` and `main`.
- Respect the WIP limit: if 14 PRs are labeled `waiting-for-fred` (3 again after 2027-01-03), do not start new work.
- Confirm scope before implementing: state what you will build, the blockers and the options. In an
  unattended run, use `needs-info` instead of guessing.
- Keep PRs small: about 400 changed lines at most. Split larger work into follow-up issues.
- Fill in the PR template completely, including "What this does and what could go wrong"
  in plain language and the evidence checklist.
- If an issue is missing acceptance criteria or expected evidence, label it `needs-info`,
  comment with specific questions and stop.

## Laboratory

- To find out if an idea is fun, build it on a branch `lab/<name>` from `night` (ADR 0077): one agent, the whole version,
  no PR, review, golden pictures or new tests. It only has to open and be playable by a robot.
- Laboratory code is never merged. What Fred chooses is built again on `night`, with all the rules of this file.
- Nothing goes to the laboratory without a question that playing it answers.

## Engineering rules

- **Red/green TDD** for game logic: write a failing test, make it pass, refactor.
- A change to a rule of the game starts with a scenario that fails (`docs/scenarios.md`).
- Run `task check` before every push. Do not open a PR with a failing check.
- **CI jobs contain no logic.** Every CI step calls a `task` target; the workflow YAML only sets up the
  runner and calls it. If a step needs new logic, it becomes a `task` target first. This keeps the
  command that runs locally identical to the one that runs in CI, and keeps the CI provider swappable.
- Follow the official Godot documentation idioms. If you deviate, justify it in the PR.
- Determinism: all randomness goes through `Rng` with a seed; simulation advances only
  on the fixed tick. Never call `randf()`/`randi()` directly in gameplay code.
- Content is data: new monsters, items and skills are `.tres` resources, not new code.
- **The simulation runs without the engine** (ADR 0015). `game/sim/` holds the rules and the state:
  commands go in, state and events come out. No nodes, autoloads, signals, input, clock or files there.
  Scenes only draw the state and send commands.
- Folders by feature (`game/features/hero`, `game/features/room`), not by file type.
- **Look before you write.** `task map` lists every class and its public functions; reuse them. Code stays in
  its feature until a second one needs it, then it moves to `game/sim/` (rules) or `game/core/` (the rest).
  Never copy it, and build nothing generic for a need that does not exist yet.
- One function does one thing and gets what it needs as parameters. `task lint` allows 25 lines and 5 parameters
  per function and 200 lines per file. Split the code instead of raising a limit.
- Start each script with a `##` line that says what it is for: `task map` prints it.
- Every new system ships with a test scene in `tests/scenes/` that CI can screenshot and replay.
- Every scene must work in wide and upright screens, and gameplay reads commands, never a specific device (mouse,
  touch or gamepad).
- Greppable names, no clever abstractions without a reason written down.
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
| Lint, format and code organization | `task lint` |
| What already exists in the code | `task map` |
| Headless export (web) | `task export:web` |
| Run tests | `task test` |
| Play the web build locally | `task preview:web` |
| Check that the web build boots | `task test:web` (once before: `task setup:browser`) |
