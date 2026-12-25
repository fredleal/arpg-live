class_name Arrow
extends RefCounted
## One arrow in the air, as plain data.

## Actor id of the archer.
var shooter: int
## The attack that shot it, for its speed and damage.
var attack: AttackStats
var position: Vector2
## Where it stops if nothing does it before: the range of the shot.
var end: Vector2


func _init(archer: int, shot: AttackStats, from: Vector2, to: Vector2) -> void:
	shooter = archer
	attack = shot
	position = from
	end = to
