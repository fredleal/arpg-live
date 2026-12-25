class_name FloorRoutes
extends RefCounted
## Where an actor on a floor with walls can get to, and which way it walks there.

var paths: PathFinder

var _map: FloorMap
## The connected parts of the floor found so far, each as a floor of its own.
var _parts: Array[FloorMap] = []


func _init(map: FloorMap) -> void:
	_map = map
	paths = PathFinder.new(map)


## The closest point to `to` that can be walked to from the floor point `from`.
func reachable(from: Vector2, to: Vector2) -> Vector2:
	return _part_of(from).nearest(to)


## The point to walk straight to now, on the way to the reachable point `to`. The way is kept in the
## walker, and searched again only when `to` changes tile or the next corner is out of sight.
func heading(walker: SimActor, to: Vector2) -> Vector2:
	var from := walker.position
	if FloorSight.is_clear(_map, from, to):
		walker.route.clear()
		return to
	if not walker.route.is_empty():
		if from.distance_to(walker.route[0]) <= Simulation.ARRIVAL_TOLERANCE:
			walker.route.remove_at(0)
	var tile := Vector2i(to.floor())
	if (
		walker.route.is_empty()
		or tile != walker.route_tile
		or not FloorSight.is_clear(_map, from, walker.route[0])
	):
		walker.route = paths.find(from, to)
		walker.route_tile = tile
	return to if walker.route.is_empty() else walker.route[0]


func _part_of(point: Vector2) -> FloorMap:
	for part: FloorMap in _parts:
		if part.is_floor(point):
			return part
	var first := _map.floor_tile_at(point)
	# An actor put in a wall from outside the rules has no part of its own.
	if first.x < 0:
		return _map
	var steps := TileSteps.from(_map.rows, first)
	var rows := PackedStringArray()
	for y in _map.rows.size():
		var row := ""
		for x in _map.rows[y].length():
			row += FloorMap.WALL if steps[y * _map.rows[y].length() + x] < 0 else FloorMap.FLOOR
		rows.append(row)
	var part := FloorMap.new(_map.origin, rows)
	_parts.append(part)
	return part
