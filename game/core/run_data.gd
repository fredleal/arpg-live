class_name RunData
extends RefCounted
## The start of a run and the player's commands, read from plain data. Scenarios use it, and
## recordings can. The format is in `docs/scenarios.md`. It reads no file.

const KEYS: Array[String] = ["seed", "bounds", "actors", "commands"]
const OPTIONAL_KEYS: Array[String] = ["developer"]
## One hour at 60 ticks per second. A longer run would freeze the game while it is replayed.
const MAX_TICKS := 216000

var simulation: Simulation
## The highest tick that has a command.
var last_command_tick := 0

var _commands: Dictionary[int, Array] = {}


## Problems go to `check`: do not advance a run that has any. The caller checks for unknown or
## missing `KEYS` and `OPTIONAL_KEYS`.
static func read(data: Dictionary, check: DataCheck) -> RunData:
	var run := RunData.new()
	var bounds := _read_bounds(data, check)
	var developer := check.boolean(data, "developer", "run")
	run.simulation = Simulation.new(check.integer(data, "seed", "run"), bounds, developer)
	run._read_actors(check.list(data, "actors", "run"), check)
	var commands := command_list(data, check)
	for index in commands.size():
		run._read_command(commands[index], "command %d" % (index + 1), check)
	return run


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


## Steps the simulation once, with the commands of the tick that it runs.
func advance() -> void:
	var commands: Array[SimCommand] = []
	commands.assign(_commands.get(simulation.tick_count + 1, []))
	simulation.step(commands)


## Actor ids are the positions in the list, from 1, so a hunter can name an actor that comes later.
func _read_actors(actors: Array, check: DataCheck) -> void:
	var hunts: Dictionary[int, int] = {}
	for index in actors.size():
		var where := "actor %d" % (index + 1)
		var data := check.object(actors[index], where, ActorData.KEYS, ActorData.OPTIONAL_KEYS)
		var id := simulation.add_actor(
			ActorData.read_stats(data, where, check), check.point(data, "position", where)
		)
		if data.has("hunts"):
			hunts[id] = check.integer(data, "hunts", where)
	for id: int in hunts:
		if hunts[id] == id or simulation.actor(hunts[id]) == null:
			check.fail("actor %d" % id, "'hunts' must be the id of another actor")
		else:
			simulation.hunt(id, hunts[id])


func _read_command(value: Variant, where: String, check: DataCheck) -> void:
	var data := check.object(value, where, ["tick"], ["actor"] + CommandData.KINDS)
	var tick := check.integer(data, "tick", where)
	if data.has("tick") and tick < 1:
		check.fail(where, "tick %d is never reached, the first one is 1" % tick)
	var command := CommandData.read(data, where, check)
	if command == null:
		return
	if not _commands.has(tick):
		_commands[tick] = []
	_commands[tick].append(command)
	last_command_tick = maxi(last_command_tick, tick)
