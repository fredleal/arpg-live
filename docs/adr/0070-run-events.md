# 0070. Events that the seed draws for a run

Status: accepted. Date: 2026-12-28. Issue #358.

## Context

No two runs should tell the same story: each run draws 2 or 3 of six events (`docs/base-version.md`).

## Decision

- An event is data (`RunEvent`), and `events.tres` lists those a run can draw from.
- The draw and the choice of rooms have their own streams of `Rng`, so that the dungeon and the loot of a seed stay as
  they were.
- What waits and what happened on a floor is part of the simulation (`RunEventState`): it is in the state hash, the
  recording and the snapshot. A run without events has the hash it had before.
- An event waits in a room that a shortest way to the exit enters, and happens when the hero is in it.
- What an event does to the floor below goes on with the hero in `Descent`. The extra enemies are copies of enemies that
  are there, added after the floor is filled.

## Consequences

- A hero who takes another way can miss an event.
- With fewer events than the draw asks for, a run gets all of them: until there are more, every run has the bell.

## Alternatives considered

- Drawing the events from the run's own stream of `Rng`: the dungeons and drops of every seed would change.
- Extra enemies by raising the numbers the dungeon is generated from: the floor below would have another layout.

## Rationale

State in the simulation and data in `.tres` files keep replays and kept runs exact, and the next five events small.
