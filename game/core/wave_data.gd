class_name WaveData
extends RefCounted
## The rooms with waves of a run as plain data, in both directions. The format is in
## `docs/scenarios.md`.

const KEYS: Array[String] = [
	"area", "waves", "pause_ticks", "warning_ticks", "min_distance", "max_alive", "margin"
]
## An enemy of a wave has no place, prey, room or items: the rules give it those, or none.
const NOT_OF_ENEMIES: Array[String] = ["position", "hunts", "room", "wears"]
const WIN := "waves"


## How many enemies the waves of the data add, also when the data is wrong.
static func count(data: Dictionary) -> int:
	var total := 0
	for room: Variant in _list(data.get("waves")):
		if room is Dictionary:
			for wave: Variant in _list(room.get("waves")):
				total += _list(wave).size()
	return total


## Adds the rooms and what wins to `simulation`, whose floor is already there.
static func read_into(simulation: Simulation, data: Dictionary, check: DataCheck) -> void:
	if data.has("win"):
		if str(data["win"]) != WIN or not data.has("waves"):
			check.fail("run", "'win' can only be 'waves', in a run with 'waves'")
		simulation.waves.wins = true
	if not data.has("waves"):
		return
	if simulation.floor_map == null:
		check.fail("run", "'waves' need a 'floor'")
	var rooms := check.list(data, "waves", "run")
	for index in rooms.size():
		_read_room(simulation, rooms[index], "waves %d" % (index + 1), check)


## Nothing for a run without rooms with waves, so that other recordings are written as before.
static func write_into(run: WaveRun, data: Dictionary) -> void:
	if run.wins:
		data["win"] = WIN
	if not run.arenas.is_empty():
		data["waves"] = run.arenas.map(_write_room)


static func _list(value: Variant) -> Array:
	return value if value is Array else []


static func _read_room(
	simulation: Simulation, value: Variant, where: String, check: DataCheck
) -> void:
	var data := check.object(value, where, KEYS)
	var area := check.numbers(data, "area", where, 4)
	var room := Rect2i(int(area[0]), int(area[1]), int(area[2]), int(area[3]))
	if area[2] <= 0 or area[3] <= 0 or Rect2(room) != Rect2(area[0], area[1], area[2], area[3]):
		check.fail(where, "'area' must be whole numbers, with a width and a height above 0")
	# The rules go through every tile of a room, so one beyond the floor would freeze the game.
	elif not simulation.bounds.abs().encloses(Rect2(room)):
		check.fail(where, "'area' must be inside 'bounds'")
	var plan := WavePlan.new()
	plan.pause_ticks = check.integer(data, "pause_ticks", where)
	plan.warning_ticks = check.integer(data, "warning_ticks", where)
	plan.min_distance = check.number(data, "min_distance", where)
	plan.max_alive = check.integer(data, "max_alive", where)
	plan.margin = check.number(data, "margin", where)
	for key: String in ["pause_ticks", "min_distance", "margin"]:
		check.at_least(data, key, 0, where)
	check.at_least(data, "warning_ticks", 1, where)
	check.at_least(data, "max_alive", 1, where)
	_read_waves(plan, check.list(data, "waves", where), where, check)
	simulation.waves.add(room, plan)


static func _read_waves(plan: WavePlan, waves: Array, where: String, check: DataCheck) -> void:
	if waves.is_empty():
		check.fail(where, "'waves' is empty")
	for index in waves.size():
		var wave := Wave.new()
		var enemies := _list(waves[index])
		if enemies.is_empty():
			check.fail(where, "a wave is a list of enemies, not empty")
		for enemy: Variant in enemies:
			wave.enemies.append(_read_enemy(enemy, "%s wave %d" % [where, index + 1], check))
		plan.waves.append(wave)


static func _read_enemy(value: Variant, where: String, check: DataCheck) -> ActorStats:
	var of_enemy := func(key: String) -> bool: return not key in NOT_OF_ENEMIES
	var required := ActorData.KEYS.filter(of_enemy)
	var data := check.object(value, where, required, ActorData.OPTIONAL_KEYS.filter(of_enemy))
	return ActorData.read_stats(data, where, check)


static func _write_room(arena: Arena) -> Dictionary:
	var area := arena.area
	var plan := arena.plan
	return {
		"area": [area.position.x, area.position.y, area.size.x, area.size.y],
		"waves": plan.waves.map(func(wave: Wave) -> Array: return wave.enemies.map(_write_enemy)),
		"pause_ticks": plan.pause_ticks,
		"warning_ticks": plan.warning_ticks,
		"min_distance": plan.min_distance,
		"max_alive": plan.max_alive,
		"margin": plan.margin,
	}


static func _write_enemy(stats: ActorStats) -> Dictionary:
	var data := ActorData.write(stats, Vector2.ZERO, 0)
	data.erase("position")
	return data
