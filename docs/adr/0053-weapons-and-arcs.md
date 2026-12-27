# 0053: A weapon is data that sets the attacks of the hero

Status: Accepted
Date: 2026-12-26

## Context

In the companion prototype the normal attack hit one enemy, so fighting a group never paid (#311). The warrior and
the mage are to be weapons of the same hero, not classes, and a new way to fight should be a data file.

## Decision

A `Weapon` is a resource with a title, a normal attack and a strong attack. Before the run starts it puts those into
the numbers of the hero (`attack` and `blow`), so the simulation knows nothing of weapons and gains no state.

The shape of an attack is part of `AttackStats`. `arc_degrees` above 0 hits everyone in an arc toward the target
(`ArcRules`). The angle is one of a few whose cosine is written out, so the rules use no trigonometry. A `swing`
event tells the views where to draw it.

## Alternatives considered

- A weapon as part of the state of an actor: needed only once weapons drop and are swapped during a run.
- Any angle, with its cosine in the data: a cosine says little to who edits a weapon.
- A class for each shape, as `Ability` for enemies: one number is enough for the only new shape.

## Rationale

The attack stats already are data that recordings and snapshots keep, so a weapon adds no format of its own. The
strong attack keeps the shape of the blow: another shape for it needs a rule, when a weapon asks for one.
