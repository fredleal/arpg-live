class_name DecorationPlan
## Where the objects of a floor stand, drawn from its seed. High ones stand in walls that have no
## floor behind them, others are fixed flat on the faces of walls or lie flat on the floor. So
## nothing blocks a way, and nothing hides an enemy, an item or a warning.

## Meters of what may hang or stand on a wall without asking for its height, such as a torch.
const WALL_HEIGHT := 1.7
## Meters from the middle of a tile: to the face of a wall, and to a heap beside it.
const FACE := 0.5
const BESIDE := 0.22


static func of(map: FloorMap, look: DungeonLook, seed_value: int) -> Array[Decoration]:
	var rng := Rng.new(seed_value)
	var placed: Array[Decoration] = []
	for tile: Vector2i in WallCut.drawn_walls(map):
		_add_to_wall(placed, map, tile, look, rng)
	for tile: Vector2i in map.floor_tiles():
		_add_to_floor(placed, map, tile, look, rng)
	return placed


## Whether something this high can stand here: the camera looks toward -x and -z, so no floor there
## may be close enough to be behind it.
static func is_far_wall(map: FloorMap, tile: Vector2i, height: float = WALL_HEIGHT) -> bool:
	var reach := ceili(height + WallCut.BODY_RADIUS)
	for y in reach + 1:
		for x in reach + 1:
			var behind := tile - Vector2i(x, y)
			var hidden := maxi(x, y) - 1 - WallCut.BODY_RADIUS
			var until := minf(mini(x, y) + 1 + WallCut.BODY_RADIUS, height)
			if hidden < until and map.is_floor_tile(behind.x, behind.y):
				return false
	return not map.is_floor_tile(tile.x, tile.y)


## At most one object on each wall.
static func _add_to_wall(
	placed: Array[Decoration], map: FloorMap, tile: Vector2i, look: DungeonLook, rng: Rng
) -> void:
	var center := _center(map, tile)
	for object: LookObject in look.objects:
		if object.place > LookObject.Place.WALL_FACE or not _draws(rng, object):
			continue
		if object.place == LookObject.Place.ON_WALL:
			if is_far_wall(map, tile, object.mesh.get_aabb().end.y):
				placed.append(Decoration.new(object, tile, Transform3D(Basis.IDENTITY, center)))
				return
			continue
		# Only these two faces of a wall are turned to the camera.
		for side: Vector2i in [Vector2i.DOWN, Vector2i.RIGHT]:
			if map.is_floor_tile(tile.x + side.x, tile.y + side.y):
				placed.append(Decoration.new(object, tile, _on_face(center, side)))
				return


static func _on_face(center: Vector3, side: Vector2i) -> Transform3D:
	var turn := Basis.IDENTITY
	if side == Vector2i.RIGHT:
		turn = Basis(Vector3(0, 0, -1), Vector3.UP, Vector3(1, 0, 0))
	return Transform3D(turn, center + Vector3(side.x, 0, side.y) * FACE)


## At most one heap on each tile of the floor.
static func _add_to_floor(
	placed: Array[Decoration], map: FloorMap, tile: Vector2i, look: DungeonLook, rng: Rng
) -> void:
	var walls := Vector2i(
		_wall_side(map, tile, Vector2i.RIGHT), _wall_side(map, tile, Vector2i.DOWN)
	)
	if walls == Vector2i.ZERO:
		return
	var corner := walls.x != 0 and walls.y != 0
	for object: LookObject in look.objects:
		var fits := object.place == LookObject.Place.BY_WALL
		fits = fits or (object.place == LookObject.Place.CORNER and corner)
		if fits and _draws(rng, object):
			var at := _center(map, tile) + Vector3(walls.x, 0, walls.y) * BESIDE
			# What lies along a wall is as long as the wall runs.
			var turn := Basis.IDENTITY if walls.y != 0 else Basis(Vector3.UP, PI / 2)
			_add_heap(placed, Decoration.new(object, tile, Transform3D(turn, at)), rng)
			return


## -1 or 1 toward a wall next to the tile along `axis`, or 0 without one.
static func _wall_side(map: FloorMap, tile: Vector2i, axis: Vector2i) -> int:
	for way: int in [-1, 1]:
		var next := tile + axis * way
		if not map.is_floor_tile(next.x, next.y):
			return way
	return 0


static func _add_heap(placed: Array[Decoration], middle: Decoration, rng: Rng) -> void:
	var count := middle.object.pieces
	for piece in count:
		var at := middle.transform
		at.basis = Basis(Vector3.UP, rng.range_int(-2, 2) * PI / 16) * at.basis
		if count > 1:
			at.basis = Basis(Vector3.UP, rng.range_int(0, 7) * PI / 8)
			at.origin += Vector3(rng.range_int(-15, 15), 0, rng.range_int(-15, 15)) / 100.0
		placed.append(Decoration.new(middle.object, middle.tile, at))


static func _draws(rng: Rng, object: LookObject) -> bool:
	return rng.range_int(1, 100) <= object.chance


static func _center(map: FloorMap, tile: Vector2i) -> Vector3:
	var at := Vector2(map.origin + tile) + Vector2.ONE * 0.5
	return Vector3(at.x, 0, at.y)
