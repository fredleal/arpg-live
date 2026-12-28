# 0067. A parry and the stun of a skill

Date: 2026-12-27. Status: accepted.

## Context

The warrior gets a parry and an earthquake (issue #346). A parry stops hits of melee, arrows and charges, and answers
the attacker, which may be in the middle of its hit.

## Decision

`StrikeRules.damage` asks `GuardRules.blocks` with where the hit comes from: the attacker, or the back of an arrow,
which then stops and does not burst. The answer (the stun and the wait given back) comes in `GuardRules.settle`, after
all actors have acted. The stun of a skill uses `shocked_until`, so it holds also in a run without elements, and a boss
keeps `stun_free_at`. Burns and reactions are not hits and pass the guard.
The player does not aim the parry: it finds the next hit by itself. Without an aim in the command, the guard faces
the next hit on its way (`IncomingRules`: preparations, runs and arrows).

## Alternatives considered

- Stun at once: a charger stunned inside its own run loses its `Charge` while the run still reads it.
- A state of its own for stuns: a second meaning of "stunned" for every rule that asks who is held.

## Rationale

One place decides whether a hit is stopped, and runs without a guard or a skill stun keep their hash.
