class_name ExitMarker
extends Node3D
## Marks the exit on the floor, with a sign that stays at the edge of the screen, in the direction
## of the exit, while the exit is out of view. A shut exit is barred and says so. It only draws.

## Screen units between the sign and the edge of the screen.
const MARGIN := Vector2(16, 96)
## Screen units above the sign at least: the buttons at the top end above this.
const TOP := 112.0

@export var shut_material: Material

@export var camera: Camera3D
## Parts of the screen that the sign keeps off, such as the small map, the switch and the buttons.
@export var avoid: Array[Control] = []

@onready var _layer: CanvasLayer = $Layer
@onready var _sign: Label = $Layer/Sign


func _process(_delta: float) -> void:
	# A `CanvasLayer` does not hide with its parent.
	_layer.visible = visible
	var screen := get_viewport().get_visible_rect().size
	var half := _sign.size / 2
	var at := camera.unproject_position(global_position)
	var highest := Vector2(MARGIN.x, TOP) + half
	_sign.position = _clear_of(at.clamp(highest, screen - half - MARGIN) - half)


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


## A shut exit has another colour, bars and another word. An open one says the health that comes
## `back` to who takes these stairs.
func show_shut(shut: bool, back := 0) -> void:
	$Bars.visible = shut
	$Disc.material_override = shut_material if shut else null
	var open := tr("EXIT_REST") % back if back > 0 else "EXIT"
	var text := "EXIT_SHUT" if shut else open
	if text != _sign.text:
		_sign.text = text
		_sign.reset_size()
	_sign.modulate = Color(1, 0.45, 0.4) if shut else Color.WHITE


## Where the sign goes instead of `corner`: above or left of each control of `avoid` that it would
## cover, whichever is nearer, but never up into the top buttons. It only moves up and left, so it
## never goes back onto one.
func _clear_of(corner: Vector2) -> Vector2:
	var covered := _covered_by(corner)
	while covered.has_area():
		var above := covered.position.y - _sign.size.y
		var left := covered.position.x - _sign.size.x
		if above >= TOP and corner.y - above < corner.x - left:
			corner.y = above
		else:
			corner.x = left
		covered = _covered_by(corner)
	return corner


## The first control of `avoid` that a sign at `corner` would cover, or no area.
func _covered_by(corner: Vector2) -> Rect2:
	for each: Control in avoid:
		if not each.is_visible_in_tree():
			continue
		var taken := each.get_global_rect()
		if taken.intersects(Rect2(corner, _sign.size)):
			return taken
	return Rect2()
