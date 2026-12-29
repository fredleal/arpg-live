class_name RunData
extends RefCounted
## The start of a run and the player's commands, from plain data. The format: `docs/scenarios.md`.

const KEYS: Array[String] = ["seed", "bounds", "actors", "commands"]
const RULE_KEYS: Array[String] = [
	"chests", "reactions", "power_ups", "waves", "win", "companion", "rewards", "close_attackers"
]
const PLAIN_KEYS := ["developer", "floor", "exit", "loot_seed", "class", "run_events", "gold"]
const OPTIONAL_KEYS := PLAIN_KEYS + RULE_KEYS + RuleData.KEYS
const MAX_TICKS := 216000  # One hour. A longer run would freeze the game while it is replayed.
const MAX_FLOOR_SIDE := 256  # Tiles. A larger floor would be slow to search.
const MAX_ACTORS := 1000  # With the added ones. More would make each tick too slow.

var simulation: Simulation
var last_command_tick := 0  # The highest tick that has a command.

var _commands: Dictionary[int, Array] = {}


## Problems go to `check`: do not advance a run with any. The caller checks `KEYS` and the optional.
static func read(data: Dictionary, check: DataCheck) -> RunData:
	var run := RunData.new()
	var bounds := _read_bounds(data, check)
	var developer := check.boolean(data, "developer", "run")
	run.simulation = Simulation.new(check.integer(data, "seed", "run"), bounds, developer)
	if data.has("loot_seed"):
		run.simulation.rng.reseed(check.integer(data, "loot_seed", "run"))
	run.simulation.hero_class = check.text(data, "class", "run")
	if data.has("floor"):
		run.simulation.floor_map = _read_floor(data, bounds, check)
	RuleData.read_into(run.simulation, data, check)
	PowerUpData.read_into(run.simulation, data, check)
	if data.has("exit"):
		_read_exit(run.simulation, data["exit"], check)
	var actors := check.list(data, "actors", "run")
	var commands := command_list(data, check)
	if commands.size() > MAX_TICKS:
		check.fail("run", "at most %d commands" % MAX_TICKS)
	elif actors.size() + commands.reduce(_count_added, 0) + WaveData.count(data) > MAX_ACTORS:
		check.fail("run", "at most %d actors" % MAX_ACTORS)
	else:
		run._read_actors(actors, check)
		_read_after_actors(run.simulation, data, check)
		run._read_commands(commands, check)
	return run


## The guard, rooms and chests. A guard that does not exist is taken out.
static func _read_after_actors(into: Simulation, data: Dictionary, check: DataCheck) -> void:
	_check_guard(into, check)
	CompanionData.read_into(into, data, check)
	WaveData.read_into(into, data, check)
	RewardData.read_into(into, data, check)
	ChestData.read_into(into, data, check)
	RunEventData.read_into(into, data, check)
	GoldData.read_into(into, data, check)


static func _count_added(count: int, command: Variant) -> int:
	return count + int(command is Dictionary and command.has("add"))


## A list, or the text that `CommandPack` makes of a long one.
static func command_list(data: Dictionary, check: DataCheck) -> Array:
	var value: Variant = data.get("commands")
	if value is String:
		return CommandPack.unpack(value, check)
	return check.list(data, "commands", "run")


## The `ticks` of a recording or a scenario: how long it lasts.
static func read_ticks(data: Dictionary, where: String, check: DataCheck) -> int:
	var ticks := check.integer(data, "ticks", where)
	check.at_least(data, "ticks", 0, where)
	if ticks > MAX_TICKS:
		check.fail(where, "'ticks' must be at most %d" % MAX_TICKS)
	return ticks


static func _read_bounds(data: Dictionary, check: DataCheck) -> Rect2:
	var area := check.numbers(data, "bounds", "run", 4)
	if data.has("bounds") and (area[2] <= 0 or area[3] <= 0):
		check.fail("run", "'bounds' must have a width and a height above 0")
	return Rect2(area[0], area[1], area[2], area[3])


## After the floor: an exit in a wall moves to the floor, like any other point.
static func _read_exit(into: Simulation, value: Variant, check: DataCheck) -> void:
	var data := check.object(value, "exit", ["position", "radius"], ["guard"])
	into.exit_point = into.inside_bounds(check.point(data, "position", "exit"))
	into.exit_radius = check.number(data, "radius", "exit")
	if data.has("radius") and into.exit_radius <= 0:
		check.fail("exit", "'radius' must be above 0")
	if data.has("guard"):
		into.exit_guard = check.integer(data, "guard", "exit")
		# 0 would mean no guard, so it is as wrong as an id that no actor has.
		if into.exit_guard < 2:
			into.exit_guard = 0
			check.fail("exit", "'guard' must be the id of an actor other than the hero")


