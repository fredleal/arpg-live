# ADR 0050: The companion is not an actor

- Status: Accepted
- Date: 2026-12-26

## Context

The hero has one companion that fights by itself. It is never a target and never dies (`docs/game-design.md`).

## Decision

The `Simulation` holds it beside the actors, as a `SimActor` with id 0 that is not in the list of actors.
`CompanionRules` moves it and lets it act in each tick, after the arrows and before the actors. It reuses the
walking, the line of sight, the elements and the heal of the actors. Its shield is part of the hero's state.

## Alternatives considered

- An actor that is marked as untouchable: every rule that looks for targets, bodies or a winner would need the
  exception, and a rule added later could forget it.
- Only drawing it, with the hits made by the hero: it could not be behind a wall or out of reach.

## Rationale

The power-ups for companions (ADR 0048) count it as one.

What is not in the list cannot be targeted, hit or bumped into. Code that asks for the actor of an event must
know that id 0 is the companion.
