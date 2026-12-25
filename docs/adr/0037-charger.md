# ADR 0037: A charger: a prepared attack that is a run

- Status: Accepted
- Date: 2026-12-25

## Context

The charger (issue #181) aims, runs along a lane, hits those in the way and is stunned by a wall. Every attack so far
acts in one tick.

## Decision

- An attack with `charge_speed` above 0 is prepared as usual (ADR 0024). The lane is set when the preparation begins:
  along the aim, as far as `reach`, cut where the floor or the room of the charger ends.
- When the preparation ends the actor runs to the end of the lane, and does nothing else until then. `ChargerRules`
  has the run and the stun; `ChaserRules` still decides how it closes in.
- The run goes through bodies and hits each actor it comes to once, except those that hunt the same prey. At its end
  the charger takes the nearest free spot (`PlaceRules`).
- A lane that was cut ends in a stun of `stun_ticks`, with a `stun` event. A lane of full length does not.
- A death, a developer teleport and a boss going home end a run or a stun.
- Runs and stuns are in the state hash. A run without them keeps its hash.

## Alternatives considered

- Search for walls at every step: the floor does not change, so the end can be found once, and it draws the warning.
- A projectile that carries the actor: an arrow hits only the first in its way, and has no body.
- Stop before the first body: a charger that one ally can block is no threat.

## Rationale

It reuses the prepared attack, so aiming, dodging and the warning work as for the brute.
