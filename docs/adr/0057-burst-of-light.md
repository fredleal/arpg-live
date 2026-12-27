# ADR 0057: The healer's shield bursts as light

- Status: Accepted
- Date: 2026-12-27

## Context

The healer of the companion prototype leaves no mark, so its runs had no reactions and were the longest. Its player
only lived longer.

## Decision

A companion may have a burst of light, as numbers of `CompanionStats`. A blow, spell or quick ability of the hero that
hits spends the whole shield on it (`LightRules`). It counts as a reaction on the end screen and has its own event,
look and sound. A part of each heal goes to the shield also while the hero is hurt.

## Alternatives considered

- A `Reaction` with a new effect: a reaction is what two elements do on a mark, and the light has neither.
- Keeping the shield as extra damage of the blow as well: the same shield would be spent twice.
- Leaving the shield to grow only at full health: a hero with a shield would never be hurt, so the burst could
  never heal.

## Rationale

The shield is already the state that the healer prepares, so no new state is needed: the hash and the snapshot of a
run already hold it. A companion without a burst behaves as before.
