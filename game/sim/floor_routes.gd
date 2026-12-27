class_name FloorRoutes
extends RefCounted
## Where an actor on a floor with walls can get to, and which way it walks there.

## New searches for a way in one tick, for all actors together (ADR 0023).
const SEARCHES_PER_TICK := 8

var paths: PathFinder
## How many times the whole floor was gone through to find the closest point of a part.
var scans: int:
	get:
		return _parts.reduce(func(sum: int, part: FloorPart) -> int: return sum + part.scans, 0)

var _map: FloorMap
## The connected parts of the floor found so far, each as a floor of its own.
var _parts: Array[FloorPart] = []
var _searches_left := SEARCHES_PER_TICK


func _init(map: FloorMap) -> void:
	_map = map
	paths = PathFinder.new(map)


## Whether these are the ways of that floor.
func is_of(map: FloorMap) -> bool:
	return map == _map


## The closest point to `to` that can be walked to from the floor point `from`.
func reachable(from: Vector2, to: Vector2) -> Vector2:
	var part := _part_of(from)
	# An actor put in a wall from outside the rules has no part of its own.
	return _map.nearest(to) if part == null else part.closest(to)


## Does ahead of time what the first way of an actor at `from` would need.
func prepare(from: Vector2) -> void:
	_part_of(from)


## Allows the searches of one more tick.
func new_tick() -> void:
	_searches_left = SEARCHES_PER_TICK


## The point to walk straight to now, on the way to the reachable point `to`. The way is kept in the
## walker, and searched again only when `to` changes tile or the next corner is out of sight. When
## this tick has no search left, the walker follows the way it has, or waits where it is.
func heading(walker: SimActor, to: Vector2) -> Vector2:
	var from := walker.position
	if FloorSight.is_clear(_map, from, to):
		walker.route.clear()
		return to
	if not walker.route.is_empty():
		if from.distance_to(walker.route[0]) <= Simulation.ARRIVAL_TOLERANCE:
			walker.route.remove_at(0)
	var tile := Vector2i(to.floor())
	var usable := not walker.route.is_empty() and FloorSight.is_clear(_map, from, walker.route[0])
	if not usable or tile != walker.route_tile:
		if _searches_left == 0:
			return walker.route[0] if usable else from
		_searches_left -= 1
		walker.route = paths.find(from, to)
		walker.route_tile = tile
	return to if walker.route.is_empty() else walker.route[0]


## Null for a point in a wall.
func _part_of(point: Vector2) -> FloorPart:
	for part: FloorPart in _parts:
		if part.is_floor(point):
			return part
	var first := _map.floor_tile_at(point)
	if first.x < 0:
		return null
	var steps := TileSteps.from(_map.rows, first)
	var rows := PackedStringArray()
	for y in _map.rows.size():
		var row := ""
		for x in _map.rows[y].length():
			row += FloorMap.WALL if steps[y * _map.rows[y].length() + x] < 0 else FloorMap.FLOOR
		rows.append(row)
	var part := FloorPart.new(_map.origin, rows)
	_parts.append(part)
	return part
