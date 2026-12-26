# 0046. The abilities of an actor are a list

Date: 2026-12-26. Status: accepted.

## Context

Each ability was its own field in `ActorStats`, and `HuntRules` chose the behavior of an enemy by
asking which field was filled. A new ability changed many files (issue #260).

## Decision

`ActorStats.abilities` holds `Ability` resources. The class of an ability says what its actor does
while it notices its prey, and the first of the list decides. An actor without any fights: it goes
for its prey and keeps its `keep_distance`. `volley` and `heal` stay as names to read and set the
abilities of those kinds, so scenarios, recordings and views do not change.

## Consequences

- A new way of hunting is one class and one data file.
- The dash and the blow are not in the list yet: their commands, cooldowns and state hash follow.
- Scenario and recording JSON cannot name a new ability, so a run with one does not replay yet.
