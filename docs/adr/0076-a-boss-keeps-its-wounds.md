# 0076. A boss keeps its wounds for five seconds

Status: accepted. Date: 2026-12-29.

## Context

A boss whose prey leaves its room went home and was unhurt in the same tick. That was cheap while the fight took 12
seconds. Since ADR 0075 it takes 40 to 60, and one step back through the door undid all of it: a robot had the boss at
43 of 1200 when it stepped out to dodge.

## Decision

- The boss still goes home at once. It gets its health back, and its first half, only after the hero was out for 5
  seconds without a break (`BossRules.GRACE`).
- While the hero is out no hit hurts it, as in the middle of its change.
- `SimActor.left_at` holds the tick at which the hero left. It is in the snapshot and, only while a hurt boss waits, in the hash.

## Consequences

- A dodge through the door costs nothing. Leaving to rest or to shoot from outside still does not work.
- The same holds for an elite with a room of its own.

## Alternatives considered

- Shutting the door when the fight begins: it needs a door in every room of an exit, and takes away the way out.
- Healing little by little while the hero is out: harder to read, and hits from outside would count.
- Letting hits from outside land and giving that health back: a last hit would kill it before it does.

## Rationale

It removes the punishment for one step and keeps the reason of the old rule.
