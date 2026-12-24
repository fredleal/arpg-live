class_name TileGrid
extends RefCounted
## A square of wall tiles that floor is cut into, while a floor is being made.

var side: int

var _tiles := PackedByteArray()


func _init(tiles_per_side: int) -> void:
	side = tiles_per_side
	_tiles.resize(side * side)
	_tiles.fill(FloorMap.WALL.unicode_at(0))


## Makes the tiles of an area floor. The area is inside the grid.
func carve(area: Rect2i) -> void:
	for y in range(area.position.y, area.end.y):
		for x in range(area.position.x, area.end.x):
			_tiles[y * side + x] = FloorMap.FLOOR.unicode_at(0)


## The tiles as the rows of a `FloorMap`.
func rows() -> PackedStringArray:
	var result := PackedStringArray()
	for y in side:
		result.append(_tiles.slice(y * side, (y + 1) * side).get_string_from_ascii())
	return result
