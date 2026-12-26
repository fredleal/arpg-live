class_name RobotFight
extends RefCounted
## Plays one random fight from its seed: records it, checks it after every tick and replays it.

const LIMIT := 20 * Simulation.TICKS_PER_SECOND

## For tests: it can break the state after a tick, before the checks.
var after_step := Callable()
## The fight so far, ready to save. It ends at the tick of a broken rule.
var recording: Dictionary

var _seed: int
var _tally := FightTally.new()


func _init(seed_value: int) -> void:
	_seed = seed_value


## Returns `walls` (whether the floor had them), the `kinds` of its enemies, `ticks`, the final
## state `hash`, the `outcome`, the `counts` of `FightTally` and `failure`, which is empty when no
## rule broke.
func play() -> Dictionary:
	var robot := Robot.new(Rng.new(_seed))
	var simulation := robot.fight(_seed)
	recording = Recording.of_start(simulation)
	var failure := _run(robot, simulation)
	recording["ticks"] = simulation.tick_count
	var state := StateHash.of(simulation)
	if failure.is_empty() and replayed_hash(recording) != state:
		failure = {"actor": 0, "rule": "replay gives the same state"}
	if not failure.is_empty():
		failure.merge({"seed": _seed, "tick": simulation.tick_count, "hash": state})
	return {
		"walls": simulation.floor_map != null,
		"kinds": RandomKinds.of(simulation),
		"ticks": simulation.tick_count,
		"hash": state,
		"outcome": Outcome.of(simulation, Robot.HERO),
		"counts": _tally.counts,
		"failure": failure,
	}


func _run(robot: Robot, simulation: Simulation) -> Dictionary:
	var check := FightCheck.new(simulation)
	var failure := {}
	while failure.is_empty() and simulation.tick_count < LIMIT:
		if Outcome.of(simulation, Robot.HERO) != Outcome.Result.ONGOING:
			break
		var commands := robot.commands(simulation)
		for command in commands:
			Recording.add_command(recording, simulation.tick_count + 1, command)
		simulation.step(commands)
		_tally.add_tick(simulation, commands.size())
		if after_step.is_valid():
			after_step.call(simulation)
		failure = check.after_tick()
	return failure


## Through JSON, as a saved file would be.
static func replayed_hash(of_recording: Dictionary) -> String:
	var text := JSON.stringify(of_recording, "", false, true)
	var data: Dictionary = JSON.parse_string(text)
	return StateHash.of(Recording.replay(data, DataCheck.new()))
