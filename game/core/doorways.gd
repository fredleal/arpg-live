class_name Doorways
## Where corridors open into rooms. A doorway is a run of floor tiles just outside a side of a
## room that also has floor just inside.

const SIDES: Array[Vector2i] = [Vector2i.UP, Vector2i.LEFT, Vector2i.DOWN, Vector2i.RIGHT]


## Each doorway as its tiles outside the room: the row or column that they are in, one long.
static func of(map: FloorMap, room: Rect2i) -> Array[Rect2i]:
	var found: Array[Rect2i] = []
	for side: Vector2i in SIDES:
		var last := Vector2i(-2, -2)
		for inside: Vector2i in _along(room, side):
			var out := inside + side
			if not map.is_floor_tile(inside.x, inside.y) or not map.is_floor_tile(out.x, out.y):
				continue
			if (out - last).length_squared() == 1:
				found[-1] = found[-1].expand(out + Vector2i.ONE)
			else:
				found.append(Rect2i(out, Vector2i.ONE))
			last = out
	return found


## The middle of a doorway, in meters.
static func middle(map: FloorMap, doorway: Rect2i) -> Vector2:
	return Vector2(map.origin + doorway.position) + Vector2(doorway.size) / 2


## The tiles of a room along one of its sides, from the lowest.
static func _along(room: Rect2i, side: Vector2i) -> Array[Vector2i]:
	var along := Vector2i(absi(side.y), absi(side.x))
	var first := room.position + side.maxi(0) * (room.size - Vector2i.ONE)
	var tiles: Array[Vector2i] = []
	for step in room.size.x if along.x == 1 else room.size.y:
		tiles.append(first + along * step)
	return tiles
