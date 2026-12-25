# 0030: A hunter checks its line of sight only when the answer matters

- Status: Accepted
- Date: 2026-12-24

## Context

Every hunter traced a line to its prey on every tick, also from the other side of a dungeon. That was about three
quarters of the time of a tick there, and 200 robot dungeons did not fit in CI.

## Decision

`HuntRules` asks for the line of sight only when the prey is within `detection`, or the hunter saw it on the tick
before. In every other case the answer changed nothing.

## Consequences

The state after each tick is the same as before: the final hashes of 200 robot dungeons did not change. A new kind of
hunter that needs sight beyond `detection` must change this condition.

## Alternatives considered

Playing fewer dungeons, which the issue does not allow. A cache of sight lines, which adds state to the simulation.

## Rationale

It is two lines, it changes no result and it also makes the game itself do less work.
