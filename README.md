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

![A run of the game: a group of enemies, an item, the boss and the exit](docs/media/film-wide.webp)

A robot played this run and the film was made from its recording ([how](docs/film.md), [upright](docs/media/film-upright.webp)).

## What you can play today

- **The game:** fight through a dungeon made from a number, the seed. A boss guards the exit. Click or tap the floor to
  walk, and an enemy to attack it; a keyboard or a gamepad works too. The hero can dash, strike all around, drink
  potions, open chests and wear what enemies drop. A win opens the next dungeon, a loss the same one. Choose a seed on
  the title, or add `?seed=7` to the address.
- **Where:** the **Next version** address above has the dungeon first. The **Play** address has the last release, which
  may still be the first prototype: one room and one enemy.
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
| `game/features/` | What is seen and heard: room, camera, characters, menus, sound; and the robots that test the rules |
| `game/core/` | What connects the two, and the save and the recordings |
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

Dungeon with a boss, items and a title (December 2026), in milestone M3 of [`docs/roadmap.md`](docs/roadmap.md).
