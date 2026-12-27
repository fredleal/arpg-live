# ADR 0038: Potions are items that are carried, and drinking is a command

- Status: Accepted
- Date: 2026-12-25

## Context

Issue #179 adds potions that enemies drop and the player drinks. This adds a command and state to the simulation tick.

## Decision

- A potion is an `Item` of its own kind, so the drop tables, the floor and the data formats work for it unchanged.
  It is never worn.
- An actor keeps the number it carries and the potion it took last. Walking over one fills it up to `carry`.
- `drink` is a command that is not an order: it takes effect in its tick and the order goes on.
- With no potion or with full health the command is ignored, with its reason, like any command that does nothing.
- The state hash gets a `potions` line only for an actor that carries some.
- The hero takes its potions down to the next floor (issue #333). A recording of that floor lists them as `carries`
  of the actor.

## Alternatives considered

- A `Potion` resource beside `Item`: the drop tables, the floor and the markers would each need a second path.
- A fifth order: drinking would stop a walk or an attack.
- Drinking by itself at low health: the issue wants the player to decide.

## Rationale

A run without potions keeps its state hash. Dungeon runs change, because enemies now drop potions.
