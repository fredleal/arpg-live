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
  corner is out of sight. A new move order to the same tile keeps them. They are not in the state hash: they follow
  from the run so far.
- At most 8 ways are searched in one tick, for all actors together, in the order they act. An actor with no search
  left follows the way it has while its next corner is in sight, and otherwise waits where it is (issue #112).
- The limit is for the way an actor walks. The length of a way that a trade of places compares (ADR 0029) is not
  counted.
- With up to 256 corners, they are joined when the first actor is put on the floor, so no tick has to do it. A
  floor with more, which a pasted situation can hold, joins each corner when a search first gets to it.

## Alternatives considered

- A* over tiles, then smoothing: simple, but not always the shortest way, and it zigzags without the smoothing.
- A navigation server or `AStar2D` of the engine: less code, but its ties are the engine's, and the simulation runs
  without it (ADR 0015).
- A flow field per destination: cheap for many hunters of one prey, but the bench ring has 50 different prey.

## Rationale

Shortest ways in a floor of tiles only turn at wall corners, so the search is small, exact and never zigzags. What
each corner sees is computed once. Joining all of them costs the square of the corners. A search
still tries every corner from the start, so floors with many more corners than a room has may need a better index.

The limit on searches is a rule of the game, because it can change where an actor is: another language must apply
it too. It exists because 50 actors that all need a way in the same tick took longer than a frame. A fight with at
most 8 searches in every tick, such as the wall scenarios and the recordings, goes as before. The price: with more,
some actors start a few ticks later, and if the demand stayed above 8 for long, the last ones in order would get new
ways least often.
