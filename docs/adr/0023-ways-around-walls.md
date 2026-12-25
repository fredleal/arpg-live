# ADR 0023: Ways around walls turn at their corners

- Status: Accepted
- Date: 2026-12-24

## Context

Actors on a floor with walls (ADR 0022) stopped at the first wall in their way (issue #80). The way they take is part
of the rules, so replays and other languages must get the same one.

## Decision

- With a clear straight line to where it goes, an actor walks as before. The line may touch walls; a part inside one
  shorter than 1 mm is float rounding (`FloorSight`).
- Otherwise A* searches the corners of the walls, joined where they see each other (`PathFinder`). A corner is a
  grid point with exactly one wall among its four tiles. Ties go to the first corner by row, then by column.
- A destination in another part of the floor becomes the closest point of the walker's part (`FloorRoutes`).
- The corners to pass are kept in the actor and searched again only when the destination changes tile or the next
  corner is out of sight. They are not in the state hash: they follow from the run so far.

## Alternatives considered

- A* over tiles, then smoothing: simple, but not always the shortest way, and it zigzags without the smoothing.
- A navigation server or `AStar2D` of the engine: less code, but its ties are the engine's, and the simulation runs
  without it (ADR 0015).
- A flow field per destination: cheap for many hunters of one prey, but the bench ring has 50 different prey.

## Rationale

Shortest ways in a floor of tiles only turn at wall corners, so the search is small, exact and never zigzags. What
each corner sees is computed once, when first needed. A search still tries every corner from the start, so floors
with many more corners than a room has may need a better index.
