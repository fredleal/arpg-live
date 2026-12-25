class_name FloorPart
extends FloorMap
## One connected part of a floor, as a floor of its own. It gives the same closest point as
## `FloorMap.nearest`, without going through the whole floor again for a point on the same tile.

## Tiles. Farther out than this, a point is rare and floats are coarse: the whole floor is searched.
const MARGIN := 2

## How many times the whole floor was gone through.
var scans := 0

## For each tile asked about, the floor tiles that can be the closest to a point of it.
var _near: Dictionary[Vector2i, Array] = {}


func closest(point: Vector2) -> Vector2:
	if is_floor(point):
		return point
	var tile := Vector2i(point.floor()) - origin
	var around := Rect2i(Vector2i.ZERO, Vector2i(rows[0].length(), rows.size())).grow(MARGIN)
	if not around.has_point(tile):
		scans += 1
		return nearest(point)
	if not _near.has(tile):
		scans += 1
		_near[tile] = _tiles_near(tile)
	var tiles: Array[Vector2i] = _near[tile]
	return nearest_among(point, tiles)


## In whole tiles, so without rounding: no point of `tile` is farther than `limit` from the floor,
## so a floor tile with a wider gap to `tile` is never the closest.
func _tiles_near(tile: Vector2i) -> Array[Vector2i]:
	var tiles := floor_tiles()
	var limit := 9223372036854775807
	for each in tiles:
		limit = mini(limit, (each - tile).length_squared())
	var near: Array[Vector2i] = []
	for each in tiles:
		var apart := (each - tile).abs()
		if (apart - Vector2i.ONE).maxi(0).length_squared() <= limit:
			near.append(each)
	return near
