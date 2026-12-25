# ADR 0032: A win is final in the simulation

- Status: Accepted
- Date: 2026-12-25

## Context

`Outcome` was worked out from the state of the moment, so a hero who had won could still be killed, or leave the exit,
and then had not won. Only the scene stopped the run (issue #189).

## Decision

- At the end of each tick the simulation remembers a win of actor 1, the hero (`Simulation.winner`, set by
  `Outcome.settle`). `Outcome.of` then answers `won`, whatever happens later.
- The winner is made invincible: hits still happen, with `damage` 0.
- Without an exit, a hero alone in the run has had nothing to win, so nothing is remembered.
- The state hash is unchanged: the winner follows from the run up to then.

## Alternatives considered

- Stop the simulation at a win: enemies, arrows and replays would freeze.
- Keep it in the scene: scenarios and replays would still allow a winner to lose.

## Rationale

The smallest rule that holds everywhere the simulation runs.
