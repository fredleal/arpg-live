# ADR 0028: Arrows that travel, and one class per kind of hunter

- Status: Accepted
- Date: 2026-12-24

## Context

The archer (issue #86) attacks from far away. Its attack must be dodgeable, and the simulation had only hits that
land on their target.

## Decision

- An attack with `arrow_speed` above 0 launches an arrow instead of hitting. Its range is the attack's `reach`.
- An arrow is its archer, its position and the point where its range ends. It flies straight in the tick, after the
  commands and before the actors (`ArrowRules`). Damage and speed are read from the archer's data.
- There are no factions: an arrow spares the actors that hunt the same prey as its archer.
- `HuntRules` decides what a hunter notices. What it does then is in the class of its kind: `ChaserRules`, or
  `ArcherRules` for an actor with a `keep_distance`.
- Arrows are in the state hash. Runs without arrows keep their hash.

## Alternatives considered

- A hit delayed by the distance: it could not be dodged, and nothing could stand in the way.
- A side as data on every actor: nothing else needs it yet.
- A kind as data on every actor: `keep_distance` already tells the two kinds apart.

## Rationale

The smallest rule that meets the issue. Actors stay points, with one fixed radius for what an arrow touches.
