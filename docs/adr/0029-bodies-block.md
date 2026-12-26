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
evenly, and every step looks for the bodies near it.

## Who is near (2026-12-25, issue #176)

Looking at every actor on every step took most of the tick with 200 bodies. `NearBodies` now keeps the actors in
square cells of 1.6 m and answers who is near a point, in the order the actors were added, so no result changes.
`SimActor.position` tells it about every move. With 16 actors or fewer, or a reach that spans more cells than there
are actors, it gives all of them. The size of a body must not change after the actor is added.

## Rooms (2026-12-25, issue #229)

A trade is refused when it would take either of the two out of its room. A boss that traded places at the edge of its
room was put back into it, onto the other body. Random fights found it. The price: in a passage one body wide, nobody
gets past a boss that stands at the edge of its room.
