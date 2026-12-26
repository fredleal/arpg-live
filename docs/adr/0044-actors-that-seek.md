# ADR 0044: An actor can choose its own prey

- Status: Accepted
- Date: 2026-12-26

## Context

`HuntRules` starts from `SimActor.prey`, one id set at the start. A companion has to pick a target again and again
(issue #259). This changes the simulation tick.

## Decision

- `ActorStats.seeks` says that an actor chooses. `TargetRules` then sets its `prey` before the actor acts, and all
  other rules read `prey` as before.
- It takes the nearest enemy it notices, from `NearBodies`, the lowest id on a tie, and keeps it while it notices it.
  An enemy is anybody it is not allied with, as in `Simulation.targets_of`.
- The state hash gets a `chooses` line, only for actors that seek.

## Alternatives considered

- A field of `SimActor`, set like `prey`: scenarios, recordings, `add` commands and floors would each have to pass it.
- Choosing inside `HuntRules`: the boss and room rules read `prey` earlier in the tick.
- Always the nearest one: between two enemies it would turn back and forth.

## Rationale

Actors without `seeks` meet the same rules as before, so every committed scenario and recording keeps its result.
