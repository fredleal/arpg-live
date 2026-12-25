class_name ChestMarker
extends Node3D
## One chest: a box with a lid that stands up once it is open, and a text above it. The text is a
## `Control`, so the zoom of the camera does not change its size. It only draws.

## Radians.
const OPEN_ANGLE := 1.9

@onready var _hinge: Node3D = $Hinge
@onready var _text: Label = $Text


func _ready() -> void:
	# After the camera has moved, so that the text does not trail one frame behind.
	process_priority = 1


func _process(_delta: float) -> void:
	_place()


func show_chest(chest: Chest, words: String) -> void:
	position = Vector3(chest.position.x, 0, chest.position.y)
	_hinge.rotation.x = -OPEN_ANGLE if chest.opened else 0.0
	show_text(words)


func show_text(words: String) -> void:
	_text.text = words
	_place()


func text() -> String:
	return _text.text


## A `Control` neither moves nor hides with a `Node3D`.
func _place() -> void:
	var camera := get_viewport().get_camera_3d()
	_text.visible = camera != null and is_visible_in_tree() and not _text.text.is_empty()
	if _text.visible:
		var above := camera.unproject_position(global_position + Vector3.UP)
		_text.position = above - Vector2(_text.size.x / 2, _text.size.y)
