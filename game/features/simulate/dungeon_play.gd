class_name DungeonPlay
extends RefCounted
## Plays the dungeon of one seed with `DungeonRobot`: records it, checks it after every tick and
## replays it.

const RULES: DungeonRules = preload("res://features/dungeon/dungeon.tres")
## Meters around the exit of the generator in which the hero has arrived.
const EXIT_RADIUS := 1.0
## Three minutes of game time: several times what a run takes.
const LIMIT := 180 * Simulation.TICKS_PER_SECOND

var limit := LIMIT
## For tests: it can break the state after a tick, before the checks.
var after_step := Callable()
## The run so far, ready to save. It ends at the tick of a broken rule.
var recording: Dictionary

var _seed: int
## The kind of the actor that hit the hero last.
var _last_hitter := ""


func _init(seed_value: int) -> void:
	_seed = seed_value


## Returns `ticks`, the final state `hash`, the `outcome`, the `killer` of a lost run and
## `failure`, which is empty when no rule broke.
func play() -> Dictionary:
	var simulation := _simulation()
	recording = Recording.of_start(simulation)
	var failure := _run(simulation)
	recording["ticks"] = simulation.tick_count
	var state := StateHash.of(simulation)
	if failure.is_empty() and RobotFight.replayed_hash(recording) != state:
		failure = {"actor": 0, "rule": "replay gives the same state"}
	if not failure.is_empty():
		failure.merge({"seed": _seed, "tick": simulation.tick_count, "hash": state})
	var outcome := Outcome.of(simulation, DungeonRobot.HERO)
	return {
		"ticks": simulation.tick_count,
		"hash": state,
		"outcome": outcome,
		"killer": _last_hitter if outcome == Outcome.Result.LOST else "",
		"failure": failure,
	}


func _simulation() -> Simulation:
	var dungeon := DungeonGenerator.generate(RULES, _seed)
	var simulation := Simulation.new(_seed, DungeonRun.bounds_of(dungeon))
	DungeonRun.fill(simulation, dungeon, RULES.enemy)
	simulation.exit_point = dungeon.exit
	simulation.exit_radius = EXIT_RADIUS
	return simulation


func _run(simulation: Simulation) -> Dictionary:
	var check := FightCheck.new(simulation)
	var failure := {}
	while failure.is_empty() and simulation.tick_count < limit:
		if Outcome.of(simulation, DungeonRobot.HERO) != Outcome.Result.ONGOING:
			break
		var commands := DungeonRobot.commands(simulation)
		for command in commands:
			Recording.add_command(recording, simulation.tick_count + 1, command)
		simulation.step(commands)
		_note_hits(simulation)
		if after_step.is_valid():
			after_step.call(simulation)
		failure = check.after_tick()
	return failure


func _note_hits(simulation: Simulation) -> void:
	for event: SimEvent in simulation.events:
		if event.kind == SimEvent.Kind.HIT and event.target == DungeonRobot.HERO:
			var stats := simulation.actor(event.actor).stats
			_last_hitter = stats.resource_path.get_file().get_basename()
