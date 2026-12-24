class_name WallCut
extends RefCounted
## Where walls stand between the isometric camera and the floor. Tiles are a column and a row of a
## `FloorMap`. The ray to the camera of `IsoCamera` rises 1 m for each meter along x and along z.

## Meters: a wall, and a wall that was cut down.
const HEIGHT := 1.0
const STUB := 0.02
## Meters around the center of a body that must stay in sight.
const BODY_RADIUS := 0.6
## Samples along a ray, from the top of the walls down to the floor.
const STEPS := 50


## The walls that are drawn: those that touch floor, also at a corner. The rest is rock.
static func drawn_walls(map: FloorMap) -> Array[Vector2i]:
	var walls: Array[Vector2i] = []
	for y in map.rows.size():
		for x in map.rows[y].length():
			if map.rows[y][x] == FloorMap.WALL and _touches_floor(map, Vector2i(x, y)):
				walls.append(Vector2i(x, y))
	return walls


## The walls that would cover some of a body that stands at `at`, if they were not cut down.
static func covering(map: FloorMap, at: Vector2) -> Array[Vector2i]:
	var local := at - Vector2(map.origin)
	var first := Vector2i((local - Vector2.ONE * (BODY_RADIUS + 1)).floor())
	var last := Vector2i((local + Vector2.ONE * (BODY_RADIUS + HEIGHT)).floor())
	var walls: Array[Vector2i] = []
	for y in range(maxi(first.y, 0), mini(last.y + 1, map.rows.size())):
		for x in range(maxi(first.x, 0), mini(last.x + 1, map.rows[y].length())):
			if map.rows[y][x] == FloorMap.WALL and _covers(Vector2(x, y), local):
				walls.append(Vector2i(x, y))
	return walls


## What the camera sees where the floor point `ground` is: the point of a wall in front of it, or
## `ground` itself. `lowered` are the walls that are cut down.
static func pick(map: FloorMap, lowered: Array[Vector2i], ground: Vector2) -> Vector2:
	for step in range(STEPS, -1, -1):
		var height := HEIGHT * step / STEPS
		var point := ground + Vector2.ONE * height
		var tile := Vector2i((point - Vector2(map.origin)).floor())
		if _is_wall(map, tile) and height <= (STUB if tile in lowered else HEIGHT):
			return point
	return ground


static func _covers(tile: Vector2, body: Vector2) -> bool:
	# A tile that lies wholly behind the body cannot cover it.
	if tile.x + tile.y + 2 <= body.x + body.y:
		return false
	var from := tile - body - Vector2.ONE * BODY_RADIUS
	var to := tile - body + Vector2.ONE * (1 + BODY_RADIUS)
	# The part of the ray from the feet that is inside the wall.
	return maxf(maxf(from.x, from.y), 0) < minf(minf(to.x, to.y), HEIGHT)


static func _is_wall(map: FloorMap, tile: Vector2i) -> bool:
	if tile.y < 0 or tile.y >= map.rows.size() or tile.x < 0 or tile.x >= map.rows[0].length():
		return false
	return map.rows[tile.y][tile.x] == FloorMap.WALL and _touches_floor(map, tile)


static func _touches_floor(map: FloorMap, tile: Vector2i) -> bool:
	for y in range(maxi(tile.y - 1, 0), mini(tile.y + 2, map.rows.size())):
		for x in range(maxi(tile.x - 1, 0), mini(tile.x + 2, map.rows[y].length())):
			if map.rows[y][x] == FloorMap.FLOOR:
				return true
	return false
