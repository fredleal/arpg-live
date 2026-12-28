class_name Guard
extends RefCounted
## One parry of an actor, as plain data (`GuardRules`).

## The skill that raised it, for its numbers.
var skill: ParrySkill
## The middle of the half it covers, of length 1.
var way: Vector2
## The last tick it is up.
var end: int
## Whether it has answered a hit already.
var spent: bool
## A hit was parried in this tick. The answer waits for its end.
var struck: bool
