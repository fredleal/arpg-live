# 0056: A weapon has a second, quick ability, and a hold leaves a break

Status: Accepted
Date: 2026-12-27

## Context

Only the strong attack used up marks (ADR 0047), and it is ready every few seconds, so most marks of the companion
ended unused (#313).

## Decision

A `Weapon` has a third attack, `quick`, with its own command and cooldown (`QuickRules`). It hits at once, in an arc
or in a line (`line_width`), may `push`, and finishes marks through the same code as a blow
(`BlowRules.finish_on`). It aims itself, at a mark it can finish first.

Finishing this often could freeze or blind an enemy again the moment it gets free. A table of reactions may
therefore set `hold_break_ticks`: after a hold or a blindness, the next one does nothing for that long.

The new state is `quick_ready` of an actor. It and the break are in the state hash only while they last.

## Alternatives considered

- A shorter cooldown of the strong attack: it would still be the only choice, and the best one.
- A player aim for the quick ability: one more thing to do with the right thumb, for a short reach.
- Only not prolonging a hold, as for bosses: a new one on the tick the old one ends holds just as well.

## Rationale

Without a table with a break, and without a `quick`, nothing changes, so other runs keep their hashes.
