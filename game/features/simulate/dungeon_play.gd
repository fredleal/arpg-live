class_name DungeonPlay
extends RefCounted
## Plays the dungeon of one seed with a robot: records, checks and replays it.

const RULES: DungeonRules = preload("res://features/dungeon/dungeon.tres")
## Three minutes of game time: several times what a run takes.
const LIMIT := 180 * Simulation.TICKS_PER_SECOND
const HABITS: RobotHabits = preload("res://features/simulate/careful_habits.tres")

var limit := LIMIT
## For tests: it can break the state after a tick, before the checks.
var after_step := Callable()
## The run so far, ready to save. It ends at the tick of a broken rule.
var recording: Dictionary
## The dungeon that is played. `task balance` changes it.
var rules: DungeonRules = RULES
## Whether the rules are checked after every tick and the run replayed. That costs most of the time.
var checked := true

var _seed: int
## Gives the commands for the next tick of a simulation.
var _robot: Callable = DungeonRobot.commands
## The robot of `_robot`, which alone would not keep it.
var _player: CarefulRobot
## The kind of the actor that hit the hero last.
var _last_hitter := ""
## The kinds the hero fought, and how many of each it killed.
var _met := {}
var _killed := {}


func _init(seed_value: int) -> void:
	_seed = seed_value


## The same, played by the `CarefulRobot`.
static func careful(seed_value: int) -> DungeonPlay:
	var run := DungeonPlay.new(seed_value)
	run._player = CarefulRobot.new(HABITS)
	run._robot = run._player.commands
	return run


## Returns `ticks`, the final state `hash`, the `outcome`, the `killer` of a lost run, the
## `health_left`, the kinds `met` and `killed`, and `failure`, which is empty when no rule broke.
func play() -> Dictionary:
	var simulation := _simulation()
	recording = Recording.of_start(simulation)
	var failure := _run(simulation)
	recording["ticks"] = simulation.tick_count
	var state := StateHash.of(simulation)
	if checked and failure.is_empty() and RobotFight.replayed_hash(recording) != state:
		failure = {"actor": 0, "rule": "replay gives the same state"}
	if not failure.is_empty():
		failure.merge({"seed": _seed, "tick": simulation.tick_count, "hash": state})
	var outcome := Outcome.of(simulation, DungeonRobot.HERO)
	return {
		"ticks": simulation.tick_count,
		"hash": state,
		"outcome": outcome,
		"killer": _last_hitter if outcome == Outcome.Result.LOST else "",
		"health_left": simulation.actor(DungeonRobot.HERO).health.current,
		"met": _met.keys(),
		"killed": _killed,
		"failure": failure,
	}


func _simulation() -> Simulation:
	var dungeon := DungeonGenerator.generate(rules, _seed)
	var simulation := Simulation.new(_seed, DungeonRun.bounds_of(dungeon))
	DungeonRun.fill(simulation, dungeon, rules)
	return simulation


func _run(simulation: Simulation) -> Dictionary:
	var check: FightCheck = FightCheck.new(simulation) if checked else null
	var failure := {}
	while failure.is_empty() and simulation.tick_count < limit:
		if Outcome.of(simulation, DungeonRobot.HERO) != Outcome.Result.ONGOING:
			break
		var commands: Array[SimCommand] = _robot.call(simulation)
		for command in commands:
			Recording.add_command(recording, simulation.tick_count + 1, command)
		simulation.step(commands)
		_note_events(simulation)
		if after_step.is_valid():
			after_step.call(simulation)
		if check != null:
			failure = check.after_tick()
	return failure


func _note_events(simulation: Simulation) -> void:
	for event: SimEvent in simulation.events:
		if event.kind == SimEvent.Kind.HIT:
			_note_hit(simulation, event)
		elif event.kind == SimEvent.Kind.DEATH and event.actor != DungeonRobot.HERO:
			var kind := _kind_of(simulation, event.actor)
			_killed[kind] = _killed.get(kind, 0) + 1


func _note_hit(simulation: Simulation, event: SimEvent) -> void:
	if event.target == DungeonRobot.HERO:
		_last_hitter = _kind_of(simulation, event.actor)
		_met[_last_hitter] = true
	elif event.actor == DungeonRobot.HERO:
		_met[_kind_of(simulation, event.target)] = true


static func _kind_of(simulation: Simulation, actor_id: int) -> String:
	return simulation.actor(actor_id).stats.resource_path.get_file().get_basename()
