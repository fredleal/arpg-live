class_name DungeonFaults
extends RefCounted
## What a generated dungeon gets wrong, for the tests and `task dungeon`. A good one has no faults.


static func of(rules: DungeonRules, dungeon: Dungeon) -> Array[String]:
	var faults: Array[String] = []
	if dungeon.rooms.size() < rules.rooms_min or dungeon.rooms.size() > rules.rooms_max:
		faults.append("wrong number of rooms")
	if dungeon.rows.size() != rules.size or dungeon.rows[0].length() != rules.size:
		faults.append("wrong size of the map")
	if dungeon.floor_map().corner_gap().x >= 0:
		faults.append("floor tiles touch only at a corner")
	if _has_narrow_floor(dungeon.rows, rules.corridor_width):
		faults.append("a passage is too narrow")
	for index: int in [0, dungeon.exit_room]:
		if not RoomShapes.is_open(dungeon.rows, dungeon.rooms[index]):
			faults.append("the start or exit room is not open")
	var from_start := _check_ways(dungeon, faults)
	_check_enemies(rules, dungeon, faults)
	if rules.boss != null:
		_check_boss_room(rules, dungeon, faults)
	_check_chests(dungeon, from_start, faults)
	if rules.elite != null and not dungeon.threats.has(dungeon.elite_room):
		faults.append("the floor has no elite")
	return faults


## Returns the steps from the start, counted here again: the check does not trust the generator's.
static func _check_ways(dungeon: Dungeon, faults: Array[String]) -> PackedInt32Array:
	var steps := TileSteps.from(dungeon.rows, Vector2i(dungeon.start.floor()))
	var width := dungeon.rows[0].length()
	var ways: Array[int] = []
	for room: Rect2i in dungeon.rooms:
		var middle := room.position + room.size / 2
		ways.append(steps[middle.y * width + middle.x])
	if ways.has(-1):
		faults.append("a room cannot be reached")
	if ways[dungeon.exit_room] != ways.max():
		faults.append("the exit is not the farthest from the start")
	return steps


static func _check_enemies(rules: DungeonRules, dungeon: Dungeon, faults: Array[String]) -> void:
	_check_counts(rules, dungeon, faults)
	for index in dungeon.enemies.size():
		# The boss keeps to its room, so it notices nobody from there (`BossRules`).
		var boss := rules.boss != null and index == dungeon.exit_room
		for position: Vector2 in dungeon.enemies[index]:
			if not boss and AttackRules.is_in_reach(position, dungeon.start, rules.sight_in(index)):
				faults.append("an enemy sees the start")
			if not dungeon.floor_map().is_floor(position):
				faults.append("an enemy stands in a wall")


## Each room but those of the start and of the boss holds as many as its numbers allow.
static func _check_counts(rules: DungeonRules, dungeon: Dungeon, faults: Array[String]) -> void:
	var roles: Dictionary[int, RoomPlan.Role] = {}
	if rules.mix != null:
		roles = RoomPlan.roles(rules, dungeon)
	for index in range(1, dungeon.enemies.size()):
		var count := dungeon.enemies[index].size()
		var right := count >= rules.enemies_min and count <= rules.enemies_max
		if roles.has(index):
			var threats: int = dungeon.threats.get(index, 0)
			right = rules.mix.allows(roles[index], count - threats, threats)
		if not right and (rules.boss == null or index != dungeon.exit_room):
			faults.append("a room has the wrong number of enemies")


## The room of the exit fills its cell and holds the boss, not on the exit, and no other enemy.
static func _check_boss_room(rules: DungeonRules, dungeon: Dungeon, faults: Array[String]) -> void:
	var room := dungeon.rooms[dungeon.exit_room]
	if room != rules.exit_area(room):
		faults.append("the room of the boss is too small")
	var inside: Array[Vector2] = []
	for group: PackedVector2Array in dungeon.enemies:
		for position: Vector2 in group:
			if Rect2(room).has_point(position):
				inside.append(position)
	if inside.size() != 1 or dungeon.enemies[dungeon.exit_room] != PackedVector2Array(inside):
		faults.append("the room of the boss holds not just the boss")
	elif inside[0].distance_to(dungeon.exit) <= DungeonRun.EXIT_RADIUS + rules.boss.body_radius:
		faults.append("the boss stands on the exit")


## A chest has floor on all eight sides, so it blocks no way, even if it were solid.
static func _check_chests(
	dungeon: Dungeon, from_start: PackedInt32Array, faults: Array[String]
) -> void:
	var width := dungeon.rows[0].length()
	for room: int in dungeon.chests:
		var tile := Vector2i(dungeon.chests[room].floor())
		var on_way := DungeonChests.is_on_way(dungeon, room, from_start)
		if room == 0 or room == dungeon.exit_room or on_way:
			faults.append("a chest is on the way to the exit")
		if from_start[tile.y * width + tile.x] < 0:
			faults.append("a chest cannot be reached")
		if not DungeonChests.has_floor_around(dungeon.rows, tile):
			faults.append("a chest can block a way")


## Whether some floor tile is in no square of floor as wide as a corridor, some such square cannot
## be reached from another by moving one tile at a time, which keeps the whole way that wide, or two
## of them meet in a passage narrower than that (`FloorWidth`).
static func _has_narrow_floor(rows: PackedStringArray, width: int) -> bool:
	var wide := TileGrid.new(rows.size())
	var corners := TileGrid.new(rows.size())
	var first := Vector2i(-1, -1)
	var square := FloorMap.FLOOR.repeat(width)
	for y in rows.size() - width + 1:
		for x in rows[y].length() - width + 1:
			# Most tiles are wall, and this skips them quickly.
			if rows[y].unicode_at(x) == square.unicode_at(0) and _is_square(rows, x, y, square):
				wide.carve(Rect2i(x, y, width, width))
				corners.carve(Rect2i(x, y, 1, 1))
				first = Vector2i(x, y)
	if wide.rows() != rows or _is_split(corners.rows(), first):
		return true
	return FloorWidth.narrow_spot(rows, width) != FloorWidth.NONE


static func _is_split(rows: PackedStringArray, start: Vector2i) -> bool:
	var reached := TileSteps.from(rows, start)
	return reached.size() - reached.count(-1) != "".join(rows).count(FloorMap.FLOOR)


static func _is_square(rows: PackedStringArray, x: int, y: int, square: String) -> bool:
	for row in range(y, y + square.length()):
		if rows[row].substr(x, square.length()) != square:
			return false
	return true
