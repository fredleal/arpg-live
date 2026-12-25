# ADR 0024: Attacks with a preparation time

- Status: Accepted
- Date: 2026-12-25

## Context

The brute (issue #85) announces its hit, so that a player who moves can dodge it. Every attack so far hits in the tick
in which it is allowed, and recordings made before must replay to the same state.

## Decision

- `AttackStats.prepare_ticks` is the time between the start of an attack and its hit; 0 hits at once, as before.
- The preparing actor does nothing else: it keeps the orders it receives and obeys them afterwards.
- Reach is checked again at the end. Out of reach means no hit and no event.
- The cooldown counts from the end, hit or miss, so there is a moment to strike back.
- The death of the attacker or the target, or a developer teleport of the attacker, cancels the preparation.
- A `prepare` event reports the start. Scenes draw the warning from the state of the actor.
- The state hash is unchanged: the preparation shows in it through positions and health.

## Alternatives considered

- Cooldown from the start of the preparation: with a long preparation the next one could start right after the hit.
- Cancel the preparation on a new order: the attacker could then feint, and it would not be committed.

## Rationale

The rule is two fields on the actor and one step in the tick, and an attack without preparation takes the old path.
