# 0063. Controls on three devices

Date: 2026-12-27. Status: accepted.

## Context

The base version needs every action to be comfortable on a gamepad, mouse and keyboard, and two thumbs (issue #343).

## Decision

Devices only send commands. A thumb dragged on the left presses the same `move_*` actions as the left stick. The
aim of a skill and of a charged attack comes from `AimRules`: the centre of the group near where the player points.
Without a direction it is the nearest group. When nobody is on the side that the player points to, a skill goes to that
side all the same: the player chose it. A press up to 9 ticks (150 ms) before its action can start is kept by `HeroOrders`,
which sends the command once `CommandRules` would obey it. The old blow and stab lose their buttons in the published
game; their rules and the companion prototype stay.

## Alternatives considered

- A press buffer in the simulation: it would change the state hash and every recording, and robots do not press early.
- A second walking code path for touch: two ways to keep in step.
- Keeping the buttons of the blow and the stab: the decided mapping gives their keys to the skills and the potion.
- `dash.tscn` with its button moved inside `dungeon_game.tscn`, instead of the copy `dungeon_dash.tscn`: the web export
  writes `anchors_preset` for such a node again in every scene that holds the dungeon, and the button goes back to the
  corner, over ATTACK.

## Rationale

The rules and recordings stay as they are: a recording holds only what was obeyed or ignored, from any device.
