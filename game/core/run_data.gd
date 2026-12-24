class_name RunData
extends RefCounted
## The start of a run and the player's commands, read from plain data. Scenarios use it, and
## recordings can. The format is in `docs/scenarios.md`. It reads no file.

const KEYS: Array[String] = ["seed", "bounds", "actors", "commands"]

var simulation: Simulation
## The highest tick that has a command.
var last_command_tick := 0

var _commands: Dictionary[int, Array] = {}


## Problems go to `check`: do not advance a run that has any. The caller checks for unknown or
## missing `KEYS`.
static func read(data: Dictionary, check: DataCheck) -> RunData:
	var run := RunData.new()
	var area := check.numbers(data, "bounds", "run", 4)
	var bounds := Rect2(area[0], area[1], area[2], area[3])
	run.simulation = Simulation.new(check.integer(data, "seed", "run"), bounds)
	run._read_actors(check.list(data, "actors", "run"), check)
	var commands := check.list(data, "commands", "run")
	for index in commands.size():
		run._read_command(commands[index], "command %d" % (index + 1), check)
	return run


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
		var required := ["position", "speed", "max_health", "detection", "attack"]
		var data := check.object(actors[index], where, required, ["hunts"])
		var id := simulation.add_actor(
			_read_stats(data, where, check), check.point(data, "position", where)
		)
		if data.has("hunts"):
			hunts[id] = check.integer(data, "hunts", where)
	for id: int in hunts:
		if hunts[id] == id or simulation.actor(hunts[id]) == null:
			check.fail("actor %d" % id, "'hunts' must be the id of another actor")
		else:
			simulation.hunt(id, hunts[id])


func _read_stats(data: Dictionary, where: String, check: DataCheck) -> ActorStats:
	var stats := ActorStats.new()
	stats.speed = check.number(data, "speed", where)
	stats.max_health = check.integer(data, "max_health", where)
	stats.detection = check.number(data, "detection", where)
	var attack := check.object(
		data.get("attack", {}), where + " attack", ["damage", "reach", "cooldown_ticks"]
	)
	stats.attack = AttackStats.new()
	stats.attack.damage = check.integer(attack, "damage", where)
	stats.attack.reach = check.number(attack, "reach", where)
	stats.attack.cooldown_ticks = check.integer(attack, "cooldown_ticks", where)
	return stats


func _read_command(value: Variant, where: String, check: DataCheck) -> void:
	var data := check.object(value, where, ["tick", "actor"], ["move", "attack"])
	var tick := check.integer(data, "tick", where)
	var actor := check.integer(data, "actor", where)
	if data.has("move") == data.has("attack"):
		check.fail(where, "needs exactly one of 'move' and 'attack'")
		return
	if data.has("tick") and tick < 1:
		check.fail(where, "tick %d is never reached, the first one is 1" % tick)
	var command: SimCommand
	if data.has("move"):
		command = SimCommand.move(actor, check.point(data, "move", where))
	else:
		command = SimCommand.attack(actor, check.integer(data, "attack", where))
	if not _commands.has(tick):
		_commands[tick] = []
	_commands[tick].append(command)
	last_command_tick = maxi(last_command_tick, tick)
