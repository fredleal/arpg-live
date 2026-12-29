class_name DungeonGenerator
extends RefCounted
## Makes a dungeon from a seed. It draws only whole numbers from `Rng`, so that every platform makes
## the same one. Each new room is beside an earlier one and joined to it, so all can be reached.

## Meters. The boss stands this far from the exit, so that the shut exit can be reached.
const BOSS_FROM_EXIT := Vector2(-3, -3)
const SIDES: Array[Vector2i] = [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]


## The numbers must have no `problem`.
static func generate(rules: DungeonRules, seed_value: int) -> Dungeon:
	var rng := Rng.new(seed_value)
	var grid := TileGrid.new(rules.size)
	var dungeon := Dungeon.new()
	_add_rooms(rules, rng, grid, dungeon)
	dungeon.rows = _without_tight_places(grid.rows(), rules.corridor_width)
	RoomShapes.apply(rules, rng, dungeon)
	_place_start_and_exit(rules, dungeon)
	_place_enemies(rules, rng, dungeon)
	# Last, so that the rest of a seed's dungeon is what it was without chests.
	DungeonChests.place(rules, rng, dungeon)
	EliteRooms.place(rules, rng, dungeon)
	return dungeon


## Sums up the dungeons of the seeds from 1 to `count`, to compare two platforms.
static func fingerprint(rules: DungeonRules, count: int) -> String:
	var texts := PackedStringArray()
	for seed_value in range(1, count + 1):
		texts.append(generate(rules, seed_value).text())
	return "\n".join(texts).sha256_text()


## Opens tiles until no passage is too narrow and no two floor tiles touch only at a corner. Each of
## the two can make the other, so they take turns.
static func _without_tight_places(rows: PackedStringArray, width: int) -> PackedStringArray:
	var map := FloorMap.new(Vector2i.ZERO, rows)
	var before := PackedStringArray()
	while map.rows != before:
		before = map.rows.duplicate()
		map.rows = FloorWidth.widened(map.rows, width)
		map.open_corner_gaps()
	return map.rows


static func _add_rooms(rules: DungeonRules, rng: Rng, grid: TileGrid, dungeon: Dungeon) -> void:
	var first := Vector2i(rng.range_int(0, rules.cells - 1), rng.range_int(0, rules.cells - 1))
	var cells: Array[Vector2i] = [first]
	dungeon.rooms.append(_room_in(first, rules, rng))
	grid.carve(dungeon.rooms[0])
	var count := rng.range_int(rules.rooms_min, rules.rooms_max)
	while cells.size() < count:
		var free := _free_neighbours(cells, rules.cells)
		var chosen := free[rng.range_int(0, free.size() - 1)]
		var from := dungeon.rooms[chosen.z]
		cells.append(Vector2i(chosen.x, chosen.y))
		dungeon.rooms.append(_room_in(cells[-1], rules, rng))
		grid.carve(dungeon.rooms[-1])
		_join(grid, _middle(from), _middle(dungeon.rooms[-1]), rules.corridor_width)


## Each free cell beside a taken one, as its column, its row and the taken one's place in the list.
static func _free_neighbours(cells: Array[Vector2i], per_side: int) -> Array[Vector3i]:
	var free: Array[Vector3i] = []
	var map := Rect2i(0, 0, per_side, per_side)
	for index in cells.size():
		for side: Vector2i in SIDES:
			var cell := cells[index] + side
			if map.has_point(cell) and cell not in cells:
				free.append(Vector3i(cell.x, cell.y, index))
	return free


static func _room_in(cell: Vector2i, rules: DungeonRules, rng: Rng) -> Rect2i:
	var width := rng.range_int(rules.room_side_min, rules.room_side_max)
	var height := rng.range_int(rules.room_side_min, rules.room_side_max)
	var side := rules.cell_side()
	var x := rng.range_int(1, side - 1 - width)
	var y := rng.range_int(1, side - 1 - height)
	return Rect2i(cell * side + Vector2i(x, y), Vector2i(width, height))


static func _middle(room: Rect2i) -> Vector2i:
	return room.position + room.size / 2


