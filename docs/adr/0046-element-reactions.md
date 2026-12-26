# 0046: Elements leave marks, and a finisher sets off their reaction

Status: Accepted
Date: 2026-12-26

## Context

The companion prepares and the hero finishes (`docs/game-design.md`). The simulation needs marks, six reactions and
their data, without changing any run that has no elements.

## Decision

- An element is a field of an attack. The reactions are one `ReactionTable` of the run, and without a table elements
  do nothing. The table is part of the run data, so scenarios and recordings carry it.
- The blow is the only finisher. It never leaves a mark. All its hits land first, then the reactions.
- The state of the elements lives in `ElementState` per actor, and `ElementRules` is asked at the start of its turn.
- Everything lasts until a tick. Only what has not run out is hashed, so old hashes stay.
- Bosses (actors with a volley) have their freeze, stun and blindness cut to a limit, and not prolonged.

## Alternatives considered

- Default numbers in the code: a scenario would not show what it depends on, and a runner in another language
  would need them too.
- Every ability that hits can finish: the player could not choose the moment, which is the point of the game.

## Rationale

A new finishing ability has to call `ElementRules` as `BlowRules` does, and be kept from leaving a mark in
`StrikeRules.damage`. A new effect is a new case in `ElementRules.set_off`.
