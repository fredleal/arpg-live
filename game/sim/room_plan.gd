class_name RoomPlan
extends RefCounted
## What each room of a mixed floor is for, by how far it is to walk from the start: the first may
## open the floor, and then a common room and a rest take turns (`RoomMix`).

enum Role { OPENING, COMMON, REST }


## The rooms but that of the start and `boss_room` (-1 for none), the nearest first.
static func walk(dungeon: Dungeon, boss_room: int) -> Array[int]:
	var keys: Array[Vector2i] = []
	for index in range(1, dungeon.rooms.size()):
		if index != boss_room:
			keys.append(Vector2i(_steps_to(dungeon, index), index))
	keys.sort()
	var rooms: Array[int] = []
	for key: Vector2i in keys:
		rooms.append(key.y)
	return rooms


## The role of every room of `walk`.
static func roles(rules: DungeonRules, dungeon: Dungeon) -> Dictionary[int, Role]:
	var rooms := walk(dungeon, dungeon.exit_room if rules.boss else -1)
	var opens := 1 if rules.mix.opening > 0 else 0
	var found: Dictionary[int, Role] = {}
	for step in rooms.size():
		var turn := Role.COMMON if (step - opens) % 2 == 0 else Role.REST
		found[rooms[step]] = Role.OPENING if step < opens else turn
	return found


static func _steps_to(dungeon: Dungeon, room: int) -> int:
	var middle := dungeon.rooms[room].position + dungeon.rooms[room].size / 2
	return dungeon.steps_from_start[middle.y * dungeon.rows[0].length() + middle.x]
