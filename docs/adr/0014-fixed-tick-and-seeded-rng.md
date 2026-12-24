# ADR 0014: Fixed simulation tick and seeded random numbers

- **Status:** Accepted. ADR 0015 replaces how `World` ticks nodes.
- **Date:** 2026-12-24

## Context

A run must be repeatable: the same seed and input should give the same result, so that later replays
can be compared by a state hash.

## Decision

- `World` owns the tick. It advances once per physics frame, at 60 ticks per second (Godot's default
  physics rate, checked by a unit test). Simulated code never reads the frame delta.
- On each tick `World` calls `tick()` on its descendants in the group `simulated`, in scene tree order.
- The list is taken before ticking: a node added during a tick starts on the next one. A node freed or
  removed during a tick is skipped. A node marked with `queue_free()` is still ticked until Godot deletes it.
- All gameplay randomness comes from the `Rng` autoload, which owns one generator. Its seed is 0 until
  `reseed` is called.

## Alternatives considered

- **Each node uses its own `_physics_process`:** the order and the advance by hand in tests would not be
  in one place.
- **`SceneTree.get_nodes_in_group`:** it needs `World` in the tree and returns nodes outside `World` too.
- **The engine's global `randi()`:** any other code drawing from it would change the sequence.

## Rationale

One owner for the tick and one for randomness keeps a run repeatable and testable without waiting for
real time. Walking all descendants on each tick is simple; cache the list if profiling shows a cost.

AGENTS.md asks for green replay and golden-image checks on tick changes. Those checks do not exist yet
(M2 and M3 in `docs/architecture.md`); unit tests cover this change until then.
