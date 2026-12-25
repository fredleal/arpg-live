# ADR 0017: Enemies decide inside the tick

- Status: Accepted; when a hunter notices its prey, and what it does after, is replaced by [0025](0025-walls-block-sight.md)
- Date: 2026-12-24

## Context

An enemy has to chase and attack by itself. A recording (issue #29) should only need the player's commands.

## Decision

- An actor can have a prey, set once by id with `Simulation.hunt`.
- Inside `step`, right before a hunter acts, the simulation gives it the normal attack order when its prey is alive
  and within its detection distance, and no order otherwise. A hunter without an attack never gets one.
  Commands sent to a hunter therefore do not last.
- The detection distance is data in `ActorStats`. Movement, reach and cooldown are the ones every actor uses.

## Alternatives considered

- An AI node that sends commands through `World`: the recording would hold enemy commands, and the rules would
  live outside `game/sim/`.
- A separate brain class per kind of enemy: there is only one behavior so far.

## Rationale

The smallest change that keeps runs repeatable. A second behavior can move the decision into its own class.
Replay and golden-image checks do not exist yet, so unit tests cover the tick.
