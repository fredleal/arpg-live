class_name HealthBar
extends Node3D
## A small bar on the screen over this point, only while what it shows is hurt and alive. It is a
## `Control`, so the zoom of the camera does not change its size. It only draws.

var _hurt := false

@onready var _bar: Control = $Bar
@onready var _fill: Control = $Bar/Inside/Fill


func _ready() -> void:
	# After the camera has moved, so that the bar does not trail one frame behind.
	process_priority = 1


func _process(_delta: float) -> void:
	_place()


func show_health(health: Health) -> void:
	_hurt = not health.is_dead() and health.current < health.maximum
	_fill.anchor_right = float(health.current) / health.maximum
	_place()


## A `Control` neither moves nor hides with a `Node3D`.
func _place() -> void:
	var camera := get_viewport().get_camera_3d()
	_bar.visible = _hurt and camera != null and is_visible_in_tree()
	if _bar.visible:
		_bar.position = camera.unproject_position(global_position) - _bar.size / 2
