# ADR 0015: The simulation runs without the engine

- **Status:** Accepted
- **Date:** 2026-12-24

## Context

Fred wants two things to stay possible: replacing the graphics while the game stays the same, as Oblivion Remastered
did, and rewriting the rules in a faster language such as Rust. Both are cheap only if the rules never depend on
the graphics. Until now only pure rules were separate; position and health would have lived in scene nodes.

## Decision

- `game/sim/` is the brain. It holds all rules and all state that affects the result of a run.
- `game/features/` and `game/core/` are the body: scenes, camera, input, sound, interface, files.
- Random numbers come from the seeded `Rng` in `game/sim/rng.gd`, the only file there that may hold a generator.
- They meet in one place, the `World` node. **Commands go in** ("actor 1, move to this point"). **State and events
  come out** ("actor 2 took 5 damage"). The body never changes the state in another way.
- `game/sim/` extends only `RefCounted` and `Resource`, and uses no node, autoload, signal, input, clock or file.
  Built-in value types (`Vector2`, `Rect2`) are allowed, because every language has an equivalent.
- No trigonometry, powers or logarithms in `game/sim/`: their last digits can differ between platforms, which would break replays.
- `task lint` fails when these rules are broken (`scripts/code.sh`).

This replaces the part of ADR 0014 where `World` ticks nodes in a group. The fixed tick and the seed stay.

## Alternatives considered

- **Nodes that hold state and rules** (the usual Godot way): less code now, but the rules cannot leave the scene.
- **Write the rules in Rust now:** no measured need, and Rust in a Godot web build is still experimental, while the
  web build is where Fred tests.
- **A generic entity framework:** nothing needs it yet.

## Rationale

A whole fight can run in a unit test in milliseconds. A recording (issue #29) becomes the test of any rewrite: the same
commands must end in the same state hash.

The limits: `game/sim/` is GDScript, so another language means rewriting that folder, and another engine means
rewriting the body. `.tres` data files are text but belong to Godot, so they would need a converter.
