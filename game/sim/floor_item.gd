class_name FloorItem
extends RefCounted
## One item that lies on the floor.

var item: Item
## On the ground plane, in meters.
var position: Vector2
## Id of the actor that just put it down, which must walk away before it takes it again. 0 for none.
var waits_for := 0


func _init(what: Item, at: Vector2) -> void:
	item = what
	position = at
