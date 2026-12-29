class_name FloorWay
## The way on foot between two points of a floor, as a line that can be followed, and where it
## leaves or enters a room.

## Meters between the points of a way that are looked at.
const STEP := 0.25


## The points from `from` to `to`, turning only at corners. Straight when there is no way.
static func of(paths: PathFinder, map: FloorMap, from: Vector2, to: Vector2) -> PackedVector2Array:
	var way := PackedVector2Array([from])
	if not FloorSight.is_clear(map, from, to):
		way.append_array(paths.find(from, to))
	way.append(to)
	return way


## The first point of `way` that is in another room than the one before, or out of a room, at
## least `near` meters from its start. Its end when there is none.
static func next_door(
	way: PackedVector2Array, map: FloorMap, rooms: Array[Rect2i], near: float
) -> Vector2:
	var before := _room_at(way[0] - Vector2(map.origin), rooms)
	for index in range(1, way.size()):
		var length := way[index - 1].distance_to(way[index])
		for step in range(1, ceili(length / STEP) + 1):
			var point := way[index - 1].move_toward(way[index], step * STEP)
			var room := _room_at(point - Vector2(map.origin), rooms)
			if room != before and way[0].distance_to(point) >= near:
				return point
			before = room
	return way[way.size() - 1]


## How far a point is from the line of `way`.
static func distance(way: PackedVector2Array, point: Vector2) -> float:
	var nearest := INF
	for index in range(1, way.size()):
		var on := Geometry2D.get_closest_point_to_segment(point, way[index - 1], way[index])
		nearest = minf(nearest, point.distance_to(on))
	return nearest


static func _room_at(tile: Vector2, rooms: Array[Rect2i]) -> int:
	for index in rooms.size():
		if Rect2(rooms[index]).has_point(tile):
			return index
	return -1
