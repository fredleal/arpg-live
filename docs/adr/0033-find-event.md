# 0033: An event for a found item

- Status: Accepted
- Date: 2026-12-25

## Context

The end of a run tells how many items were found, counted from the events of the simulation (`RunTally`), and
taking an item had no event.

## Decision

`SimEvent.Kind.FIND` says that an actor wore an item from the floor that it had not left behind: by walking over
it or with a take order. What an actor leaves behind in a swap is marked (`FloorItem.left_behind`), and taking it
back is no find.

## Alternatives considered

- Compare what the hero wears after each tick: no change in the simulation, but the counting would not come from
  events, and a swap back would count again.

## Rationale

The tick does the same as before, and events and the mark are not part of the state, so the state hash is
unchanged. Code that reads events has to skip the kinds it does not know.
