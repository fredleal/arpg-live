# 0059. Abilities on command are part of the list

Date: 2026-12-27. Status: accepted.

## Context

ADR 0046 put the ways of hunting into `ActorStats.abilities`. The dash, the blow and the quick ability stayed apart,
each with its own command and its own branch in the rules (issue #293). A bar with four skills cannot be built that
way (issue #342).

## Decision

`CommandAbility` is an `Ability` that an actor uses on command. It says why a command is ignored, what a use does,
what goes on in later ticks and what it adds to the state hash. One command kind, `USE`, names it. Its `rank` fixes
the order in which abilities go on and are hashed, so for the three of the hero the order of the list does not change
a run. Other abilities share the last rank and keep the order of the list. `dash`, `blow`
and `quick` stay as names to read and set, and as keys in scenarios and recordings. Data names any other ability
by the name of a file in a fixed folder (`AbilityBook`), never by a path.

## Alternatives considered

- A table in code from a name to a resource: a new ability would change a third file.
- One table of cooldowns for all abilities: it changes what the three of the hero keep, and what reads it.

## Rationale

No rule changes, and every recording keeps its hash. A recording holds only the name of an ability, so a change to
its data file changes the replay, as a change to the rules does.
