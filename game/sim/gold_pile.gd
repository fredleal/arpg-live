class_name GoldPile
extends RefCounted
## Gold that lies on the floor.

var amount: int
## On the ground plane, in meters.
var position: Vector2


func _init(of_amount: int = 0, at := Vector2.ZERO) -> void:
	amount = of_amount
	position = at
