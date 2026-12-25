class_name DungeonPlay
extends RefCounted
## Plays the run of one seed with a robot, floor by floor: records, checks and replays each one.

const RULES: DungeonRules = DungeonDescent.RULES
## Three minutes of game time on each floor: several times what one takes.
const LIMIT := 180 * Simulation.TICKS_PER_SECOND
const HABITS: RobotHabits = preload("res://features/simulate/careful_habits.tres")

var limit := LIMIT
## For tests: it can break the state after a tick, before the checks.
var after_step := Callable()
## The floor that was played last, ready to save. It ends at the tick of a broken rule.
var recording: Dictionary
## The numbers that all floors share. `task balance` changes them.
var rules: DungeonRules = RULES
## The floors that are played, or null for the one dungeon of `rules`, as `task balance` does.
var floors: RunFloors = DungeonDescent.FLOORS
## Whether the rules are checked after every tick and the run replayed. That costs most of the time.
var checked := true

var _seed: int
## Gives the commands for the next tick of a simulation.
var _robot: Callable = DungeonRobot.commands
## The robot of `_robot`, which alone would not keep it. Each floor gets a new one.
var _player: CarefulRobot
var _careful := false
var _tally := RunTally.new(DungeonRobot.HERO)
## The kinds the hero fought.
var _met := {}


func _init(seed_value: int) -> void:
	_seed = seed_value


## The same, played by the `CarefulRobot`.
static func careful(seed_value: int) -> DungeonPlay:
	var run := DungeonPlay.new(seed_value)
	run._careful = true
	return run


## Returns `ticks`, the final state `hash`, the `outcome`, the `floor` that was played last, the
## `killer` of a lost run, the `health_left`, the kinds `met` and `killed`, and `failure`, which is
## empty when no rule broke.
func play() -> Dictionary:
	var hashes := ""
	var worn: Array[Item] = []
	for floor_number in range(1, (floors.count() if floors else 1) + 1):
		var simulation := _simulation(floor_number, worn)
		var failure := _play_floor(simulation, floor_number)
		hashes += StateHash.of(simulation)
		var outcome := Outcome.of(simulation, DungeonRobot.HERO)
		var hero := simulation.actor(DungeonRobot.HERO)
		worn = hero.worn_items()
		var is_last := floors == null or floor_number == floors.count()
		if not failure.is_empty() or outcome != Outcome.Result.WON or is_last:
			return _result(hero, outcome, floor_number, hashes, failure)
		_tally.next_floor()
	return {}


func _result(
	hero: SimActor, outcome: Outcome.Result, floor_number: int, hashes: String, failure: Dictionary
) -> Dictionary:
	return {
		"ticks": _tally.ticks,
		"hash": hashes.sha256_text(),
		"outcome": outcome,
		"floor": floor_number,
		"killer": _tally.killer,
		"health_left": hero.health.current,
		"met": _met.keys(),
		"killed": _tally.defeated,
		"failure": failure,
	}


## Plays one floor and returns the broken rule, or nothing.
func _play_floor(simulation: Simulation, floor_number: int) -> Dictionary:
	if _careful:
		_player = CarefulRobot.new(HABITS)
		_robot = _player.commands
	recording = Recording.of_start(simulation)
	var failure := _run(simulation)
	# The tally ends a run that is won, so the last tick is counted before the next floor.
	recording["ticks"] = simulation.tick_count
	var state := StateHash.of(simulation)
	if checked and failure.is_empty() and RobotFight.replayed_hash(recording) != state:
		failure = {"actor": 0, "rule": "replay gives the same state"}
	if not failure.is_empty():
		var about := {"seed": _seed, "floor": floor_number}
		failure.merge(about.merged({"tick": simulation.tick_count, "hash": state}))
	return failure


func _simulation(floor_number: int, worn: Array[Item]) -> Simulation:
	var floor_rules := floors.rules(rules, floor_number) if floors else rules
	var floor_seed := RunFloors.seed_of(_seed, floor_number)
	var dungeon := DungeonGenerator.generate(floor_rules, floor_seed)
	var simulation := Simulation.new(_seed, DungeonRun.bounds_of(dungeon))
	var hero_id := DungeonRun.fill(simulation, dungeon, floor_rules)
	for item: Item in worn:
		simulation.actor(hero_id).wear(item)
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
		_tally.add_tick(simulation)
		_note_met(simulation)
		if after_step.is_valid():
			after_step.call(simulation)
		if check != null:
			failure = check.after_tick()
	return failure


func _note_met(simulation: Simulation) -> void:
	for event: SimEvent in simulation.events:
		if event.kind != SimEvent.Kind.HIT:
			continue
		var by_hero := event.actor == DungeonRobot.HERO
		if by_hero or event.target == DungeonRobot.HERO:
			var other := simulation.actor(event.target if by_hero else event.actor)
			_met[RunTally.kind_of(other)] = true
