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
	var rows := PackedStringArray()
	for row: String in _map.rows:
		rows.append(FloorMap.WALL.repeat(row.length()))
	var part := FloorMap.new(_map.origin, rows)
	_fill(part, _tile_of(point))
	_parts.append(part)
	return part


## A floor tile that contains the floor point.
func _tile_of(point: Vector2) -> Vector2i:
	var local := point - Vector2(_map.origin)
	for y: int in [floori(local.y), ceili(local.y) - 1]:
		for x: int in [floori(local.x), ceili(local.x) - 1]:
			if _is_floor(_map, Vector2i(x, y)):
				return Vector2i(x, y)
	return Vector2i.ZERO


## Copies into the part every floor tile joined to the first one by their sides.
func _fill(part: FloorMap, first: Vector2i) -> void:
	var waiting: Array[Vector2i] = [first]
	while not waiting.is_empty():
		var tile: Vector2i = waiting.pop_back()
		if not _is_floor(_map, tile) or _is_floor(part, tile):
			continue
		part.rows[tile.y] = (
			part.rows[tile.y].left(tile.x) + FloorMap.FLOOR + part.rows[tile.y].substr(tile.x + 1)
		)
		for side: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			waiting.append(tile + side)


static func _is_floor(map: FloorMap, tile: Vector2i) -> bool:
	if tile.y < 0 or tile.y >= map.rows.size() or tile.x < 0 or tile.x >= map.rows[tile.y].length():
		return false
	return map.rows[tile.y][tile.x] == FloorMap.FLOOR
