# 0048: Power-ups are offered by the rules, and the run stands still for the choice

Status: Accepted
Date: 2026-12-26

## Context

During a run the player picks one of three upgrades (`docs/game-design.md`). A recording has to hold the choice, and
runs without power-ups must keep their hash.

## Decision

- The cards and the ticks of the offers are a `PowerUpDeck` of the run, carried by scenarios and recordings.
- While cards are offered `Simulation.step` does not advance the tick, so nothing that lasts until a tick runs out.
  The choice is a command of the next tick. `World` does not record what is ignored meanwhile.
- A card that changes a number adds a modifier. A card that changes the play is a case in `PowerUpRules`.
- The companion is any other actor on the side of the hero.

## Alternatives considered

- Pausing in the scene: a robot or a replay could go on without a choice.
- Ticks that go by without anything happening: every timer is a tick, so marks and cooldowns would run out.

## Consequences

Waves can make an offer between them with `PowerUpRules.offer` instead of a tick of the deck.
