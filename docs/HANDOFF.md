# Handoff — start here

This file is the bridge between the planning conversation (Claude app, Dec 21–22, 2026) and the
execution environment (Claude Code). Read it fully before doing anything, then read `AGENTS.md`.

## 1. What this project is

**ARPG Live** is an isometric action RPG (Diablo-like) built in **Godot 4.8** by an **autonomous
coding agent** working under strict engineering rules. The owner, Fred, is a senior front-end
engineer (React, TypeScript, VTEX IO). He reviews and merges; agents implement.

Goals, in priority order:

1. **Portfolio**: agentic engineering, CI/CD with visual evidence, automated game testing, a playable web build.
2. **Study**: graphics, C++, compute shaders and agent orchestration, continuing Fred's earlier work
   (UFPB computer graphics coursework, the `Isometric-ARPG` OpenGL repo).
3. **Operating a team of agents** with a budget, a queue and human review.

Non-goals: live streaming, a commercial release, a custom engine on the critical path, multiplayer.

## 2. Operating model

- During Fred's work hours (from **Jan 5, 2027**), agents pick issues labeled `agent:ready`,
  implement them and open PRs. CI validates and attaches evidence (screenshots, replay GIFs).
  A reviewer agent pre-approves or requests changes.
- In his free time, Fred reviews a **daily package** and merges. **Only Fred merges.**
- At most **3 PRs** may wait for Fred at once (WIP limit). When the limit is hit, agents stop.
- The expected bottleneck is review time, not tokens.

## 3. Decisions (summary — full text in `docs/adr/`)

| ADR | Decision |
| --- | --- |
| 0001 | Godot 4.8. Typed GDScript for gameplay; C++ via GDExtension only where profiling demands it. |
| 0002 | **Claude Code is the agent runtime** (cloud scheduled tasks + local sessions). Hermes Agent was evaluated and deferred. |
| 0003 | Work queue = GitHub Issues + GitHub Projects, with state labels and an "Agent task" template. |
| 0004 | The repository is the source of truth. `AGENTS.md` is canonical; `CLAUDE.md` imports it. |
| 0005 | Local work runs in WSL2 (Ubuntu 24.04) for Linux parity with CI and sandbox support. |
| 0006 | Claude Pro (+ optional ChatGPT Plus) in January; upgrade decision on Jan 18 based on data. |
| 0007 | Human review and merge always; WIP limit 3; red/green TDD for logic. |
| 0008 | Remote channel = **Discord** via the official Claude Code channel plugin, plus Discord webhooks for notifications. A WhatsApp channel is a later portfolio project. |
| 0009 | Everything public (code, comments, commits, issues, PRs, docs) is in **English**. |
| 0010 | Test framework = **gdUnit4** (`godot-gdunit-labs/gdUnit4`) with its official CI action. GUT has wider adoption but no Godot 4.8 support. |
| 0011 | Web deploy = GitHub Pages with the **PWA cross-origin isolation** workaround; build and deploy are separate jobs so the host stays swappable. |

## 4. Current state (Dec 29, 2026)

- **The game:** three classes, a town with a blacksmith and a healer, a church of three floors, an elite on each floor and
  a boss. `docs/base-version.md` says what the first release contains.
- **The direction** is "The debt" in `docs/game-design.md`, which also says what is in the game and what is only in a
  test room. The combat with marks lives in `?scene=marks`. The companion is for after 1.0 (`docs/companion.md`).
- **What happens now:** until Jan 3, 2027, people play and agents build nothing. Then two batches of work, and 1.0 between
  Jan 23 and 30. Each step waits for what the people did (`docs/game-design.md`, "The order of work").
- **No visual work on the old look.** The new style is approved as a picture, not yet in the game.
- Agents take issues from a queue (`scripts/queue.sh`) and open pull requests into `night`. CI merges what passes there;
  only Fred merges into `develop` (ADR 0026). At most 14 may be open until 2027-01-03, then 3 again.
- At most one version a day goes to Fred, with one question about how it was to play.
- The game is 3D with an isometric camera. Rules live in `game/sim/`, away from the engine (ADR 0015).
- Previews for each PR, staging from `develop`, production from `main` (ADRs 0012 and 0013). `main` is still old.
- Still open: Discord notifications (M0) and the subscription decision (ADR 0006).
- §5 is the finished setup list, kept as history. Work now comes from the issues and `docs/roadmap.md`.

