# 0061. Four skills on a bar

Date: 2026-12-27. Status: accepted.

## Context

The base version gives each class four skills (issue #342). Basic hits bring them back sooner, the fourth fills with
defeated enemies, and the first run opens them floor by floor.

## Decision

`ActorStats.skills` lists the `CommandAbility` of each slot. A `SKILL` command names a slot, and from there goes the
same way as `USE` (ADR 0059). The state that skills need is on the actor: the cooldowns in `ready_at`, the charge in
`filled` and the open slots in `open_skills`. `SkillRules` takes `hit_refund_ticks` off the four cooldowns when the
basic attack lands, once on a tick, and counts each defeat of an enemy. The hash has no line for a full bar with all
open, so older recordings keep their hash. `Descent` takes the charge down and opens one more slot on each floor.
The game locks them only until a run has been won or lost (`SkillLocks`).

The classes bring their own skills later. Until then the four are one stand-in class, `NovaSkill`.

## Alternatives considered

- Slots as a number inside each ability: two classes could not put the same skill in another slot.
- One charge for each skill: only the fourth fills. A table can replace `filled` when a class needs two.
- Locks in the data of each floor: the game would have to know on every floor whether this is the first run.

## Rationale

A new skill is one class and one data file, and its icon is a picture of the same name. Nothing that has no skills
changes, so enemies, the companion and older recordings are as before.
