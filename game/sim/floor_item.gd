class_name FloorItem
extends RefCounted
## One item that lies on the floor.

## From 1, in the order items get to the floor. A take order names the item by it.
var id: int
var item: Item
## On the ground plane, in meters.
var position: Vector2
## An actor swapped it for another one (`Loot`).
var left_behind := false


func _init(item_id: int, what: Item, at: Vector2) -> void:
	id = item_id
	item = what
	position = at
