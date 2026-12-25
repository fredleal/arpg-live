class_name RoomShapes
extends RefCounted
## The shapes a room of a dungeon can have, cut into its rectangle after the corridors. None walls
## the middle tile, and each keeps the floor at least 2 tiles wide and in one piece.

enum Shape { PLAIN, PILLARS, CUT_CORNERS, INNER_WALL, L_SHAPE }

## The floor left between a wall inside a room and the sides of the room.
const GAP := 2


## Gives every room but the first one a shape, as often as the weights of the rules say.
static func apply(rules: DungeonRules, rng: Rng, dungeon: Dungeon) -> void:
	for index in range(1, dungeon.rooms.size()):
		var room := dungeon.rooms[index]
		for block: Rect2i in _blocks(_pick(rules.shape_weights(), rng), room, rng, dungeon.rows):
			_fill(dungeon.rows, block, FloorMap.WALL)


static func is_open(rows: PackedStringArray, room: Rect2i) -> bool:
	for y in range(room.position.y, room.end.y):
		if rows[y].substr(room.position.x, room.size.x).contains(FloorMap.WALL):
			return false
	return true


## Makes the whole rectangle floor, such as the one of a room.
static func open(rows: PackedStringArray, area: Rect2i) -> void:
	_fill(rows, area, FloorMap.FLOOR)


static func _pick(weights: PackedInt32Array, rng: Rng) -> Shape:
	var total := 0
	for weight in weights:
		total += weight
	var left := rng.range_int(0, total - 1)
	var shape := 0
	while left >= weights[shape]:
		left -= weights[shape]
		shape += 1
	return shape as Shape


## The parts of the room that become wall.
static func _blocks(shape: Shape, room: Rect2i, rng: Rng, rows: PackedStringArray) -> Array[Rect2i]:
	match shape:
		Shape.PILLARS:
			return _pillars(room, rng)
		Shape.CUT_CORNERS:
			return _cut_corners(room, rows)
		Shape.INNER_WALL:
			return [_inner_wall(room, rng)]
		Shape.L_SHAPE:
			return _l_shape(room, rng, rows)
	return []


## Up to four pillars, `GAP` tiles from the sides.
static func _pillars(room: Rect2i, rng: Rng) -> Array[Rect2i]:
	var pillars: Array[Rect2i] = []
	var columns := _pillar_places(room.size.x, rng)
	for y in _pillar_places(room.size.y, rng):
		for x in columns:
			pillars.append(Rect2i(room.position + Vector2i(x, y), Vector2i.ONE))
	return pillars


## Two places along a side, or one when two would be less than `GAP` tiles apart.
static func _pillar_places(length: int, rng: Rng) -> Array[int]:
	var far := length - GAP - 1
	if far - GAP - 1 >= GAP:
		return [GAP, far]
	return [GAP if rng.range_int(0, 1) == 0 else far]


## A wall one tile thick, along x or y, `GAP` tiles from three sides.
static func _inner_wall(room: Rect2i, rng: Rng) -> Rect2i:
	var along := rng.range_int(0, 1)
	var across := 1 - along
	var far := rng.range_int(0, 1)
	var at := Vector2i(GAP, GAP)
	if far == 1:
		at[across] = room.size[across] - GAP - 1
	var size := Vector2i.ONE
	size[along] = room.size[along] - 2 * GAP
	return Rect2i(room.position + at, size)


## Three tiles off each corner where no corridor passes.
static func _cut_corners(room: Rect2i, rows: PackedStringArray) -> Array[Rect2i]:
	var cuts: Array[Rect2i] = []
	for corner in 4:
		if not _is_free(rows, room, _corner(room, corner, Vector2i(2, 2))):
			continue
		cuts.append(_corner(room, corner, Vector2i(2, 1)))
		cuts.append(_corner(room, corner, Vector2i(1, 2)))
	return cuts


## One quarter of the room off, at the first corner from a drawn one where no corridor passes.
static func _l_shape(room: Rect2i, rng: Rng, rows: PackedStringArray) -> Array[Rect2i]:
	var first := rng.range_int(0, 3)
	for turn in 4:
		var corner := (first + turn) % 4
		# Up to the middle tile on the low sides, and past the tile after it on the high ones.
		var middle := room.size / 2
		var high := room.size - middle - Vector2i(2, 2)
		var size := Vector2i(
			middle.x if corner % 2 == 0 else high.x, middle.y if corner < 2 else high.y
		)
		var cut := _corner(room, corner, size)
		if _is_free(rows, room, cut):
			return [cut]
	return []


## A part of a room at one of its corners: 0 and 1 are the two of the lowest y, from the lowest x.
static func _corner(room: Rect2i, corner: int, size: Vector2i) -> Rect2i:
	var far := room.end - size
	var x := room.position.x if corner % 2 == 0 else far.x
	var y := room.position.y if corner < 2 else far.y
	return Rect2i(Vector2i(x, y), size)


## Whether only walls are around a part of a room, outside of the room: then it can be cut off.
static func _is_free(rows: PackedStringArray, room: Rect2i, part: Rect2i) -> bool:
	var around := part.grow(1)
	for y in range(around.position.y, around.end.y):
		for x in range(around.position.x, around.end.x):
			if not room.has_point(Vector2i(x, y)) and rows[y][x] == FloorMap.FLOOR:
				return false
	return true


static func _fill(rows: PackedStringArray, area: Rect2i, tile: String) -> void:
	for y in range(area.position.y, area.end.y):
		rows[y] = (
			rows[y].substr(0, area.position.x)
			+ tile.repeat(area.size.x)
			+ (rows[y].substr(area.end.x))
		)
