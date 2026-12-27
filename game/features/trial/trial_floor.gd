class_name TrialFloor
extends RefCounted
## The floor of the companion prototype: a dungeon with a group of `trial_groups.tres` in each room,
## one room that shuts with the waves of `trial_waves.tres`, and the boss in the last room.

const RULES: DungeonRules = preload("res://features/trial/trial_dungeon.tres")
const GROUPS: WavePlan = preload("res://features/trial/trial_groups.tres")
const WAVES: WavePlan = preload("res://features/trial/trial_waves.tres")
## Percent of the game, so that a run lasts long enough.
const ENEMY_HEALTH := 228
const ENEMY_DAMAGE := 12
## How many dungeons are tried for a room to shut, and how far apart their seeds are.
const TRIES := 100
const SEED_STEP := 1000003


## A dungeon of the seed with a room that every way from the start to the boss crosses.
static func make(seed_value: int) -> Dungeon:
	var dungeon: Dungeon = null
	for attempt in TRIES:
		dungeon = DungeonGenerator.generate(RULES, seed_value + attempt * SEED_STEP)
		if shut_room(dungeon) > 0:
			break
	return dungeon


## Of the rooms that nobody gets past, the one farthest from the start, or 0 when there is none.
static func shut_room(dungeon: Dungeon) -> int:
	var found := 0
	var farthest := -1
	for room in range(1, dungeon.rooms.size()):
		var middle := dungeon.rooms[room].get_center()
		var way := dungeon.steps_from_start[middle.y * dungeon.rows[0].length() + middle.x]
		if room != dungeon.exit_room and way > farthest and _is_in_the_way(dungeon, room):
			found = room
			farthest = way
	return found


## Puts the groups, the room that shuts and the boss in `simulation`, whose floor is that of the
## dungeon. The farther a room is from the start, the later its group is in the file.
static func fill(simulation: Simulation, dungeon: Dungeon, hero_id: int) -> void:
	var shut := shut_room(dungeon)
	var others := range(1, dungeon.rooms.size()).filter(
		func(room: int) -> bool: return room != shut and room != dungeon.exit_room
	)
	others.sort_custom(func(a: int, b: int) -> bool: return _way(dungeon, a) < _way(dungeon, b))
	for index in others.size():
		var group := GROUPS.waves[mini(index, GROUPS.waves.size() - 1)]
		_add_group(simulation, group, dungeon.enemies[others[index]], hero_id)
	if shut > 0:
		simulation.waves.add(dungeon.rooms[shut], _plan())
	_add_boss(simulation, dungeon, hero_id)


static func _way(dungeon: Dungeon, room: int) -> int:
	var middle := dungeon.rooms[room].get_center()
	return dungeon.steps_from_start[middle.y * dungeon.rows[0].length() + middle.x]


static func _is_in_the_way(dungeon: Dungeon, room: int) -> bool:
	var rows := dungeon.rows.duplicate()
	var area := dungeon.rooms[room]
	for y in range(area.position.y, area.end.y):
		for x in range(area.position.x, area.end.x):
			rows[y][x] = FloorMap.WALL
	var steps := TileSteps.from(rows, Vector2i(dungeon.start.floor()))
	return steps[int(dungeon.exit.y) * rows[0].length() + int(dungeon.exit.x)] < 0


static func _add_group(
	simulation: Simulation, group: Wave, places: PackedVector2Array, hero_id: int
) -> void:
	var ids := PackedInt32Array()
	for index in mini(group.enemies.size(), places.size()):
		ids.append(simulation.add_actor(_enemy(group.enemies[index]), places[index]))
		simulation.hunt(ids[-1], hero_id)
	simulation.rewards.rooms.append(ids)


## The boss keeps to the room of the exit, and the exit stays shut while it lives.
static func _add_boss(simulation: Simulation, dungeon: Dungeon, hero_id: int) -> void:
	var at := dungeon.enemies[dungeon.exit_room][0]
	var id := simulation.add_actor(_enemy(RULES.boss), at)
	simulation.hunt(id, hero_id)
	simulation.keep_in(id, Rect2(dungeon.rooms[dungeon.exit_room]))
	simulation.exit_guard = id


## The waves of the file with the enemies of this prototype.
static func _plan() -> WavePlan:
	var plan: WavePlan = WAVES.duplicate()
	plan.waves = []
	for wave: Wave in WAVES.waves:
		var made := Wave.new()
		made.enemies.assign(wave.enemies.map(_enemy))
		plan.waves.append(made)
	return plan


static func _enemy(of: ActorStats) -> ActorStats:
	# A copy, so that taking the drops away never changes the file of the kind.
	var stats: ActorStats = FloorRules.scaled(of, ENEMY_HEALTH, ENEMY_DAMAGE).duplicate()
	stats.drops = null
	return stats
