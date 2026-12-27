# 0062. The chain and the spin of the warrior

Date: 2026-12-27

## Status

Accepted

## Context

The warrior gathers enemies with a chain and bursts them with a spin (#345). Both change what happens in a tick:
actors are moved by force, and one skill lasts longer than the tick of its command.

## Decision

- Two abilities on command (ADR 0059), `ChainSkill` and `SpinSkill`, with their numbers in
  `features/abilities/*.tres`.
- The chain pulls at once, along straight lines that stop before a wall. A free spot next to the goal is taken
  only when the goal sees it. So there is no pull under way to keep, and nobody goes through a wall.
- "Heavy" is more full health than `heavy_health`, and a boss is one with a volley. Who is held fast against a push
  (`QuickRules.is_held_fast`) is not pulled either.
- Who is pulled or pushed gives up what it was preparing, and a `yank` event says so. The checks of the robot
  fights would otherwise see a preparing attacker move.
- The spin keeps only the tick it began (`SimActor.spin_start`). Its user may walk, and starts no other strike.
  A dash ends it, as it ends a blow.

## Consequences

The state hash has a `spin` line while one is under way. Dungeon runs of the simple robot change, as it uses both.
