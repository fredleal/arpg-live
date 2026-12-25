class_name Dash
extends RefCounted
## The last dash of one actor, under way or over.

## Length 1.
var way: Vector2
## The last tick of the dash.
var end: int
## The first tick on which the next one is allowed.
var ready: int
## Where the actor was before the dash and after each of its ticks.
var trail: Array[Vector2] = []
