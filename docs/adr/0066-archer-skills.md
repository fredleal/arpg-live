# 0066. The archer's arrows and skills

Date: 2026-12-27. Status: accepted.

## Context

The archer (issue #350) fights from far and on the move. It needs arrows that go through enemies, a trap, a jump back
and arrows that fall for a while. Each changes the simulation tick.

## Decision

- An arrow remembers whom it has gone through. `AttackStats.pierce` is how many weak enemies it passes (`-1`: all), and
  `pierce_health` says who is weak. A charged attack with an `arrow_speed` is such an arrow, not a line that hits at once.
- A snare holds with `SimActor.snared_until`: the actor does nothing until then. It springs when it is used.
- A rain of arrows is a zone on the floor (`Zone.Kind.RAIN`, ADR 0065), which `ZoneRules.act` ticks after the arrows, so
  that it goes on whatever its caller does.
- An area skill that strikes is ignored while no enemy is in reach of any aim, also when it is aimed: a mouse and a stick
  always aim, and the skill would be spent on an empty floor. With an enemy near it goes where the player points.
- A leap is a dash with its own numbers (`Dash.stats`), so nothing hits in the air. It leaves the roll's wait alone.
- Turns of a fan are cosines and sines in the data: the simulation uses no trigonometry.
- A `hit` event says which attack it was (`SimEvent.used`), so that `AreaTrial` can count what each cast reached.

## Alternatives considered

- The frozen mark of the elements for the trap: it would look like ice and react like it.
- One arrow for each enemy in the line, all at once: a player could not see it fly or walk out of its way.
- A trap that waits for someone to step on it: one more state, and the hit would not come when it is asked for.

## Rationale

New state is hashed only while it is in use, so runs without an archer keep their hash.
