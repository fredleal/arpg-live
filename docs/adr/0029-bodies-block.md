# ADR 0029: Bodies block, and nobody is pushed

- Status: Accepted
- Date: 2026-12-24

## Context

Hunters of one prey stood in the same spot (issue #84). Actors now have a size, and where they can be is part of the
rules, so replays and other languages must get the same result.

## Decision

- A step, a teleport or a new actor never makes two living bodies overlap by more than 0.05 m (`BodyRules`,
  and `PlaceRules` for where a new or teleported one fits).
  Actors are handled one at a time, in the order they were added.
- A blocked walker steps along the side of the body in the way, and turns back at most once until it walks straight.
- Where it cannot get around, it may trade places with that body. This is how a one-tile corridor resolves.

## Alternatives considered

- Pushing bodies apart after all have moved: it looks softer, but a crowd against a wall cannot always be solved, so
  the limit would not hold, and it moves actors that are preparing an attack.
- Steering forces: smoother, with no limit on the overlap.

## Rationale

Checking each change before it happens keeps the limit by construction, and nobody can be pushed into a wall. The
price: a trade is a visible jump of up to two radii, a crowd stops as soon as it is in reach instead of spreading
evenly, and every step looks at every actor.
