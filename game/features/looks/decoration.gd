class_name Decoration
extends RefCounted
## One decoration of a floor: what it is, its tile in the `FloorMap` and where it is drawn.

enum Kind { COLUMN, BANNER, RUBBLE, BONES }

var kind: Kind
var tile: Vector2i
var transform: Transform3D


func _init(of_kind: Kind, at_tile: Vector2i, placed: Transform3D) -> void:
	kind = of_kind
	tile = at_tile
	transform = placed