## An L-shaped corridor: along x from one tile, then along y to the other.
static func _join(grid: TileGrid, from: Vector2i, to: Vector2i, width: int) -> void:
	var length := (to - from).abs() + Vector2i(width, width)
	grid.carve(Rect2i(mini(from.x, to.x), from.y, length.x, width))
	grid.carve(Rect2i(to.x, mini(from.y, to.y), width, length.y))


## Where the hero of a floor with these rooms starts.
static func start_of(rooms: Array[Rect2i]) -> Vector2:
	return Vector2(_middle(rooms[0])) + Vector2(0.5, 0.5)


## The exit is in the middle of the room that is the most steps away from the start. That room is
## opened, and grown for a boss, which can bring it nearer: then the choice is made again.
static func _place_start_and_exit(rules: DungeonRules, dungeon: Dungeon) -> void:
	dungeon.exit_room = _farthest_room(dungeon)
	while not _is_ready(rules, dungeon):
		var room := rules.exit_area(dungeon.rooms[dungeon.exit_room])
		dungeon.rooms[dungeon.exit_room] = room
		RoomShapes.open(dungeon.rows, room)
		dungeon.rows = _without_tight_places(dungeon.rows, rules.corridor_width)
		dungeon.exit_room = _farthest_room(dungeon)
	dungeon.start = start_of(dungeon.rooms)
	dungeon.exit = Vector2(_middle(dungeon.rooms[dungeon.exit_room])) + Vector2(0.5, 0.5)


static func _is_ready(rules: DungeonRules, dungeon: Dungeon) -> bool:
	var room := dungeon.rooms[dungeon.exit_room]
	return room == rules.exit_area(room) and RoomShapes.is_open(dungeon.rows, room)


static func _farthest_room(dungeon: Dungeon) -> int:
	var steps := TileSteps.from(dungeon.rows, _middle(dungeon.rooms[0]))
	dungeon.steps_from_start = steps
	var longest := -1
	var farthest := 0
	for index in dungeon.rooms.size():
		var middle := _middle(dungeon.rooms[index])
		var way := steps[middle.y * dungeon.rows[0].length() + middle.x]
		if way > longest:
			longest = way
			farthest = index
	return farthest


static func _place_enemies(rules: DungeonRules, rng: Rng, dungeon: Dungeon) -> void:
	dungeon.enemies.append(PackedVector2Array())
	var roles: Dictionary[int, RoomPlan.Role] = {}
	if rules.mix != null:
		roles = RoomPlan.roles(rules, dungeon)
	for index in range(1, dungeon.rooms.size()):
		if rules.boss != null and index == dungeon.exit_room:
			dungeon.enemies.append(PackedVector2Array([dungeon.exit + BOSS_FROM_EXIT]))
			continue
		var places := _hidden_places(dungeon, dungeon.rooms[index], rules.sight_in(index))
		var count := _count(rules, rng, dungeon, roles, index)
		dungeon.enemies.append(_group(rng, places, count))


## How many enemies the room gets. On a mixed floor it also notes how many of them are threats.
static func _count(
	rules: DungeonRules,
	rng: Rng,
	dungeon: Dungeon,
	roles: Dictionary[int, RoomPlan.Role],
	room: int
) -> int:
	if rules.mix == null:
		return rng.range_int(rules.enemies_min, rules.enemies_max)
	var drawn := rules.mix.draw(roles[room], rng)
	if drawn.y > 0:
		dungeon.threats[room] = drawn.y
	return drawn.x + drawn.y


## `count` of `places`, or all of them when there are fewer.
static func _group(rng: Rng, places: PackedVector2Array, count: int) -> PackedVector2Array:
	var group := PackedVector2Array()
	while group.size() < count and not places.is_empty():
		var chosen := rng.range_int(0, places.size() - 1)
		group.append(places[chosen])
		places.remove_at(chosen)
	return group


## The middles of the floor tiles of a room, but the exit, from where the start is not noticed.
static func _hidden_places(dungeon: Dungeon, room: Rect2i, sight: float) -> PackedVector2Array:
	var places := PackedVector2Array()
	for y in range(room.position.y, room.end.y):
		for x in range(room.position.x, room.end.x):
			var place := Vector2(x + 0.5, y + 0.5)
			var seen := AttackRules.is_in_reach(place, dungeon.start, sight)
			var taken := place == dungeon.exit or dungeon.rows[y][x] == FloorMap.WALL
			if not seen and not taken:
				places.append(place)
	return places
