# 0071. Marks that cuts leave and a spin bursts

Status: accepted. Date: 2026-12-28. Issue #419.

## Context

The warrior wins most runs by walking, because the automatic cut does the damage. The test room `?scene=marks` tries
the other way round: the automatic attack leaves marks and a skill bursts them (`docs/game-design.md`, "The debt").

## Decision

- The numbers are a resource (`MarkBurst`). A run without one behaves and hashes as before.
- The marks and the drops of life are one object of the simulation (`MarkRun`), apart from the elements: an element
  mark is one, has a kind and runs out, while these are counted and stay.
- A full burst passes damage to the enemies close to it. Passed damage bursts nothing, so there is no chain.
- A drop of life is a point on the floor, not an item: it is never carried or worn, and waits while the hero is at full
  health.

## Alternatives considered

- A fourth element with a count: every reaction and sign would have to handle it.
- A drop as a potion item: it would be carried and drunk, not taken by walking near it.

## Rationale

The room has to be thrown away easily if it is not fun, so nothing of the published game reads these rules.
