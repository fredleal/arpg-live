# 0057: Attacks can be walked out of

- Status: Accepted
- Date: 2026-12-27

## Context

In the companion prototype the common enemy hit at once and walked as fast as the hero, so only the dash avoided it
(#322). Enemies are to be fragile and dangerous, and walking is to avoid them.

## Decision

- `AttackStats.recover_ticks`: after a prepared attack ends, hit or miss, the attacker stands that long.
- `AttackStats.locks_aim`: the arrow flies along the aim taken when the preparation began.
- `Simulation.close_attackers`: at most that many close attacks are prepared against one prey. `CloseTurns` gives the
  turns to the nearest ready hunters and puts the others on a ring around the prey. It keeps no state.
- All three were 0 or false outside the prototype. Since #332 the dungeons of the published game use them too.

## Alternatives considered

- A queue of who is next, kept in the state: fairer, but more state to save, hash and end at every death.
- Hunters in the order of their ids: an enemy far away could hold a turn that a near one needs.

## Rationale

A hunter with abilities (the boss) never waits, though its close attack counts against the others, so it can be a
third one. A frozen, stunned or blinded hunter takes no turn.

Who goes next follows from where the enemies stand and their cooldowns, which a player can see. One that just
attacked is not ready, so the next nearest goes.

## Consequences

Two enemies at almost the same distance can swap places in the ranking while both walk in.
