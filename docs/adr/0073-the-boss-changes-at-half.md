# 0073. The boss changes at half of its health

Status: accepted. Date: 2026-12-29. Issue #421.

## Context

The boss died in 10 to 16 seconds and was easier than the fights before it.

## Decision

- The change is part of the volley ability, as data: how long it takes and the attack it adds. It happens on the hit
  that leaves the boss below half, inside the tick, so that a second hit of the same tick does not land.
- A boss that changes neither acts nor loses health. `changed_until` is in the snapshot and, only once set, in the state
  hash, so that other runs keep their hash.
- `inner_reach` makes a prepared hit miss who is close: the ring is an ordinary attack with a safe middle.
- A step is cut short by the room of the walker before bodies are looked at. Before, the room pushed a walker back after
  that, which could push it into a body. The random fights of this change reached that older fault.

## Consequences

- A hit on a changing boss shows 0 damage.
- A walker at the edge of its room now goes around a body there instead of into it.

## Alternatives considered

- A new ability class for the second half: a boss already has one that makes it a boss.
- The developer flag `invincible`: it says something else and a command can turn it off.

## Rationale

Numbers and the new attack stay in `boss.tres`, and the rules gain one moment and one kind of miss.
