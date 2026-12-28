# 0069: A weapon can change a skill

Status: Accepted
Date: 2026-12-28

## Context

Each class has a rare weapon that changes how one of its skills works (#375). A new one should be data.

## Decision

An `Item` can carry a `skill`: a variant of a skill, as its own `.tres` file in `game/features/loot/skills`. While the
weapon is worn, it is used in place of the skill with the same command name (`Item.skill_of`). Data and the state hash
name it by its file name. The skill classes gained optional numbers: a `stun` for the chain and a `burst` for the vortex,
which hits on the last tick of the pull, before it pulls.

A rare weapon has two bonuses of its own, to which a draw adds nothing, and only chests give it.

## Alternatives considered

- Modifiers on skills, added up like the numbers of an actor: every skill would have to ask for each of its numbers.
- A copy of the hero's stats with another list of skills on each swap: two copies to keep, hash and save.

## Rationale

The simulation gains no state: what a skill does follows from what is worn, which is already hashed and saved.
