class_name DecorationPlan
## Where the decorations of a floor stand, drawn from its seed. Columns stand in walls that have no
## floor behind them, banners hang on the faces of walls, and rubble and bones lie flat in corners.
## So nothing blocks a way, and nothing hides an enemy, an item or a warning.

const COLUMN_HEIGHT := 1.7
## Meters of the pieces that lie on the floor, below the warnings.
const FLAT_HEIGHT := 0.02
const BANNER_AT := 0.55
## Pieces of one heap of rubble or bones.
const PIECES := 3


static func of(map: FloorMap, look: DungeonLook, seed_value: int) -> Array[Decoration]:
	var rng := Rng.new(seed_value)
	var placed: Array[Decoration] = []
	for tile: Vector2i in WallCut.drawn_walls(map):
		_add_to_wall(placed, map, tile, look, rng)
	for tile: Vector2i in map.floor_tiles():
		_add_to_corner(placed, map, tile, look, rng)
	return placed


## Whether something as high as a column can stand here: the camera looks toward -x and -z, so no
## floor there may be close enough to be behind it.
static func is_far_wall(map: FloorMap, tile: Vector2i) -> bool:
	var reach := ceili(COLUMN_HEIGHT + WallCut.BODY_RADIUS)
	for y in reach + 1:
		for x in reach + 1:
			var behind := tile - Vector2i(x, y)
			var hidden := maxi(x, y) - 1 - WallCut.BODY_RADIUS
			var until := minf(mini(x, y) + 1 + WallCut.BODY_RADIUS, COLUMN_HEIGHT)
			if hidden < until and map.is_floor_tile(behind.x, behind.y):
				return false
	return not map.is_floor_tile(tile.x, tile.y)


static func _add_to_wall(
	placed: Array[Decoration], map: FloorMap, tile: Vector2i, look: DungeonLook, rng: Rng
) -> void:
	var center := _center(map, tile)
	if _draws(rng, look, Decoration.Kind.COLUMN) and is_far_wall(map, tile):
		var at := Transform3D(Basis.IDENTITY, center + Vector3.UP * COLUMN_HEIGHT / 2)
		placed.append(Decoration.new(Decoration.Kind.COLUMN, tile, at))
		return
	if not _draws(rng, look, Decoration.Kind.BANNER):
		return
	# Only these two faces of a wall are turned to the camera.
	for side: Vector2i in [Vector2i.DOWN, Vector2i.RIGHT]:
		if map.is_floor_tile(tile.x + side.x, tile.y + side.y):
			placed.append(Decoration.new(Decoration.Kind.BANNER, tile, _on_face(center, side)))
			return


static func _on_face(center: Vector3, side: Vector2i) -> Transform3D:
	var turn := Basis.IDENTITY
	if side == Vector2i.RIGHT:
		turn = Basis(Vector3(0, 0, -1), Vector3.UP, Vector3(1, 0, 0))
	return Transform3D(turn, center + Vector3(side.x * 0.49, BANNER_AT, side.y * 0.49))


static func _add_to_corner(
	placed: Array[Decoration], map: FloorMap, tile: Vector2i, look: DungeonLook, rng: Rng
) -> void:
	var corner := Vector2i(
		_wall_side(map, tile, Vector2i.RIGHT), _wall_side(map, tile, Vector2i.DOWN)
	)
	if corner.x == 0 or corner.y == 0:
		return
	for kind: Decoration.Kind in [Decoration.Kind.RUBBLE, Decoration.Kind.BONES]:
		if _draws(rng, look, kind):
			var at := _center(map, tile) + Vector3(corner.x, 0, corner.y) * 0.22
			_add_heap(placed, Decoration.new(kind, tile, Transform3D(Basis.IDENTITY, at)), rng)
			return


## -1 or 1 toward a wall next to the tile along `axis`, or 0 without one.
static func _wall_side(map: FloorMap, tile: Vector2i, axis: Vector2i) -> int:
	for way: int in [-1, 1]:
		var next := tile + axis * way
		if not map.is_floor_tile(next.x, next.y):
			return way
	return 0


static func _add_heap(placed: Array[Decoration], middle: Decoration, rng: Rng) -> void:
	for piece in PIECES:
		var turn := rng.range_int(0, 7) * PI / 8
		var away := Vector3(rng.range_int(-15, 15), 0, rng.range_int(-15, 15)) / 100.0
		var at := middle.transform.origin + away + Vector3.UP * FLAT_HEIGHT
		var placing := Transform3D(Basis(Vector3.UP, turn), at)
		placed.append(Decoration.new(middle.kind, middle.tile, placing))


static func _draws(rng: Rng, look: DungeonLook, kind: Decoration.Kind) -> bool:
	return rng.range_int(1, 100) <= look.chance_of(kind)


static func _center(map: FloorMap, tile: Vector2i) -> Vector3:
	var at := Vector2(map.origin + tile) + Vector2.ONE * 0.5
	return Vector3(at.x, 0, at.y)
