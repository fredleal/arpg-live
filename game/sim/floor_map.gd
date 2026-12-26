class_name FloorMap
extends RefCounted
## The floor of a room with walls: tiles of 1 meter, walkable or not (ADR 0022). The floor includes
## its edges. Everything outside the tiles is wall.

const FLOOR := "."
const WALL := "#"

## The corner of the first tile, in meters.
var origin: Vector2i
## One text per row of tiles, from the lowest y. One `FLOOR` or `WALL` per tile, from the lowest x.
var rows: PackedStringArray
## The floor that this one is with other doors, or null when it is no change of another.
var base: FloorMap


func _init(corner: Vector2i, tile_rows: PackedStringArray) -> void:
	origin = corner
	rows = tile_rows


func is_floor(point: Vector2) -> bool:
	return floor_tile_at(point).x >= 0


## A floor tile that contains the point, as column and row from the origin, or (-1, -1). A point on
## the line between tiles is in both.
func floor_tile_at(point: Vector2) -> Vector2i:
	var column := point.x - origin.x
	var row := point.y - origin.y
	var across := floori(column)
	var down := floori(row)
	# Nearly every point is inside one tile, and then no list of tiles is needed.
	if column != across and row != down:
		return Vector2i(across, down) if is_floor_tile(across, down) else Vector2i(-1, -1)
	# One number at a time, as `_reach` does: a Vector2 would round to 32 bits and could move a
	# point out of a wall.
	for y: int in _tiles_at(point.y - origin.y):
		for x: int in _tiles_at(point.x - origin.x):
			if is_floor_tile(x, y):
				return Vector2i(x, y)
	return Vector2i(-1, -1)


## The point itself when it is on the floor. Of several points at the same distance, the one in the
## first tile wins: the lowest row, then the lowest column.
func nearest(point: Vector2) -> Vector2:
	if is_floor(point):
		return point
	var tiles: Array[Vector2i] = []
	for y in rows.size():
		for x: int in _nearest_columns(point.x - origin.x, y):
			tiles.append(Vector2i(x, y))
	return nearest_among(point, tiles)


## The closest point to `point` on these floor tiles, the first one winning a tie. The point itself
## when there are none.
func nearest_among(point: Vector2, tiles: Array[Vector2i]) -> Vector2:
	var best := point
	var best_distance := INF
	for tile in tiles:
		var corner := Vector2(origin + tile)
		var candidate := point.clamp(corner, corner + Vector2.ONE)
		var distance := point.distance_squared_to(candidate)
		# `best == point`: the first tile counts even at an infinite distance.
		if best == point or distance < best_distance:
			best = candidate
			best_distance = distance
	return best


## By row, then by column, as columns and rows from the origin.
func floor_tiles() -> Array[Vector2i]:
	var tiles: Array[Vector2i] = []
	for y in rows.size():
		for x in rows[y].length():
			if is_floor_tile(x, y):
				tiles.append(Vector2i(x, y))
	return tiles


## The floor tiles of a row that can be the nearest ones to `at`, lowest column first: the last
## one left of it and the first one from there on. A crowd that looked at every tile of a large
## floor would take seconds.
func _nearest_columns(at: float, y: int) -> Array[int]:
	var column := int(clampf(floorf(at), 0, maxi(rows[y].length() - 1, 0)))
	var found: Array[int] = []
	# From -1, `rfind` would search from the end.
	if column > 0:
		found.append(rows[y].rfind(FLOOR, column - 1))
	found.append(rows[y].find(FLOOR, column))
	return found.filter(func(x: int) -> bool: return x >= 0)


## The first place where two floor tiles touch only at a corner, as the column and row of the
## wall in the upper row there, or (-1, -1). A floor must have none: a point could
## slip through such a corner.
func corner_gap() -> Vector2i:
	# Read straight from the rows: a generator asks this about thousands of floors.
	for y in range(1, rows.size()):
		var row := rows[y]
		var below := rows[y - 1]
		for x in range(1, row.length()):
			var here := row.unicode_at(x)
			var left := row.unicode_at(x - 1)
			if here != left and below.unicode_at(x - 1) == here and below.unicode_at(x) == left:
				return Vector2i(x if here == WALL.unicode_at(0) else x - 1, y)
	return Vector2i(-1, -1)


## Opens one more tile at each corner gap, so that the floor has none. It ends: every turn leaves
## one wall less.
func open_corner_gaps() -> void:
	var gap := corner_gap()
	while gap != Vector2i(-1, -1):
		set_tile(gap, FLOOR)
		gap = corner_gap()


## Itself, or the floor that it is with other doors.
func floor_of() -> FloorMap:
	return base if base else self


## Makes the tile at this column and row `FLOOR` or `WALL`. Only before anything has searched the
## floor: afterwards, give the run a new map.
func set_tile(tile: Vector2i, mark: String) -> void:
	rows[tile.y] = rows[tile.y].substr(0, tile.x) + mark + rows[tile.y].substr(tile.x + 1)


## Where a step from a floor point towards `to` ends: first along x, then along y, each one as far
## as the floor goes. So a step into a wall slides along it, and no speed jumps over one.
func slide(from: Vector2, to: Vector2) -> Vector2:
	var turn := Vector2(_reach(from, to.x, Vector2.AXIS_X), from.y)
	return Vector2(turn.x, _reach(turn, to.y, Vector2.AXIS_Y))


## How far towards `goal` the floor goes, on one axis, from a floor point.
func _reach(from: Vector2, goal: float, axis: int) -> float:
	var other := 1 - axis
	# On the line between two lanes of tiles, either of them carries the step.
	var lanes := _tiles_at(from[other] - origin[other])
	var at := from[axis]
	while at != goal:
		var forward := goal > at
		# The tile that the next part of the step crosses, and where that part ends.
		var tile := floori(at) if forward else ceili(at) - 1
		if not _any_floor(tile - origin[axis], lanes, axis):
			break
		at = minf(tile + 1, goal) if forward else maxf(tile, goal)
	return at


func _any_floor(along: int, lanes: Array[int], axis: int) -> bool:
	for lane in lanes:
		var x := along if axis == Vector2.AXIS_X else lane
		var y := lane if axis == Vector2.AXIS_X else along
		if is_floor_tile(x, y):
			return true
	return false


## The tiles that contain a coordinate, counted from the origin: two on the line between them.
func _tiles_at(coordinate: float) -> Array[int]:
	var tile := floori(coordinate)
	if coordinate == tile:
		return [tile - 1, tile]
	return [tile]


## Whether the tile at this column and row, counted from the origin, is floor. Outside them is wall.
func is_floor_tile(x: int, y: int) -> bool:
	if y < 0 or y >= rows.size() or x < 0 or x >= rows[y].length():
		return false
	return rows[y].unicode_at(x) == FLOOR.unicode_at(0)
