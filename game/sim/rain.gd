class_name Rain
extends RefCounted
## Arrows falling on one place, as plain data (`RainRules`).

var at: Vector2
## The tick it began, and the last tick of it.
var since: int
var until: int
var skill: RainSkill
