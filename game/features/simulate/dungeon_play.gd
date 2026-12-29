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
## How the careful robot plays.
var habits: RobotHabits = HABITS
## What the hero wears from the start.
var brought: Array[Item] = []
## The level of the weapon place that the hero starts with.
var forge := 0
## Whether the careful robot goes out of its way for gold.
var takes_gold := false

var _seed: int
var _class: HeroClass
## Gives the commands for the next tick of a simulation.
var _robot: Callable = DungeonRobot.commands
## The robot of `_robot`, which alone would not keep it. Each floor gets a new one.
var _player: CarefulRobot
var _careful := false
var _walks := false
var _tally := RunTally.new(DungeonRobot.HERO)
var _skills := SkillTally.new(DungeonRobot.HERO)
## What the hero held on each floor that was played, when it left it.
var _gold: Array[int] = []
var _potions := PotionTally.new(DungeonRobot.HERO)
## The kinds the hero fought.
var _met := {}


func _init(seed_value: int, hero_class: HeroClass = null) -> void:
	_seed = seed_value
	_class = hero_class


## The same, played by the `CarefulRobot`.
static func careful(seed_value: int, hero_class: HeroClass = null) -> DungeonPlay:
	var run := DungeonPlay.new(seed_value, hero_class)
	run._careful = true
	return run


## The same, played by the `WalkingRobot`.
static func walking(seed_value: int, hero_class: HeroClass = null) -> DungeonPlay:
	var run := careful(seed_value, hero_class)
	run._walks = true
	return run


## Returns `ticks`, the final state `hash`, the `outcome`, the `floor` that was played last, the
## `killer` of a lost run, the damage `taken`, the `health_left`, the kinds `met` and `killed`, the
## counts of the `skills` (`SkillTally`), the `potions` (`PotionTally`), and `failure`, which is
## empty when no rule broke.
func play() -> Dictionary:
	var descent := Descent.new(_seed, rules, floors)
	descent.deck = DungeonDescent.EVENTS
	descent.gold = GoldData.TABLE
	descent.forge = forge
	var hashes := ""
	var worn := brought
	while true:
		var simulation := _simulation(descent, worn)
		var failure := _play_floor(simulation, descent.floor_number)
		hashes += StateHash.of(simulation)
		_gold.append(simulation.gold.held)
		var hero := simulation.actor(DungeonRobot.HERO)
		if not failure.is_empty() or not descent.leads_down(simulation, DungeonRobot.HERO):
			var outcome := Outcome.of(simulation, DungeonRobot.HERO)
			return _result(hero, outcome, descent.floor_number, hashes, failure)
		worn = descent.go_down(simulation, DungeonRobot.HERO)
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
		"taken": _tally.taken,
		"health_left": hero.health.current,
		"gold": _gold,
		"met": _met.keys(),
		"killed": _tally.defeated,
		"skills": _skills.counts,
		"potions": _potions.of(hero),
		"failure": failure,
	}


## Plays one floor and returns the broken rule, or nothing.
func _play_floor(simulation: Simulation, floor_number: int) -> Dictionary:
	if _careful:
		_player = _careful_player()
		_player.takes_gold = takes_gold
		_robot = _player.commands
	elif ArcherRobot.plays(simulation.actor(DungeonRobot.HERO)):
		_robot = ArcherRobot.commands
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


func _careful_player() -> CarefulRobot:
	if _walks:
		return WalkingRobot.new(habits)
	match _class.id() if _class != null else "":
		"mage":
			return MageRobot.new(habits)
		"archer":
			return CarefulArcher.new(habits)
	return CarefulRobot.new(habits)


func _simulation(descent: Descent, worn: Array[Item]) -> Simulation:
	var dungeon := descent.dungeon()
	var simulation := Simulation.new(_seed, DungeonRun.bounds_of(dungeon))
	var hero_id := DungeonRun.fill(simulation, dungeon, descent.rules(), _class)
	descent.enter(simulation, hero_id, worn)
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
		var carried := simulation.actor(DungeonRobot.HERO).potions
		simulation.step(commands)
		_potions.add_tick(simulation.actor(DungeonRobot.HERO), carried, commands)
		_tally.add_tick(simulation)
		_skills.add_tick(simulation.events)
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