static func _check_guard(into: Simulation, check: DataCheck) -> void:
	if into.exit_guard != 0 and into.actor(into.exit_guard) == null:
		check.fail("exit", "'guard' must be the id of an actor other than the hero")
		into.exit_guard = 0


## The rows of `floor`, which cover `bounds` exactly. Returns null when they do not.
static func _read_floor(data: Dictionary, bounds: Rect2, check: DataCheck) -> FloorMap:
	var corner := Vector2i(bounds.position)
	var size := Vector2i(bounds.size)
	if Vector2(corner) != bounds.position or Vector2(size) != bounds.size:
		check.fail("run", "'bounds' of a floor must be whole numbers")
	elif maxi(size.x, size.y) > MAX_FLOOR_SIDE:
		check.fail("run", "a floor has at most %d tiles on a side" % MAX_FLOOR_SIDE)
	else:
		var rows := check.list(data, "floor", "run")
		var fits := func(row: Variant) -> bool: return _is_row(row, size.x)
		if rows.size() == size.y and rows.all(fits) and "".join(rows).contains(FloorMap.FLOOR):
			var map := FloorMap.new(corner, PackedStringArray(rows))
			if map.corner_gap() == Vector2i(-1, -1):
				return map
			check.fail("run", "'floor' has two floor tiles that touch only at a corner")
			return null
		var message := "'floor' must be %d rows of %d tiles, '%s' or '%s', with some floor"
		check.fail("run", message % [size.y, size.x, FloorMap.FLOOR, FloorMap.WALL])
	return null


static func _is_row(row: Variant, width: int) -> bool:
	if not row is String or row.length() != width:
		return false
	return row.count(FloorMap.FLOOR) + row.count(FloorMap.WALL) == width


func advance() -> void:
	var commands: Array[SimCommand] = []
	commands.assign(_commands.get(simulation.tick_count + 1, []))
	simulation.step(commands)


## Actor ids are the positions in the list, from 1, so a hunter can name a later actor. All are read
## before any is added: finding free places in a crowd is slow, so a refused run adds no bodies.
func _read_actors(actors: Array, check: DataCheck) -> void:
	var read: Array[Dictionary] = []
	var kinds: Array[ActorStats] = []
	var places: Array[Vector2] = []
	for index in actors.size():
		var where := "actor %d" % (index + 1)
		var data := check.object(actors[index], where, ActorData.KEYS, ActorData.RUN_KEYS)
		read.append(data)
		kinds.append(ActorData.read_stats(data, where, check))
		places.append(check.point(data, "position", where))
	var hunts: Dictionary[int, int] = {}
	for index in read.size():
		if not check.errors.is_empty():
			kinds[index].body_radius = 0.0
		var id := simulation.add_actor(kinds[index], places[index])
		_read_extras(id, read[index], check, hunts)
	for id: int in hunts:
		if hunts[id] == id or simulation.actor(hunts[id]) == null:
			check.fail("actor %d" % id, "'hunts' must be the id of another actor")
		else:
			simulation.hunt(id, hunts[id])


## What an actor has at the start besides its stats and place.
func _read_extras(id: int, data: Dictionary, check: DataCheck, hunts: Dictionary[int, int]) -> void:
	var where := "actor %d" % id
	LootData.read_start(simulation.actor(id), data, where, check)
	if data.has("room"):
		_read_room(id, data, where, check)
	if data.has("hunts"):
		hunts[id] = check.integer(data, "hunts", where)


func _read_room(id: int, data: Dictionary, where: String, check: DataCheck) -> void:
	var area := check.numbers(data, "room", where, 4)
	if area[2] <= 0 or area[3] <= 0:
		check.fail(where, "'room' must have a width and a height above 0")
	else:
		simulation.keep_in(id, Rect2(area[0], area[1], area[2], area[3]))


func _read_commands(commands: Array, check: DataCheck) -> void:
	for index in commands.size():
		_read_command(commands[index], "command %d" % (index + 1), check)


func _read_command(value: Variant, where: String, check: DataCheck) -> void:
	var data := check.object(value, where, ["tick"], ["actor", "at"] + CommandData.KINDS)
	var tick := check.integer(data, "tick", where)
	if data.has("tick") and tick < 1:
		check.fail(where, "tick %d is never reached, the first one is 1" % tick)
	var command := CommandData.read(data, where, check)
	if command == null:
		return
	_commands.get_or_add(tick, []).append(command)
	last_command_tick = maxi(last_command_tick, tick)
