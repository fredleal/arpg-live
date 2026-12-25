# ADR 0036: Rarities and bonuses of items

- Status: Accepted
- Date: 2026-12-25 (issue #180)

## Context

Two drops of the same item were the same. Bonuses add randomness to the tick and state to the hash, and recordings
made before must replay to the same state.

## Decision

- A drop table may point to `RarityRules` (`features/loot/rarity.tres`): weights for common, magic and rare (0, 1
  and 2 bonuses) and a range per kind of bonus. A table without them draws as before.
- After the item, the run's `Rng` draws the rarity, then for each bonus its kind (among those left) and its amount.
- A bonus is a kind and a whole number (centimeters for speed and reach, percent for attack speed), kept on a copy
  of the item. The shared resource never changes.
- Recordings and saves write the rules and the bonuses. The save is version 4.
- The state hash gets one `bonus` line under an item for each bonus, so a run without them keeps its hash.
- Armor takes from each hit, which still does at least 1. Attack speed shortens the cooldown, not the preparation.

## Alternatives considered

- One resource per variant: too many files, and the amounts would not come from the seed.
- Decimal amounts: rounding can differ between languages that compute the hash.
- Bonuses that multiply damage or health: harder to compare on the floor.

## Rationale

The draw is one more step after the old one, and old data takes the old path.
