# ARPG Live

An isometric action RPG in Godot 4.8, designed and directed by Fred Leal and built with coding agents.

Most pull requests are implemented by an agent. All of them are checked by CI with visual evidence, reviewed by
a second agent. CI merges what passes into the branch `night`, and only Fred merges into `develop` and `main`.

- **Play:** [fredleal.github.io/arpg-live](https://fredleal.github.io/arpg-live/), updated on every release.
- **Next version:** [arpg-live-staging.vercel.app](https://arpg-live-staging.vercel.app), updated on every change.
- **How it works:** [`docs/architecture.md`](docs/architecture.md)
- **Why it is built this way:** [`docs/adr/`](docs/adr/)
- **How the agent operates:** [`docs/operations.md`](docs/operations.md)
- **Setting up the environment:** [`docs/setup.md`](docs/setup.md)
- **What the game wants to be:** [`docs/game-design.md`](docs/game-design.md)
- **Roadmap:** [`docs/roadmap.md`](docs/roadmap.md)

## What you can play today

- **The game:** find the exit of a dungeon made from a number, the seed. Click or tap the floor to walk, and an enemy to
  attack it; a keyboard or a gamepad works too. Enemies drop items. Tap to play again: a win opens the next dungeon, a
  loss the same one. Add `?seed=7` to the address to choose a dungeon.
- **Where:** the **Next version** address above has the dungeon first. The **Play** address has the last release, which
  may still be the first prototype: one room and one enemy.
- **Not yet part of the game:** the [boss](https://arpg-live-staging.vercel.app/?scene=boss) and the
  [light](https://arpg-live-staging.vercel.app/?scene=light) of a dungeon, each in its own test scene.
- **Other test scenes:** [`?scene=start`](https://arpg-live-staging.vercel.app/?scene=start) lists them all.

## Open it in Godot

The game needs only [Godot 4.8](https://godotengine.org/download/) (standard version). No agent, script or other
tool is required.

1. Get the current version: `git clone -b develop https://github.com/fredleal/arpg-live`
2. Open Godot, choose **Import** and select `game/project.godot`.
3. Press **F5** to run the game, or open a scene in `game/tests/scenes/` and press **F6** to run only that one.

| Folder | What is in it |
| --- | --- |
| `game/sim/` | The rules and the state of the game, without graphics |
| `game/features/` | What is seen: room, camera, characters, menus |
| `game/core/` | What connects the two |
| `game/tests/` | Unit tests and the test scenes |

The scripts in `game/tests/unit/` show errors in the editor until the test tool is downloaded. The game runs without
it. To download it and run the tests, use Linux or WSL with [Task](https://taskfile.dev) and `godot` in the PATH, and
run `task test`.

To change something by hand, Fred and the people he authorizes create a branch from `develop` in this repository,
commit and open a pull request into `develop`. The same checks run for people and for agents.

## License

Copyright (c) 2026 Fred Leal. All rights reserved: the code is public to read, but it is not open source. See
[`LICENSE`](LICENSE). The game is made with [Godot Engine](https://godotengine.org/license/), which has its own (MIT)
license.

## Status

Playable dungeon (December 2026), the end of milestone M2 in [`docs/roadmap.md`](docs/roadmap.md).