## 5. Your task list (do these in order)

Work one task at a time. After each task, report what you did and the verification output.

**Stop and ask Fred before:** anything needing administrator rights or a UAC prompt, a reboot,
a login, a password or token, installing software, deleting anything, or changing system settings.
Never type passwords or tokens yourself; Fred enters them.

### T0 — Diagnose WSL (read-only first)

1. Run `powershell -ExecutionPolicy Bypass -File .\setup\windows\diagnose-wsl.ps1` from the repo folder and show Fred the output. Re-run it as administrator if feature checks were skipped.
2. Interpret it. Typical causes and fixes (propose, do not apply without approval):
   - Virtualization disabled in firmware → Fred enables SVM (AMD) in BIOS.
   - Features missing → enable `Microsoft-Windows-Subsystem-Linux` and `VirtualMachinePlatform` (admin, then reboot).
   - Outdated WSL → `wsl --update` (admin).
   - Broken or missing distro → `wsl --install -d Ubuntu-24.04`; if a broken one exists, export or unregister only after Fred approves.
3. **Done when** `wsl -l -v` shows `Ubuntu-24.04` with VERSION 2 and `wsl -d Ubuntu-24.04 -- uname -a` prints a Linux kernel line.

### T1 — Windows tools

Check each with a version command; propose installing what is missing (winget):
Git for Windows, GitHub CLI, VS Code, Ollama, Tailscale, Godot 4.8 (Windows editor), Blender.
Then `ollama pull gpt-oss:20b`. Follow `docs/setup.md` Phase 1.

### T2 — WSL workspace and toolchain

