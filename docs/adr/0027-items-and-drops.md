# ADR 0027: Items on the floor and what the dead drop

- Status: Accepted
- Date: 2026-12-24 (swapping changed 2026-12-25, issue #175)

## Context

Loot (issue #118) adds state and randomness to the tick. Recordings made before must replay to the same state.

## Decision

- Items (`Item`) and drop tables (`DropTable`) are resources; `ActorStats` says what a kind of actor drops and
  whether it picks up.
- A dying actor draws from the run's `Rng`, with whole-number weights. An actor without drops draws nothing.
- Picking up is the last step of the tick, by distance, and fills only an empty place: a worse item is not worn by
  walking over it.
- Swapping is a command (`take` with the item's id), so recordings hold the player's choice. The order walks to the
  item and swaps in the walk-over reach. Ids count the items laid on the floor, so a replay gives the same ones; they
  are not part of the state hash.
- The `item` line of the state hash lost its `waits` column: nothing waits to be taken back anymore.
- Worn items are on `SimActor`: the shared `ActorStats` never changes.
- The state hash gets item lines only when there are items.

## Alternatives considered

- Wearing a better item by itself: "better" is not clear when one number rises and another falls.
- Naming the item of a `take` by its place in the list: the list changes, so a late command would take another item.
- A chance of nothing as a decimal number: a weight is exact and the same in every language.
- Pick up only on the tick an actor comes within reach: it needs the position of the tick before for every item.
- Keep the current health when the maximum grows, and cap it when it shrinks: swapping loses health for good.

## Rationale

The rules are one new step in the tick and one in a death, and a run without loot takes the old path.
