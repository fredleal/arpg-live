# ADR 0043: An actor can have a side, and one place says who is a friend

- Status: Accepted
- Date: 2026-12-26

## Context

Issue #256 lets an actor fight for the hero. Until now friends were the hunters of one prey, and every other living
actor was a target. This changes what the simulation tick may target.

## Decision

- A side is a number in `ActorStats` (`side`), 0 for none. It never changes, so the state hash does not hold it.
- `AttackRules` says who is a friend. `same_side`: the sides decide when both actors have one, else the prey does.
  `allies`: both have the same side.
- Friends are passed by by arrows, blows and charges, and are whom a healer heals. Allies are also left out of
  `targets_of`, and a hunter does not go for one.

## Alternatives considered

- A field of `SimActor`, set like `prey`: scenarios, recordings, `add` commands and floors would each have to pass it.
- Leaving every friend out of `targets_of`: an attack order on a fellow hunter, obeyed today, would be ignored.

## Rationale

An actor without a side meets the same rules as before, so every committed scenario and recording keeps its result.
