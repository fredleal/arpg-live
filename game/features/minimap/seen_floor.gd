class_name SeenFloor
extends RefCounted
## The floor tiles that have been seen: those whose center is within `RANGE` of a place that was
## looked from, with no wall between (`FloorSight`). Tiles are a column and a row of the `FloorMap`.

## Meters. About as far as the camera of the dungeon shows.
const RANGE := 9.0

var map: FloorMap
var _seen: Dictionary[Vector2i, bool] = {}


func _init(floor_map: FloorMap) -> void:
	map = floor_map


## Looks around from a point of the floor, and returns the tiles that were not seen before.
func look(from: Vector2) -> Array[Vector2i]:
	var found: Array[Vector2i] = []
	var local := from - Vector2(map.origin)
	var reach := Vector2.ONE * RANGE
	var first := Vector2i((local - reach).floor())
	var last := Vector2i((local + reach).floor())
	for y in range(first.y, last.y + 1):
		for x in range(first.x, last.x + 1):
			var tile := Vector2i(x, y)
			if not _seen.has(tile) and _is_in_sight(from, tile):
				_seen[tile] = true
				found.append(tile)
	return found


func has(tile: Vector2i) -> bool:
	return _seen.has(tile)


func count() -> int:
	return _seen.size()


func _is_in_sight(from: Vector2, tile: Vector2i) -> bool:
	if not map.is_floor_tile(tile.x, tile.y):
		return false
	var center := Vector2(map.origin + tile) + Vector2.ONE * 0.5
	return from.distance_to(center) <= RANGE and FloorSight.is_clear(map, from, center)
