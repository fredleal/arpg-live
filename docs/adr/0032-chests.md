# ADR 0032: Chests are not bodies, and their guards are a list of actors

- Status: Accepted
- Date: 2026-12-25

## Context

Issue #187 adds chests in rooms off the way to the exit, shut while an enemy of their room is alive. This adds an order
to the simulation tick.

## Decision

- A chest lists the ids of its guards. Enemies leave their rooms to chase, so where they stand says nothing.
- A chest is plain data beside the actors, not an actor and not a body: it cannot block a way.
- `open` is an order like `take`: the actor walks into reach and the simulation decides.
- Chests are placed after everything else of a dungeon, so the floor and the enemies of a seed are unchanged.

## Consequences

A run without chests keeps its state hash. A run of a dungeon now has chests, so its hash differs from before.
