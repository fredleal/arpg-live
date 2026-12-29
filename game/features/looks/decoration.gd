class_name Decoration
extends RefCounted
## One object of a floor: what it is, its tile in the `FloorMap` and where it is drawn.

var object: LookObject
var tile: Vector2i
var transform: Transform3D


func _init(of_object: LookObject, at_tile: Vector2i, placed: Transform3D) -> void:
	object = of_object
	tile = at_tile
	transform = placed


## Whether it is taken down with its wall.
func is_on_wall() -> bool:
	return object.place <= LookObject.Place.WALL_FACE
