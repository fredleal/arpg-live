# ADR 0015: The simulation runs without a scene

- **Status:** Accepted
- **Date:** 2026-12-24
- **Replaces:** the node ticking and the `Rng` autoload of ADR 0014

## Context

The rules must be able to outlive the graphics and the engine: the look can be replaced without
touching a rule, and the rules can be rewritten in another language and checked against recordings.

## Decision

- `game/sim/` holds the simulation. It uses only `RefCounted` and `Resource`: no node, scene,
  autoload, signal, input, clock or file, and no trigonometry.
- `Simulation.step(commands)` advances one tick, at 60 ticks per second. It owns the tick count, the
  actors and one seeded `Rng`. It lists what happened in the tick as plain data.
- `World` is the only bridge: it calls `step` once per physics frame and emits one signal per tick.

## Alternatives considered

- **Nodes as components, ticked by `World` (ADR 0014):** position and health would live in the scene.

## Rationale

Tests run without a scene, and state has one owner. The cost is that presentation must copy the state
to its nodes. Replay and golden-image checks do not exist yet (M2 and M3), so unit tests cover this.
