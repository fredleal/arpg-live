class_name DungeonChests
extends RefCounted
## Puts chests in some rooms of a dungeon that no shortest way from the start to the exit enters.


static func place(rules: DungeonRules, rng: Rng, dungeon: Dungeon) -> void:
	dungeon.steps_from_exit = TileSteps.from(dungeon.rows, Vector2i(dungeon.exit.floor()))
	for room in range(1, dungeon.rooms.size()):
		# The draw first: the rest is only done for the few rooms that it picks.
		if room == dungeon.exit_room or rng.range_int(1, 100) > rules.chest_percent:
			continue
		if is_on_way(dungeon, room, dungeon.steps_from_start):
			continue
		var places := _places(dungeon, room)
		if not places.is_empty():
			dungeon.chests[room] = places[rng.range_int(0, places.size() - 1)]


## Whether some shortest way, in tile steps, from the start to the exit has a tile in the room.
## `from_start` is given, so that a check can count its own.
static func is_on_way(dungeon: Dungeon, room: int, from_start: PackedInt32Array) -> bool:
	var from_exit := dungeon.steps_from_exit
	var width := dungeon.rows[0].length()
	var shortest := from_start[int(dungeon.exit.y) * width + int(dungeon.exit.x)]
	var area := dungeon.rooms[room]
	for y in range(area.position.y, area.end.y):
		for x in range(area.position.x, area.end.x):
			var index := y * width + x
			if from_start[index] >= 0 and from_start[index] + from_exit[index] == shortest:
				return true
	return false


static func has_floor_around(rows: PackedStringArray, tile: Vector2i) -> bool:
	for y in range(tile.y - 1, tile.y + 2):
		if rows[y].substr(tile.x - 1, 3) != FloorMap.FLOOR.repeat(3):
			return false
	return true


## The middles of the tiles of the room with floor around them and no enemy.
static func _places(dungeon: Dungeon, room: int) -> PackedVector2Array:
	var places := PackedVector2Array()
	var area := dungeon.rooms[room]
	for y in range(area.position.y, area.end.y):
		for x in range(area.position.x, area.end.x):
			var at := Vector2(x + 0.5, y + 0.5)
			var free := not dungeon.enemies[room].has(at)
			if free and has_floor_around(dungeon.rows, Vector2i(x, y)):
				places.append(at)
	return places
