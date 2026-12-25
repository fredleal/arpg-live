class_name ExitMarker
extends Node3D
## Marks the exit on the floor, with a sign that stays at the edge of the screen, in the direction
## of the exit, while the exit is out of view. It only draws.

## Screen units between the sign and the edge of the screen.
const MARGIN := Vector2(16, 96)

@export var camera: Camera3D

@onready var _layer: CanvasLayer = $Layer
@onready var _sign: Label = $Layer/Sign


func _process(_delta: float) -> void:
	# A `CanvasLayer` does not hide with its parent.
	_layer.visible = visible
	var screen := get_viewport().get_visible_rect().size
	var half := _sign.size / 2
	var at := camera.unproject_position(global_position)
	_sign.position = at.clamp(half + MARGIN, screen - half - MARGIN) - half


## `at` is a point of the floor, in meters.
func show_at(at: Vector2) -> void:
	position = Vector3(at.x, 0, at.y)
	show()
