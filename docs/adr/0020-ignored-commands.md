# ADR 0020: The simulation reports ignored commands

- Status: Accepted
- Date: 2026-12-24

## Context

The robot fights count the commands the simulation ignores and why (issue #60). It ignored them in silence.

## Decision

`CommandRules` decides in the tick whether a command is ignored. `Simulation.ignored` lists the ignored commands of
the last tick with their reasons. It is not state: it is not hashed, recorded or read by any rule.

## Alternatives considered

- A `SimEvent` for each ignored command.
- Robots that guess the reason before they send a command.

## Rationale

Events say what happened in the game, and scenarios and the scene read all of them. A second copy of the rules in
the robots could disagree with the ones the game uses.
