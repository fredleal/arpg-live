class_name ExitMarker
extends Node3D
## Marks the exit on the floor, with a sign that stays at the edge of the screen, in the direction
## of the exit, while the exit is out of view. A shut exit is barred and says so. It only draws.

## Screen units between the sign and the edge of the screen.
const MARGIN := Vector2(16, 96)

@export var shut_material: Material

@export var camera: Camera3D
## Parts of the screen that the sign keeps off as one area, such as a small map in a corner and a
## button above it.
@export var avoid: Array[Control] = []

@onready var _layer: CanvasLayer = $Layer
@onready var _sign: Label = $Layer/Sign


func _process(_delta: float) -> void:
	# A `CanvasLayer` does not hide with its parent.
	_layer.visible = visible
	var screen := get_viewport().get_visible_rect().size
	var half := _sign.size / 2
	var at := camera.unproject_position(global_position)
	_sign.position = _clear_of(at.clamp(half + MARGIN, screen - half - MARGIN) - half)


## Marks the exit of `simulation` and returns it. A run without an exit, such as one of another
## scene, gets no marker and `Vector2.INF`.
func show_run(simulation: Simulation) -> Vector2:
	hide()
	if simulation.exit_radius <= 0:
		return Vector2.INF
	show_at(simulation.exit_point)
	return simulation.exit_point


## `at` is a point of the floor, in meters.
func show_at(at: Vector2) -> void:
	position = Vector3(at.x, 0, at.y)
	show()


## A shut exit has another colour, bars and another word.
func show_shut(shut: bool) -> void:
	$Bars.visible = shut
	$Disc.material_override = shut_material if shut else null
	_sign.text = "EXIT_SHUT" if shut else "EXIT"
	_sign.modulate = Color(1, 0.45, 0.4) if shut else Color.WHITE


## Where the sign goes instead of `corner`: above or left of the area of `avoid`, whichever is
## nearer.
func _clear_of(corner: Vector2) -> Vector2:
	if avoid.is_empty():
		return corner
	var area := avoid[0].get_global_rect()
	for each: Control in avoid:
		area = area.merge(each.get_global_rect())
	if not area.intersects(Rect2(corner, _sign.size)):
		return corner
	var above := area.position.y - _sign.size.y
	var left := area.position.x - _sign.size.x
	if corner.y - above < corner.x - left:
		return Vector2(corner.x, above)
	return Vector2(left, corner.y)