Follow `docs/setup.md` Phases 2 and 3. Install Claude Code **inside WSL** as well; from then on,
project work happens in WSL (open the folder with VS Code's WSL connection).

### T3 — Create the repositories and push this bundle

1. With Fred logged in to `gh`: create `fredleal/arpg-live` and `fredleal/ci-workflows` (private).
2. Copy this bundle into the `arpg-live` working tree (inside WSL, under `~/work/arpg-live`), commit
   with message `chore: project foundation from planning handoff`, push to `main`.
3. Run `scripts/labels.sh`. Create the GitHub Project "ARPG Live" and the pinned issue "Agent diary".

### T4 — Godot skeleton and first CI lanes (this is the first real engineering task)

- Godot 4.8 project in `game/` with one test scene `tests/scenes/start.tscn` (colored background + label).
- `Taskfile.yml` with `task check`, build first: headless export, then gdlint and gdformat --check, then unit tests.
- Workflows: `godot-quality.yml` and `godot-build-web.yml` (export Linux, Windows, Web; deploy Web to GitHub Pages on `main`).
- Open this as a PR. Fred sets the ruleset on `main` (see `docs/setup.md` Phase 4).

### T5 — Agent automation

Follow `docs/setup.md` Phase 5: cloud environment setup script (installs Godot), the "issue worker"
scheduled task, the "daily package" scheduled task, the reviewer workflow, the Discord notification workflow and the Discord channel.

### T6 — End-to-end smoke test

Follow `docs/setup.md` Phase 7. Record the Claude usage consumed by the run in this file under §6.

## 6. Log

Append dated entries here (newest first): what was done, versions installed, problems found.

- 2026-12-29 — **Eighth package: `night` into `develop`, the fourth version of the base game**, with town, gold, music, the clean screens and
  a boss that keeps its wounds. Three things were decided with it (`docs/game-design.md`): people play before more is
  built, the dice of death become "The church collects" (#410 and #453 wait, #452 is closed), and the companion has a page
  of its own.

  **Problems found.** (1) Staging showed the developer button to everybody. It now needs `?dev=1` or a test scene. (2) Some work
  went into a look that will be replaced: check each task against the decisions already taken. (3) A saved run can fail to
  be written, and the game says nothing. That is the second task of the next batch. (4) The start of the game went from
  1.3 s to 4.3 s in three days, a little with each pull request. That is the third task.

  **Security.** Alerts for vulnerable dependencies, the search for secrets and its block on push are on since today.

- 2026-12-28 (afternoon) — **Seventh package: `night` into `develop`, harder floors and elites.** Pull requests #395 and
  #398 to #406. What a player sees: one elite on each floor (#405), a rare weapon for each class (#401), floors that hurt
  more without a blow that kills at full health (#404), skills that work next to a wall (#403), and a hero that strikes an
  enemy in reach before it picks up an item (#400).
  **Balance.** The sixth package was too easy: with a robot that uses the skills of each class (#399) the warrior won
  75%, the archer 85% and the mage 73%. The 33% of the archer in the entry below came from a robot that did not use them.
  **Lessons.** (1) More damage for all would have made one blow of the brute take the whole health of the mage. A test now
  holds every blow under four fifths of the weakest hero. (2) Two changes that each reached the goal, the damage and the
  elites, were far too hard together (37%). Balance is measured on the joined result. (3) `task simulate` plays the three
  classes and checks the runs of the careful robot too (#402). That found a false alarm about the vortex at once. (4)
  Weakening Redhorn made it equal to an ordinary charger, and only the review saw it. A test compares each elite with its
  kind now.

- 2026-12-28 — **Sixth package: `night` into `develop`, the three classes.** Pull requests #384 to #390 and #392 to #394.
  What a player sees: the mage (#385) and the archer (#390), the real skills of the warrior (#386, #389), the controls of
  `docs/base-version.md` on gamepad, mouse and phone (#387, #393), progress for each class (#384), and rooms that mix a
  crowd of runts with one or two threats (#392).
  **Balance.** 200 dungeons for each class with the careful robot: warrior 142 won, mage 135, archer 65. That robot does
  not use the skills of the archer. The charger is behind most losses, and most are on the second floor.
  **Lessons.** (1) Threads that run GDScript get in each other's way: 12 dungeons took 38 s one after the other and over
  100 s in four threads. `task simulate` now starts one Godot per processor (#394); it had reached 587 s, and CI stops
  at 600. (2) `task simulate` only plays the warrior. Playing the archer and more seeds of the warrior by hand found two
  false alarms of the checks, both about a step and a hit in the same tick. (3) A crowd of runts drew 55% more on the
  first floor, because each was five meshes. With two it is 14%, and the difference hardly shows.

- 2026-12-27 (evening) — **Fifth package: `night` into `develop`, the first version of the base game.** 24 pull requests
  since the fourth one, frozen at `f8b2163d`. What a player sees: a title and a choice of class (#378), a warrior with a
  sword, a shield (#372, #379) and a charged attack (#377), warnings before every hit (#373), a bar with four stand-in
  skills (#376), weapons of the class with a comparison (#380), a phone that can be turned during a run (#370), and an
  About page (#367). The archer and the mage are drawn but cannot be played yet (#350, #351).
  **The game is easy on purpose for now.** Of 200 dungeons, the careful
  robot wins 182, the one that only walks out of hits 134, and the simple one none. #347 changes the rooms and the numbers.
  **The checks were too slow, and why.** Time limits cut good runs (#366), pictures and replays were drawn for every push
  (#368), the tests and the simulations shared a machine (#374), and the speed check opened 82 scenes twice, one by one
  (#381).
  **Lessons.** (1) #370, #373 and #377 passed alone and broke the check of the turned screen together: it asked that the
  hero does not move at all, and the sword steps forward when it hits. It also let a hero through who walked on (#382).
  (2) Four pull requests that touched the same files were joined in one stack, each holding the ones before it, so their
  checks ran at the same time. Fred merged them in order within 15 minutes. (3) The golden pictures can be taken on Fred's
  PC without installing anything: the missing libraries of the browser are unpacked in a folder and given in
  `LD_LIBRARY_PATH`. They are the same as those of CI.

- 2026-12-27 — **Fourth package: `night` into `develop`.** 24 pull requests since the third one, frozen at `78d9a318`.
  The published game gains a run that goes on after the page was closed (#300, #301). Everything else a player can see
  is in the prototype `?scene=companion`. The rules lost what locked them to one hero against everyone (#287 to #294).
  The README has a story and a film, and there is a diary.
  New in the pipeline: a picture that changes by accident (#284) and a game that gets clearly heavier (#285) fail a
  pull request. If the job `metrics` fails for a reason outside the pull request, it has to be started again by hand.
  **What Fred said about the prototype:** one shut room was not fun, and after #310 to #313 the staff still means
  standing still and taking damage that cannot be avoided. The cause is in the data: enemies had 345% of the health and
  12% of the damage of the game, and the common enemy hits without a warning.

- 2026-12-26 — **Third package: `night` into `develop`.** 20 pull requests since the second one, frozen at `31913c8e`,
  before the first change for the companion (#287), so that `develop` gets a version to play and share. What is new:
  three floors, hints in the first run, the arrow pad of a gamepad, controls that fit every screen, warnings that do not
  need color, new numbers, and saves that do not stop the game when they are broken. #284 and #285 change the pipeline
  and wait for Fred.
  The repository stays public, but only collaborators can open pull requests now: Fred is the only one.
  A preview address asks for a login on Vercel, so the address to share is staging.

- 2026-12-25 — Fred chose a direction for the game: a dungeon with hordes and a companion that fights by itself
  (`docs/game-design.md`). #256 to #265 replace the batch of Saturday: first the rules lose what locks them to one hero
  against everyone, then a prototype in a test scene. #233 to #238 wait until Fred has played it.
  Problems found: #214 and #247 passed alone and failed together, so `night` was red until #268: a test had the number
  of kinds of enemies written in it. The review of the second package (#255) stopped at its limit of 40 steps, which is
  100 now, and then found that a second finger could not drink a potion (#269).

- 2026-12-25 (evening) — **Second package: `night` into `develop`.**

  32 pull requests since the first package, frozen at `cd8da5d8`. Checked together: lint, 734 tests, the simulations,
  10,000 dungeons and the web export. `task bench` with 200 bodies takes 3.1 ms per tick on Fred's computer.

  **Lessons.** (1) 17 of 22 red quality checks were time limits on slow machines, not faults; #245 gives them room and
  #218 is the lasting fix. (2) An agent that stops at a usage limit before it opens a pull request never comes back;
  `task night:retry` now gives its issue back after 4 hours (#243, #244). (3) #243 was merged while its review was red,
  because the note to Fred only spoke of the expected red `night-merge`. A red `review` always means: do not merge.

  **Next.** Issues #217 to #242 are released in four batches by scheduled tasks until Sunday, Dec 27, 12:00.

- 2026-12-25 — First night with the branch `night` (ADR 0026). Agents opened the pull requests and CI merged 24 of them,
  from #127 to #168. Work stopped from 23:35 to 02:37 because the subscription limit was reached.
  Four approved pull requests change the pipeline itself, so they wait for Fred: #144, #147, #154 and #166.
  Problems found: pull requests that passed alone failed together. Bodies that block (#149) made placing a crowd slow,
  and the tests of broken data (#156) then ran out of time in pull requests that had nothing to do with it (fixed by
  #164). When unrelated pull requests turn red together, look at `night` first. New texts were added to the same lines
  of `texts.csv` by several agents and conflicted; that file now keeps both sides, and a test finds repeated keys (#167).

- 2026-12-24 — The free plan of Vercel allows 100 deployments a day, and with several agents they ran out. Previews and
  staging are now published only when the game changed, and the limit no longer makes a pull request red (#104, ADR 0012).
  #105 was merged while its review asked for changes: a change to the export tasks alone went unnoticed. Fixed after it.

- 2026-12-24 — The `review` check is now red when the review asks for changes or did not run (#98, ADR 0007), because six
  pull requests were merged before their review ended or its problems were fixed. It blocks a merge only after Fred
  adds it to the required checks in the rulesets.

- 2026-12-24 — First release (#63) merged, and releases now have their own review (ADR 0021, `docs/release.md`). The
  prompt was tried on #63: about 2 minutes, and it found a test scene in which the enemy did not chase, which every
  earlier review had missed.
  Problems found: the merge did not publish the game, because GitHub Pages did not see the new package in time and a
  second attempt found two with the same name (fixed by #69). Two pull requests that save screenshots together could
  fail (fixed by #75).
  When the subscription limit is reached, the reviewer job fails; run it again after the limit renews.

- 2026-12-24 — M1 prototype done, ahead of the dates in the roadmap. Cloud agents built it in parallel: tick and
  seeded numbers, health, room, hero, enemy, melee attack, any screen shape, menu navigation, scenarios, recordings
  with a state hash, and the first half of the developer panel.
  Problems found: #52 and #53 were merged before the fixes for their reviews arrived, so #55 and #56 brought them
  in. Wait for the review of the last commit before merging. The Godot export reports success when a script or a
  scene is missing, and it does not repeat the error on the next run: `task export:web` now checks for both.

- 2026-12-24 — Code organization, before the hero and the enemy exist. The simulation is separated from the engine
  (ADR 0015) and issues #26 to #30 were rewritten for it. `task lint` now limits the size of files and functions and
  checks `game/sim/`; `task map` lists what exists so that parallel agents reuse it.

- 2026-12-24 — First end-to-end run (setup.md Phase 7). A cloud agent took issue #17 to PR #18 in under two
  minutes; checks, preview, review and daily package worked. The subscription usage was not measured.
  Found and fixed: cloud sessions add an AI footer that no setting turns off, and the Ubuntu mirror can hang CI.
  Agents can now run in parallel: `scripts/queue.sh` reserves issues, and agents no longer write in this log.

- 2026-12-24 — Issue #17: the start scene background is now dark green, `Color(0.1, 0.27, 0.18, 1)`, with a unit
  test for the color.

- 2026-12-22 — Cloud environment `arpg` checked: the setup script takes about 30 s and `task check` 27 s. Cloud
  sessions commit as "Claude" by default, so a `SessionStart` hook sets Fred as the author. The issue
  worker prompt sets it too. The scheduled tasks "issue worker" and "daily package" exist, start from
  `develop`, have no connectors and are paused until Fred turns them on (planned for Jan 5, 2027).

- 2026-12-22 — Staging check. The `staging` job failed after PR #9 although the deploy was fine: Vercel served
  the previous build for a few seconds and the check looked only once. It now retries for about a minute.
  The cloud environment is named `arpg`; the repository keeps the name `arpg-live`.

- 2026-12-22 — T5, part 2: reviewer agent. `claude-review.yml` reviews each PR after the required checks and
  needs the `CLAUDE_CODE_OAUTH_TOKEN` secret, a one-line value from `claude setup-token`. A 401 in its log
  means the secret was pasted incomplete or has expired. PRs that change the reviewer never get
  `pre-approved`.

- 2026-12-22 — `develop` branch and staging environment (ADR 0013). Work goes into `develop`; a release is a
  PR from `develop` into `main`.

- 2026-12-22 — T5, part 1: cloud agents. T4 is closed: the Pages build booted on 3 of 3 first visits in a
  clean browser. `scripts/cloud-setup.sh` prepares the cloud environment. In cloud sessions `gh pr` and
  `gh issue` fail because the proxy rejects GraphQL, so the prompts use `gh api`. The `attribution` setting
  in `.claude/settings.json` keeps AI attribution out of commits made in the cloud.

- 2026-12-22 — Pull request previews (ADR 0012), between T4 and T5. CI opens the web build in a browser,
  deploys it to Vercel and posts the URL and a screenshot on the PR. Needs the `VERCEL_TOKEN` secret.

- 2026-12-22 — T4 and the rest of Phase 4 that T4 depends on.

  **GitHub.** `arpg-live` is public. The `main` ruleset requires a PR (0 approvals) and the checks
  `godot-quality` and `godot-build`, and blocks force pushes and deletion. Pages uses GitHub Actions.
  Still open for T5: the Claude GitHub App and the `CLAUDE_CODE_OAUTH_TOKEN` secret.

  **Project.** Godot 4.8 project in `game/` with `tests/scenes/start.tscn`, three gdUnit4 tests,
  `Taskfile.yml` and two workflows. The renderer is Compatibility everywhere, because the web build only
  supports that one and CI screenshots will use it too.

  **Problems found.** The stock threaded web export stays blank on a first visit and keeps showing the old
  build after a deploy; see the amendment in ADR 0011. gdUnit4 is fetched, not committed; see the amendment in ADR 0010.

  **To close T4.** After the merge, open https://fredleal.github.io/arpg-live/ in a fresh browser profile
  and confirm that it boots.

- 2026-12-22 — T3, Claude Code session inside WSL.

  **Done.** Created `fredleal/arpg-live` and `fredleal/ci-workflows` (`ci-workflows` stays empty until
  its first reusable lane), the six state labels, the pinned "Agent diary" issue, and the "ARPG Live"
  board (Project 3) with Status: Backlog, Ready, In progress, Waiting for Fred, Done. Project 2 is the
  older `template-saas-ecommerce` board; leave it alone.

  **Repository recreated the same day.** `arpg-live` was recreated with a single foundation commit
  before going public, so that the history follows Fred's git conventions from the first commit.

  **Conventions aligned with Fred's other repositories.** Branches are `<type>/<short-slug>`, titles are
  `<type>: <description>`, and commits, PRs and issues carry no AI attribution. The source is his own
  workflow notes and the recent history of `template-saas-ecommerce`. Commits in this clone use the
  GitHub noreply address.

  **Environment change: Git uses SSH for github.com.** An ed25519 key at `~/.ssh/id_ed25519` is
  registered on the account. `~/.ssh/known_hosts` was built from `gh api meta`, not
  `ssh-keyscan`, so the host keys come from an authenticated source.
  `git config --global url."git@github.com:".insteadOf "https://github.com/"` applies this to future
  clones too, and `gh config set git_protocol ssh` matches it. Reason: gh's OAuth token expires every
  8 hours and git 2.43 (Ubuntu 24.04) cannot mark it non-cacheable, so HTTPS pushes were a recurring
  failure waiting to happen. The gh token is now used only for API calls, where auto-refresh works.

  **Environment change: node and bun resolve in non-interactive login shells.** A guarded block
  appended to `~/.profile` adds `~/.local/share/fnm/aliases/default/bin` and `~/.bun/bin` to PATH.
  `~/.bashrc` was left untouched; the backup is `~/.profile.bak-20261222`. Verified with
  `bash -lc 'node --version; bun --version'`.

  **Environment change: Tailscale is logged in.**

  **Phase 4 constraint.** GitHub refuses rulesets on a private repository under the current plan, so the
  repository goes public before the `main` ruleset is created. Both must happen before T4.

- 2026-12-22 — Design review round, after the bootstrap session and before T3.

  **What was checked.** The nine planning decisions were re-validated against primary sources: the
  official Godot web-export documentation, and the GitHub repositories of GUT, gdUnit4 and the CI
  actions, queried directly rather than through search results. Fred's own 29 repositories were read
  to extract his conventions. Two search-result claims were discarded as unverifiable after checking
  the source repositories.

  **One real gap was found.** No document mentioned cross-origin isolation. Godot's threaded web export
  needs COOP/COEP headers, GitHub Pages cannot send them, and nothing in the plan enabled the engine's
  PWA workaround — so the first web deploy, the centrepiece of the portfolio goal, would have loaded to
  a blank screen. Recorded as ADR 0011 and added to Phase 4 and the troubleshooting table.

  **Two earlier claims in this log's sibling entry were corrected.** The test framework was already
  chosen: `docs/architecture.md` named gdUnit4 in the lane table. The research validated that choice
  rather than filling a gap, and ADR 0010 now records it formally with the comparison data (GUT has
  roughly twice the adoption but no 4.8 support and no commits in 90 days). Likewise, the roadmap
  already handled AMD hardware through E2 `RenderingDevice` compute and E4 HIP/ROCm; the CUDA concern
  applies only to the older `Isometric-ARPG` README, not to this plan.

  **Three portability rules were added**, chosen because each one also reduces complexity rather than
  adding it:

  - CI jobs contain no logic; every step calls a `task` target (`AGENTS.md`, `architecture.md`).
  - The Domain layer imports nothing from the engine (`AGENTS.md`).
  - Build never knows about deploy; moving off Pages later changes one job (`architecture.md`,
    ADR 0011).

  Deliberately rejected: abstracting the engine, wrapping gdUnit4's assertions, and avoiding GitHub
  Actions or Issues. All three cost real complexity now for a hypothetical migration, and the "no logic
  in CI" rule already buys most of the portability for free.

  **Also changed.** The two cloud-task prompts moved out of `docs/operations.md` into
  `docs/agent-prompts/`, so they stay versioned and survive a change of agent runtime. CI now installs
  Godot with `chickensoft-games/setup-godot`. `docs/kickoff-prompt.md` was rewritten: the first draft
  was written having read only four of the thirteen documents and was heavy on process and empty of
  project — it now carries the v0 scope, the five layers, the autoload names, the CI lanes, the
  milestones and the security constraint behind the review rule.

  **Remote work.** Verified against the Claude Code documentation: cloud sessions run from a browser
  and from the Claude mobile app, cloud scheduled tasks run with the PC off, Remote Control continues a
  local session from a phone, and the Phase 7 smoke test was already written to be performed from a
  phone. Nothing remote is usable until T3 puts the repository on GitHub.

- 2026-12-22 — Windows bootstrap session (T0–T2), native Claude Code in the VS Code terminal.

  **Bundle location.** This copy of the bundle lives at
  `Documents/arpg-live-handoff/arpg-live` in the Windows user folder, not `C:/dev/arpg-live`. No repository was
  created and nothing was pushed from Windows, by design.

  **WSL root cause and fix.** WSL2 refused to start and no distribution was installed. The
  `wsl --status` message blamed firmware virtualization, which was misleading: AMD SVM was already
  on (`VirtualizationFirmwareEnabled: True`, `HypervisorPresent: True`) and WSL itself was current
  (3.0.5.0, kernel 6.18.58.1). The real cause was the optional component `VirtualMachinePlatform`
  being disabled — `C:/Windows/System32/vmcompute.exe` was absent, which is the decisive signal.
  `Microsoft-Windows-Subsystem-Linux` was already enabled. Fix: `wsl.exe --install --no-distribution`
  (admin) + reboot, then `wsl --install -d Ubuntu-24.04 --no-launch` and a manual first run to
  create the user `fred`.

  **Host.** Windows 11 Home Single Language, build 26300.10251; Ryzen 7 7700; 32 GB RAM.
  Build 26300 > 22621, so `networkingMode=mirrored` is supported and was enabled.

  **Windows versions.** git 2.47.1, gh 2.108.0, VS Code 1.151.1, Claude Code 2.1.355,
  ollama 0.40.25 with `gpt-oss:20b` (13 GB, 20.9B, MXFP4), tailscale 1.106.6,
  Godot 4.8-stable Windows editor, Blender 5.3. VS Code extensions: `anthropic.claude-code`,
  `ms-vscode-remote.remote-wsl` 1.104.7, `geequlim.godot-tools` 2.7.1. The Godot winget package is
  portable and, without admin, got no `godot` command alias; winget added the package directory to
  the user PATH instead, so the editor runs as `Godot_v4.8-stable_win64.exe`.

  **WSL versions.** Ubuntu 24.04.5 LTS, kernel 6.18.58.1-microsoft-standard-WSL2, user `fred`,
  16 vCPUs, 15 GiB RAM. Godot `4.8.stable.official.6b1d9928d` headless with export templates at
  `~/.local/share/godot/export_templates/4.8.stable` (`version.txt` reads `4.8.stable`, matching the
  binary), gdlint/gdformat 4.8.0, task 3.55.0, bun 1.5.0, node v26.15.1 via fnm, uv,
  gh 2.108.0 from the official apt repository, and Claude Code
  2.1.355. `/etc/wsl.conf` already shipped with `systemd=true` and `default=fred`, so only
  `%UserProfile%/.wslconfig` had to be written (`memory=16GB`, `networkingMode=mirrored`).

  **Engine version changed: 4.6 → 4.8.** See ADR 0001 §Version pin. No game code existed, so the
  switch cost nothing, while the 4.6 line stopped at 4.6.3 (2026-05-20), two feature releases back.
  All docs updated to 4.8. gdtoolkit already ships 4.8 support, which was the one open risk.

  **Verified.** Mirrored networking works end to end: `curl localhost:11434/api/tags` run inside
  Ubuntu lists `gpt-oss:20b` served by Ollama on Windows.

  **Pending or deliberately skipped.** Tailscale was installed but logged out when this entry
  was written; it is logged in since (see the T3 entry). `gh auth login`, the `claude` sign-in and `/sandbox` were left to Fred on purpose —
  this session never handles passwords or tokens.

  **Shell PATH caveat (WSL) — fixed later the same day, see the T3 entry.** `task`, `godot`, `gdlint` and `gdformat` resolve in every shell
  because they live in `~/.local/bin`, which Ubuntu's `~/.profile` adds. `node` (via fnm) and `bun`
  resolve **only in interactive shells**: their installers appended the setup to `~/.bashrc`, which
  returns early for non-interactive shells. So `bash -ic 'node --version'` works and
  `bash -lc 'node --version'` reports "command not found". `task check` is unaffected, but any
  non-interactive step that needs node or bun must either source the setup explicitly or have it
  moved to `~/.profile`.

  **Next step.** T3, in a new Claude Code session opened from WSL: create `fredleal/arpg-live` and
  `fredleal/ci-workflows` (private), copy this bundle into `~/work/arpg-live`, commit as
  `chore: project foundation from planning handoff`, push to `main`, then run `scripts/labels.sh`.

- 2026-12-22 — Handoff bundle created in the planning chat.
