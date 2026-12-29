class_name Descent
extends RefCounted
## The rules of going down the floors of a run: what each floor is made of, what goes on to the
## next one and when. The game and the robots share them.

const GOLD_SALT := 7000000003

var floor_number := 1
## The events a run draws from, or null for a run without any.
var deck: RunEventDeck
## An event that the run gets instead of those of its seed, by name, or "".
var forced := ""
## The numbers of gold, or null for a run without any.
var gold: GoldTable
## The level of the weapon place that the hero starts with.
var forge := 0
var _held := 0
var _seed: int
var _base: DungeonRules
var _floors: RunFloors
## What the hero takes down besides its items: open slots, or 0 on the first floor, and charge.
var _open := 0
var _filled := 0
## The health that the hero still lacks there.
var _missing := 0
## The dungeon of `dungeon`, and what the floor above left for this one.
var _made: Dungeon
var _rang: Array[RunEvent] = []


## `base` has the numbers that all floors share. Without `floors` the run is its one dungeon.
func _init(run_seed: int, base: DungeonRules, floors: RunFloors) -> void:
	_seed = run_seed
	_base = base
	_floors = floors


func count() -> int:
	return _floors.count() if _floors else 1


func is_last() -> bool:
	return floor_number == count()


func rules() -> DungeonRules:
	return _floors.rules(_base, floor_number) if _floors else _base


func dungeon() -> Dungeon:
	if _floors:
		_made = _floors.dungeon(_base, _seed, floor_number)
	else:
		_made = DungeonGenerator.generate(_base, _seed)
	return _made


## The floor of each event of this run.
func plan() -> Dictionary[RunEvent, int]:
	if deck == null:
		return {}
	var asked := deck.named(forced)
	if asked != null:
		return {asked: asked.floors.min()}
	return deck.draw(_seed, count())


## Call it once the floor is filled and before its first tick: the hero wears and carries what it
## brings, and the floor draws its own loot.
func enter(simulation: Simulation, hero_id: int, brought: Array[Item]) -> void:
	simulation.rng.reseed(RunFloors.seed_of(_seed, floor_number))
	var hero := simulation.actor(hero_id)
	for item: Item in brought:
		Loot.give(hero, item)
	_enter_gold(simulation)
	if _open > 0:
		hero.open_skills = _open
		hero.filled = _filled
	# After the items, which may raise the maximum. It never kills.
	hero.health.apply_damage(mini(_missing, hero.health.maximum - 1))
	_enter_events(simulation)


## Each floor draws its own gold.
func _enter_gold(simulation: Simulation) -> void:
	if gold == null:
		return
	simulation.gold.table = gold
	simulation.gold.seed = RunFloors.seed_of(_seed, floor_number) + GOLD_SALT
	simulation.gold.held = _held
	simulation.gold.forge = forge
	GoldRules.forge(simulation)


func _enter_events(simulation: Simulation) -> void:
	var drawn := plan()
	var here: Array[RunEvent] = []
	here.assign(drawn.keys().filter(func(e: RunEvent) -> bool: return drawn[e] == floor_number))
	if not here.is_empty():
		var floor_seed := RunFloors.seed_of(_seed, floor_number)
		RunEventRules.place(simulation, here, _made, floor_seed)
	RunEventRules.follow(simulation, _rang)


## Moves on to the floor below. Returns what the hero of `simulation` takes there.
func go_down(simulation: Simulation, hero_id: int) -> Array[Item]:
	var hero := simulation.actor(hero_id)
	# Before the floor number changes: the last floor gives nothing back.
	_missing = hero.health.maximum - hero.health.current - gives_back(hero)
	floor_number += 1
	_open = hero.open_skills + 1
	_filled = hero.filled
	_rang = simulation.run_events.rang.duplicate()
	# From the floor, so that a run that was resumed keeps them too.
	_held = simulation.gold.held
	forge = simulation.gold.forge
	return hero.worn_items() + Potions.carried(hero)


## The health that `hero` gets back by going down now: none on the last floor, and none when dead.
func gives_back(hero: SimActor) -> int:
	if _floors == null or is_last() or hero.health.is_dead():
		return 0
	return _floors.rest(hero.health.maximum - hero.health.current)


## Whether the floor of `simulation` has been won and has another one below.
func leads_down(simulation: Simulation, hero_id: int) -> bool:
	return not is_last() and Outcome.of(simulation, hero_id) == Outcome.Result.WON
