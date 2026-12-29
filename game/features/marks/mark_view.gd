class_name MarkView
extends Node2D
## Shows the marks over each enemy as three diamonds, filled for each mark, with a ring around them
## when full, so that neither reading nor color is needed. Draws the drops of life as a cross and a
## full burst as a ring that grows. It only draws.

## Meters above the floor of the marks and of a drop.
const HEAD := 2.8
const LOW := 0.4
## In screen units.
const SIZE := 13.0
const GAP := 30.0
## Ticks that the ring of a burst takes to grow.
const RING_TICKS := 18
## Corners of a circle on the floor.
const CORNERS := 32
const FILL := Color(1, 0.95, 0.8)
const EDGE := Color(0.08, 0.05, 0.05)
const LIFE := Color(0.4, 1, 0.5)

var _world: World
## Where and how far each burst reaches, and the tick it happened.
var _rings: Array[Dictionary] = []


func follow(world: World) -> void:
	_world = world
	world.ticked.connect(_note)
	# After the camera has moved, as the health bars.
	process_priority = 1


func _process(_delta: float) -> void:
	queue_redraw()


func _note(events: Array[SimEvent]) -> void:
	# A bolt of the mage bursts too: its ring is drawn elsewhere.
	if _world.simulation.marks.table == null:
		return
	var now := _world.clock()
	_rings = _rings.filter(func(ring: Dictionary) -> bool: return now - ring["tick"] < RING_TICKS)
	for event: SimEvent in events:
		if event.kind == SimEvent.Kind.BURST:
			_rings.append({"at": event.at, "radius": event.radius, "tick": now})


func _draw() -> void:
	if _world == null or get_viewport().get_camera_3d() == null:
		return
	var marks := _world.simulation.marks
	for id: int in marks.on:
		var actor := _world.simulation.actor(id)
		if not actor.health.is_dead():
			_draw_marks(_over(actor.position, HEAD), marks.on[id], marks.table.max_marks)
	for at: Vector2 in marks.drops:
		_draw_life(_over(at, LOW))
	for ring: Dictionary in _rings:
		_draw_ring(ring)


func _draw_marks(at: Vector2, count: int, most: int) -> void:
	var full := count == most
	for index in most:
		var middle := at + Vector2((index - (most - 1) / 2.0) * GAP, 0)
		var size := SIZE * (1.3 if full else 1.0)
		var points := PackedVector2Array()
		for way: Vector2 in [Vector2.UP, Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT, Vector2.UP]:
			points.append(middle + way * size)
		draw_colored_polygon(points.slice(0, 4), FILL if index < count else Color(EDGE, 0.5))
		draw_polyline(points, EDGE if index < count else FILL, 3.0)
	if full:
		draw_arc(at, GAP * most / 2.0 + SIZE, 0, TAU, CORNERS, FILL, 4.0)


func _draw_life(at: Vector2) -> void:
	draw_circle(at, SIZE * 1.6, EDGE)
	for arm: Vector2 in [Vector2(SIZE, SIZE / 3), Vector2(SIZE / 3, SIZE)]:
		draw_rect(Rect2(at - arm, arm * 2), LIFE)


func _draw_ring(ring: Dictionary) -> void:
	var grown := float(_world.clock() - ring["tick"]) / RING_TICKS
	if grown >= 1.0:
		return
	var points := PackedVector2Array()
	for corner in CORNERS + 1:
		var way := Vector2.from_angle(corner * TAU / CORNERS)
		points.append(_over(ring["at"] + way * ring["radius"] * grown, LOW))
	draw_polyline(points, Color(FILL, 1.0 - grown), 10.0)


func _over(at: Vector2, height: float) -> Vector2:
	return get_viewport().get_camera_3d().unproject_position(Vector3(at.x, height, at.y))
