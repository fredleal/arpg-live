# ADR 0025: Walls block sight, and a hunter remembers where it saw its prey

- Status: Accepted
- Date: 2026-12-24

## Context

On a floor with walls, actors noticed and hit each other through them (issue #81). The simulation tick decides both
(ADR 0017), so replays and other languages must get the same answers.

## Decision

- Two points see each other when the straight line between them stays on the floor (`FloorSight`). It is always
  measured from the same end, so the answer is the same in both directions.
- A hunter notices its prey when they see each other and the prey is within its detection distance.
- A hit, prepared or not, needs reach and sight. Until then the attacker walks.
- A hunter that had noticed its prey, and then has a wall in the way, moves to where it last noticed it, then stops.
  A prey that only gets too far away is given up at once, as before.
- That memory is in the state hash, since two runs that differ only in it continue differently.

This replaces, in ADR 0017, when a hunter gets an attack order and that it gets no order otherwise.

## Alternatives considered

- Searching also after the prey only got too far away: it changes open floors, and sight could not be the same in
  both directions if it included detection distance.
- Remembering on floors without walls too: sight is never lost there, and committed hashes would change for nothing.

## Rationale

The smallest rule that meets the issue. Floors without walls behave and hash as before.
