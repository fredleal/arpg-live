class_name Arrow
extends RefCounted
## One arrow in the air, as plain data.

## Actor id of the archer.
var shooter: int
var position: Vector2
## Where it stops if nothing does it before: the range of the shot.
var end: Vector2


func _init(archer: int, from: Vector2, to: Vector2) -> void:
	shooter = archer
	position = from
	end = to
