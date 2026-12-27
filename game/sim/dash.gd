class_name Dash
extends RefCounted
## The last dash of one actor, under way or over.

## The numbers of a leap (`ShotSkill`), or null for the dash of its actor.
var stats: DashStats
## Length 1.
var way: Vector2
## The last tick of the dash.
var end: int
## The first tick on which the next one is allowed.
var ready: int
## Where the actor was before the dash and after each of its ticks.
var trail: Array[Vector2] = []
