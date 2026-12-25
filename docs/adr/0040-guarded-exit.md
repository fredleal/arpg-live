# ADR 0040: The exit can have a guard

- Status: Accepted
- Date: 2026-12-25

## Context

A dungeon was won by getting to its exit, so the hero could run past everybody (issue #172).

## Decision

- An exit can name a guard (`Simulation.exit_guard`, `exit.guard` in scenarios and recordings). While the guard lives,
  standing on the exit does not win (`Outcome.is_shut`).
- With a boss in `DungeonRules`, the room of the exit fills its cell (13 x 13 tiles) and holds only the boss, which
  keeps to that room and is the guard.
- The state hash is unchanged: the guard is part of the start of a run, and its health is already in the hash.

## Alternatives considered

- Every exit opens only when all enemies are dead: a run would end with a search for the last one.
- A door of wall tiles that disappears: the floor would change during a run, and with it the ways and the sight.

## Rationale

One field and one check, and runs without a guard behave as before.
