# 0068: Rooms mix a crowd with threats, and rests follow them

Status: Accepted
Date: 2026-12-27

## Context

All rooms held a few enemies of one kind, so every hit felt the same (#347). A common room should ask the player to
gather a crowd and watch a threat, and a small room should follow it.

## Decision

A floor may have a `RoomMix` (`floors.tres`). The rooms are ordered by how far it is to walk from the start. The
first may be an opening room with a few weak enemies; after it a common room and a rest take turns. The seed draws
the numbers of each. `Dungeon.threats` says how many of the last enemies of a group are threats, which take the other
kinds of the floor in turn; a healer only joins two or more. The weak kind takes the damage of its floor but not its
health, so that it always falls to one or two hits. The threats take a percent of their own on top of that of the
floor, so the boss is not changed. Three close attacks may be prepared at once, up from two.

Without a mix, a dungeon is made as before.

## Alternatives considered

- Rest rooms by the area of the room: "large" would then depend on the shapes, and a large room could be empty.
- A higher `health_percent` of the floor for the threats: it also makes the boss much tougher.

## Rationale

The floors are trees, so "after" can only be the order of the walk, which needs no new state: it is computed from the
dungeon again where it is needed. Recordings hold every actor, so old ones replay as before.
