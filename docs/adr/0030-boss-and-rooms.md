# ADR 0030: A boss, a second attack and a room it keeps to

- Status: Accepted
- Date: 2026-12-24

## Context

The boss (issue #142) has two attacks, gets faster when badly hurt, and belongs to one room. An actor had one attack,
read from its kind, and could go anywhere.

## Decision

- A kind with a `volley` is a boss, decided in `BossRules`. The actor holds the attack it uses now (`attack`), and an
  arrow holds the attack that shot it, so that a change of attack does not change arrows in the air.
- An attack with `directions` shoots that many arrows all around when its preparation ends, whether or not the target
  is in reach. The first flies along the direction to the target when the preparation began.
- The directions come from a table of eight unit vectors, so only 0, 1, 2, 4 and 8 are allowed: the simulation uses no
  trigonometry (ADR 0015).
- `haste` applies below half of the maximum health, to speed and cooldown, not to the warnings. It is worked out from
  health, so it is no new state.
- A room is a rectangle of one actor (`Simulation.keep_in`, `room` in data). The actor stays in it. A hunter whose
  prey is outside goes back to where it started, gets its health back and gives up the attack it was preparing.
- The state hash is unchanged: all of this shows in it through positions, health and arrows.

## Alternatives considered

- A list of attacks on every actor: only the boss has more than one.
- Rooms taken from the dungeon: scenarios and test scenes have rooms without a dungeon.

## Rationale

The smallest rule that meets the issue. Runs without a boss or a room behave and hash as before.
