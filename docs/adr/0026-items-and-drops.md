# ADR 0026: Items on the floor and what the dead drop

- Status: Accepted
- Date: 2026-12-24

## Context

Loot (issue #118) adds state and randomness to the tick. Recordings made before must replay to the same state.

## Decision

- Items (`Item`) and drop tables (`DropTable`) are resources; `ActorStats` says what a kind of actor drops and
  whether it picks up.
- A dying actor draws from the run's `Rng`, with whole-number weights. An actor without drops draws nothing.
- Picking up is the last step of the tick, by distance. A swapped item waits until the actor walks away.
- Worn items are on `SimActor`: the shared `ActorStats` never changes.
- The state hash gets item lines only when there are items.

## Alternatives considered

- A chance of nothing as a decimal number: a weight is exact and the same in every language.
- Pick up only on the tick an actor comes within reach: it needs the position of the tick before for every item.
- Keep the current health when the maximum grows, and cap it when it shrinks: swapping loses health for good.

## Rationale

The rules are one new step in the tick and one in a death, and a run without loot takes the old path.
