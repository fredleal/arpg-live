# ADR 0049: A room is shut by turning the tiles around it into wall

- Status: Accepted
- Date: 2026-12-26

## Context

Some rooms shut behind the hero and release waves. Walking, sight, arrows, dashes, charges and arrivals must all
stop at a shut door.

## Decision

- `WaveRules` runs after the actors act. It shuts a room by replacing the `FloorMap` with one in which the floor
  tiles around the room are wall, and opens it the same way. `Simulation.routes` builds the ways again for a new
  map, and walkers search their way again.
- It waits until no living body touches one of those tiles, so nobody is caught in a wall.
- An enemy of a wave hunts the hero, and goes to where the hero is when it has not noticed them.

## Alternatives considered

- A door as its own obstacle: every rule that asks about walls would have to ask about doors too.
- Keeping the hero in `SimActor.room`: it holds the hero in, but not enemies out, and arrows would pass.

## Rationale

One change to the floor covers every rule that already stops at walls, and the view of the floor draws it.
A run without rooms with waves does nothing new, so every recording keeps its hash. Shutting and opening searches
the floor again, which is rare enough to pay for.
