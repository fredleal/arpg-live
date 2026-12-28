# ARPG Live

An isometric action RPG in Godot 4.8, designed and directed by Fred Leal and built by coding agents.

![A run of the game: a group of enemies, an item, the boss and the exit](docs/media/film-wide.webp)

*A robot played this run, and the film was made from its recording ([how](docs/film.md), [upright](docs/media/film-upright.webp)).*

**[▶ Play the current version](https://arpg-live-staging.vercel.app)** in the browser, on a phone or a computer.
The [last release](https://fredleal.github.io/arpg-live/) is older and may still be the first prototype.

- **[142 pull requests merged](https://github.com/fredleal/arpg-live/pulls?q=is%3Apr+is%3Amerged+merged%3A%3C2026-12-26)**
  from December 22 to 25, 2026.
- **[823 unit tests](https://github.com/fredleal/arpg-live/blob/metrics/merges/20261226T094841Z-df7e62ffce69e97b14dd92871ac57a70b55e9f07.json)**
  in `develop` on December 26, measured by CI (`unit_tests`).
- **[18,966 lines of tests and test data, 3,581 of game rules](https://github.com/fredleal/arpg-live/blob/metrics/merges/20261226T094841Z-df7e62ffce69e97b14dd92871ac57a70b55e9f07.json)**
  in the same measurement (`lines`).

## Why this exists

> **✍️ For Fred to write.**

<!-- FRED: your text goes here, in place of the line above. -->

## How it is built

1. **Issue.** Each task has a goal, acceptance criteria and the evidence it must show
   ([form](.github/ISSUE_TEMPLATE/agent-task.yml)). If it is unclear, the agent asks instead of guessing.
2. **Agent.** A cloud agent reserves one issue, writes the tests and the code, and opens a pull request
   ([its instructions](docs/agent-prompts/issue-worker.md)).
3. **Checks.** CI runs lint, tests and the web build, and puts a playable preview on the pull request
   ([workflows](.github/workflows/)).
4. **Review.** A second agent reviews it. While it asks for changes, the check is red
   ([ADR 0007](docs/adr/0007-human-review.md)).
5. **`night`.** CI, never an agent, merges what passes into this branch, after testing the merged result
   ([ADR 0026](docs/adr/0026-night-branch.md)).
6. **`develop`.** Only Fred merges here, and into `main` for a release. A release gets
   [its own review](docs/adr/0021-release-review-and-metrics.md) of all the changes together.

Under that, the [rules of the game run without the engine](docs/adr/0015-simulation-without-a-scene.md) on a
[fixed tick with seeded random numbers](docs/adr/0014-fixed-tick-and-seeded-rng.md). So a fight can be recorded,
[replayed with the same result](docs/recordings.md) and checked by a test.

## What went wrong, and what changed

The dates and numbers here are from the [log of the project](docs/HANDOFF.md#6-log) and the decisions.

- **Merged too early.** [Six pull requests](docs/adr/0007-human-review.md) were merged before their review
  ended or before its problems were fixed.
  The review became a check that turns red.
- **Passed alone, failed together.** Two pull requests can each be green and break when combined. It
  [turned `night` red](docs/HANDOFF.md#6-log): a test had the number of kinds of enemies written in it, and another
  pull request added one. The fix was to count them from the data.
- **Slow machines looked like bugs.** In the second package,
  [17 of 22 red quality checks were time limits](docs/HANDOFF.md#6-log), not faults. The limits got more room.
- **Agents vanished.** One that stopped at a usage limit before opening a pull request never came back. Its issue
  now [returns to the queue](docs/HANDOFF.md#6-log).
- **Previews ran out.** The free hosting plan allows
  [100 deployments a day](docs/adr/0012-pr-previews-on-vercel.md). Previews are now published only when the game
  changed.
- **A blank screen on the first visit.** In a local test without the headers that GitHub Pages cannot send, the web export with threads did not
  start for a new visitor. A
  [small script fixes it](docs/adr/0011-web-deployment-pages-cross-origin-isolation.md), and CI checks that the
  build boots.

The lesson so far: what an agent can get wrong should be caught by a check, not by a note asking it to be careful.

## What you can play

Choose a class (warrior, archer or mage, each with four skills of its own) and fight through three floors made from a
number, the seed, to the boss that guards the last exit. Every enemy shows its hit before it lands, so walk out of it.
Click or tap the floor to walk and an enemy to attack it, and hold the attack to charge it; a keyboard or a gamepad
works too. There are a roll, potions, chests, and rare weapons that change a skill. Each floor hides an elite, larger
and with a name, that always drops something good. Close the page and go on later. Press Play and choose a seed there, or add `?seed=7` to the address. The prototype of a later idea, a companion that fights
beside you, is at [`?scene=companion`](https://arpg-live-staging.vercel.app/?scene=companion).
[`?scene=start`](https://arpg-live-staging.vercel.app/?scene=start) lists the test scenes.

## Open it in Godot

The game needs only [Godot 4.8](https://godotengine.org/download/) (standard version).

1. `git clone -b develop https://github.com/fredleal/arpg-live`
2. In Godot, choose **Import** and select `game/project.godot`.
3. Press **F5** to run the game, or open a scene in `game/tests/scenes/` and press **F6**.

- `game/sim/`: the rules and the state of the game, without graphics
- `game/features/`: what is seen and heard, and the robots that test the rules
- `game/core/`: what connects the two, the save and the recordings
- `game/tests/`: unit tests and test scenes

The scripts in `game/tests/unit/` show errors in the editor until the test tool is downloaded; the game runs without
it. To download it and run the tests, use Linux or WSL with [Task](https://taskfile.dev) and `godot` in the PATH, and
run `task test`.

To change something by hand, Fred and the people he authorizes branch from `develop` and open a pull request into
it. The same checks run for people and for agents.

## Read more

[Architecture](docs/architecture.md) · [Decisions](docs/adr/) · [Game design](docs/game-design.md) ·
[Roadmap](docs/roadmap.md) · [Operations](docs/operations.md) · [Setup](docs/setup.md) ·
[Numbers of every merge](https://github.com/fredleal/arpg-live/tree/metrics)

## License

Copyright (c) 2026 Fred Leal. All rights reserved: the code is public to read, but it is not open source. See
[`LICENSE`](LICENSE). The game is made with [Godot Engine](https://godotengine.org/license/), which has its own (MIT)
license.
