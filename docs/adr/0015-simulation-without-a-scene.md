# ADR 0015: The simulation runs without a scene

- **Status:** Accepted
- **Date:** 2026-12-24
- **Replaces:** the node ticking and the `Rng` autoload of ADR 0014

## Context

Fred wants two things to stay possible: replacing the graphics while the game stays the same, as Oblivion Remastered
did, and rewriting the rules in a faster language such as Rust, checked against recordings. Both are cheap only if
the rules never depend on the graphics or the engine.

## Decision

- `game/sim/` is the brain. It holds all rules and all state that affects the result of a run. It uses only
  `RefCounted` and `Resource`: no node, scene, autoload, signal, input, clock or file. Built-in value types
  (`Vector2`, `Rect2`) are allowed, because every language has an equivalent.
- `game/features/` and `game/core/` are the body: scenes, camera, input, sound, interface, files.
- `Simulation.step(commands)` advances one tick, at 60 ticks per second. It owns the tick count, the
  actors and one seeded `Rng`. It lists what happened in the tick as plain data.
- `World` is the only bridge: it calls `step` once per physics frame and emits one signal per tick. **Commands go in,
  state and events come out.** The body never changes the state in another way.
- No trigonometry, powers or logarithms in `game/sim/`: their last digits can differ between platforms, which would
  break replays. Random numbers come only from `game/sim/rng.gd`.
- `task lint` fails when these rules are broken (`scripts/code.sh`).

## Alternatives considered

- **Nodes as components, ticked by `World` (ADR 0014):** position and health would live in the scene.
- **Write the rules in Rust now:** no measured need, and Rust in a Godot web build is still experimental, while the
  web build is where Fred tests.
- **A generic entity framework:** nothing needs it yet.

## Rationale

Tests run without a scene, and state has one owner. A recording (issue #29) becomes the test of any rewrite: the same
commands must end in the same state hash. The cost is that presentation must copy the state to its nodes. Replay and
golden-image checks do not exist yet (M2 and M3), so unit tests cover this.

The limits: `game/sim/` is GDScript, so another language means rewriting that folder, and another engine means
rewriting the body. `.tres` data files are text but belong to Godot, so they would need a converter.
