class_name ExitMarker
extends Node3D
## Marks the exit on the floor, with a sign that stays at the edge of the screen, in the direction
## of the exit, while the exit is out of view. A shut exit is barred and says so. It only draws.

## Screen units between the sign and the edge of the screen.
const MARGIN := Vector2(16, 96)
## Screen units above the sign at least: the buttons at the top end above this.
const TOP := 112.0
## Screen units from the edge of the sign to the middle of its arrow.
const ARROW_GAP := 12.0

@export var shut_material: Material

@export var camera: Camera3D
## Parts of the screen that the sign keeps off, such as the small map, the switch and the buttons.
@export var avoid: Array[Control] = []

## Whether the sign may show. The mark on the floor always does.
var wanted := true

## Where the sign leads from and the door that it points to, on the floor, or `Vector2.INF`.
var _from := Vector2.INF
var _door := Vector2.INF
## The way of the arrow on the screen, in radians.
var _heading := NAN
var _turn_speed := 0.0

@onready var _layer: CanvasLayer = $Layer
@onready var _sign: Label = $Layer/Sign
@onready var _arrow: Polygon2D = $Layer/Sign/Arrow


func _process(delta: float) -> void:
	# A `CanvasLayer` does not hide with its parent.
	_layer.visible = visible and wanted
	var screen := get_viewport().get_visible_rect().size
	var half := _sign.size / 2
	var shown := Rect2(Vector2(MARGIN.x, TOP) + half, Vector2.ZERO)
	shown = shown.expand(screen - half - MARGIN)
	var at := camera.unproject_position(global_position)
	_arrow.visible = _from.is_finite() and not shown.has_point(at)
	if _arrow.visible:
		var hero := _on_screen(_from)
		var goal := (_on_screen(_door) - hero).angle()
		_heading = goal if is_nan(_heading) else rotate_toward(_heading, goal, _turn_speed * delta)
		at = _to_edge(shown, hero, Vector2.from_angle(_heading))
		_arrow.rotation = _heading
		_arrow.position = half + Vector2.from_angle(_heading) * (half + Vector2.ONE * ARROW_GAP)
	_sign.position = _clear_of(at.clamp(shown.position, shown.end) - half)


## Points the sign from `from` to `door`, turning at most `turn_speed` radians per second.
func lead(from: Vector2, door: Vector2, turn_speed: float) -> void:
	_from = from
	_door = door
	_turn_speed = turn_speed


## The way of the arrow on the screen, in radians, or `NAN` before it has shown.
func heading() -> float:
	return _heading


func _on_screen(on_floor: Vector2) -> Vector2:
	return camera.unproject_position(Vector3(on_floor.x, 0, on_floor.y))


## The point where the way `toward` from the middle of the screen, or `from` if that is outside
## `shown`, leaves `shown`.
func _to_edge(shown: Rect2, from: Vector2, toward: Vector2) -> Vector2:
	var start := from.clamp(shown.position, shown.end)
	var far := shown.size.x + shown.size.y
	for axis in 2:
		if not is_zero_approx(toward[axis]):
			var side := shown.end[axis] if toward[axis] > 0 else shown.position[axis]
			far = minf(far, (side - start[axis]) / toward[axis])
	return start + toward * far


## Marks the exit of `simulation` and returns it. A run without an exit, such as one of another
## scene, gets no marker and `Vector2.INF`.
func show_run(simulation: Simulation) -> Vector2:
	hide()
	wanted = true
	_from = Vector2.INF
	_heading = NAN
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
