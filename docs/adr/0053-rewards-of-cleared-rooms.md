# ADR 0053: A cleared room rewards the hero

Date: 2026-12-26

## Status

Accepted

## Context

The prototype became a dungeon (#310). Its groups stand in their rooms, so there are no waves after which to offer
a power-up, and nothing healed the hero on the way.

## Decision

The simulation knows which enemies belong to each room. A room is cleared when all of them are dead, and a room with
waves after its last wave. Each cleared room gives back a share of the hero's health and offers a power-up
(`RewardRules`, at the end of the tick). Both wait until no room is shut and no enemy sees the hero or searches for
it. Runs without `rewards` are not touched and keep their state hashes.

## Consequences

- A hero who runs on with enemies behind gets the reward only when that fight is over.
- A room with a healer or an enemy that never dies gives no reward.
