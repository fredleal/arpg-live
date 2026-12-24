# ADR 0022: A floor of 1 m tiles with walls

- Status: Accepted
- Date: 2026-12-24

## Context

The walkable area was one rectangle, `Simulation.bounds`. A dungeon needs walls inside it (issue #79), and the rest
of milestone M2 builds on this format. Recordings made before it must replay to the same state.

## Decision

- A run has an optional `floor`: one text per row of 1 m tiles, `.` floor and `#` wall (`docs/scenarios.md`). The
  tiles cover `bounds` exactly, which then has whole numbers. Without it, nothing changes.
- Two floor tiles that touch only at a corner are refused: a point could slip between the two walls there.
- `FloorMap` (`game/sim/`) holds its rules. An actor is a point, and the floor includes its edges.
- A step moves along `x`, then along `y`, each up to the first wall. It slides, never jumps a wall at any speed, and
  uses no square roots or angles of its own, so other languages can repeat it exactly.
- A point in a wall goes to the nearest floor point; a tie goes to the lowest row, then the lowest column.
- The state hash is unchanged: the floor does not change during a run.

## Alternatives considered

- A list of wall rectangles or polygons: free shapes, but harder to read, to generate and to make exact.
- Checking only where a step ends: simpler, but a fast actor would jump over a wall.
- Stopping a step at such a corner: an actor standing exactly on it could be from either side, so it would need
  tolerances or more state.
- Actors with a radius: nicer to look at, but the rectangle does not use one either.

## Rationale

Text rows are readable in a scenario and small in a copied situation. Two straight parts per step are the simplest
exact way to slide. Line of sight and ways around walls are later work.
