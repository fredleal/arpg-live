# 0058: The hero attacks while it walks

Status: Accepted
Date: 2026-12-27

## Context

An attack order and a walk replace each other, so the hero stood still to fight, waiting and taking damage it could
not avoid (#323).

## Decision

`AttackStats` has `walk_percent`, `walk_ticks` and `step`, and `StrideRules` reads them in the tick. An attack with a
walking pace goes on by itself after the order of the tick, at the chosen enemy first, else the nearest. It also goes
on when the actor stands without an order. A blow with a walking pace keeps a walk going while it is prepared. A hit
with a `step` moves the attacker a little toward its target, but not into a warning (`WarningRules`) unless it walks
that way. The new state is `chosen`. Only the weapons of the prototype set these values.

## Alternatives considered

- A new order "walk and attack": every input would have to choose between two walks.
- Attacking only while a `move` is under way: the hero would stop fighting when the player lets go.
- Legs that turn apart from the body: the legs are two boxes under one body, so the body faces the enemy and they
  swing with the walk, which reads as stepping around it.

## Rationale

The numbers are data of the weapon. With all of them at 0 nothing changes, so other runs keep their hashes.
