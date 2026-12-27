# 0063: Skills can leave zones on the floor

Status: Accepted
Date: 2026-12-27

## Context

The mage (#351) leaves burning ground and ice, pulls for a second and calls a meteor that falls later. Until now
every effect of an ability happened at once or was state of the actor that used it.

## Decision

The simulation holds `zones`: a place, a radius, the ticks it acts and what it does (`ZoneRules`). They act after
the arrows and before the actors, from the tick after they were left. An actor keeps `slowed_until` and
`slow_percent`, which only scale its walk. Both are in the state hash, only while there is one, and in the snapshot.
A charged attack with a `burst_radius` is a bolt, and its `burn_ticks` leave a zone. The new skills report one
`spell` event with what it was.

## Alternatives considered

- A state for each skill on its user: four places to tick, hash and draw.
- Zones as actors: they would be targets, block the way and take part in every rule about actors.

## Rationale

One list serves the four effects, and runs without zones keep their hash and their recordings.
