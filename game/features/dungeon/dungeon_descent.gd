class_name DungeonDescent
extends RefCounted
## One run of the game down the floors of a seed: which floor it is on and what it shows of it.
## The rules of going down are those of `Descent`.

const RULES: DungeonRules = preload("res://features/dungeon/dungeon.tres")
const FLOORS: RunFloors = preload("res://features/dungeon/floors.tres")
const EVENTS: RunEventDeck = preload("res://features/events/events.tres")

var rules: Descent
## The floor that was entered last, as it is played.
var simulation: Simulation
## Counts the whole run.
var tally: RunTally
## The seed of the whole run.
var seed_value: int
var hero_class: HeroClass
var _hero_id: int
var _rooms: Array[Rect2i] = []


## `query` is that of the address: `?event=<name>` forces an event.
func _init(run_seed: int, chosen_class: HeroClass = null, query := "") -> void:
	seed_value = run_seed
	hero_class = chosen_class if chosen_class else HeroClasses.named(HeroClasses.WARRIOR)
	rules = Descent.new(run_seed, RULES, FLOORS)
	rules.deck = EVENTS
	rules.gold = GoldData.TABLE
	rules.forced = BrowserAddress.parameter(query, "event")


## Begins the floor in `world`, with the hero bringing `brought`. Returns the id of the hero.
func enter(world: World, brought: Array[Item], forge := rules.forge) -> int:
	rules.forge = forge
	var dungeon := rules.dungeon()
	_hero_id = DungeonRun.start(world, dungeon, rules.rules(), seed_value, hero_class)
	simulation = world.simulation
	_rooms = dungeon.rooms
	rules.enter(simulation, _hero_id, brought)
	if tally == null:
		tally = RunTally.new(_hero_id)
	else:
		tally.next_floor()
	return _hero_id


## Goes on with `left`, the state of floor `floor_number` of this run, in `world`. `counted` is
## the tally of the run up to then. Returns the id of the hero.
func resume(world: World, left: Simulation, floor_number: int, counted: RunTally) -> int:
	rules.floor_number = floor_number
	hero_class = HeroClasses.named(left.hero_class)
	world.resume(left)
	simulation = left
	_hero_id = Outcome.HERO
	_rooms = rules.dungeon().rooms
	tally = counted
	return _hero_id


## Whether `shown` is the floor of this run, has been won and has another one below.
func leads_down(shown: Simulation) -> bool:
	return shown == simulation and rules.leads_down(simulation, _hero_id)


## Enters the floor below, with what the hero wears and its potions. Returns the id of the hero.
func go_down(world: World) -> int:
	return enter(world, rules.go_down(simulation, _hero_id))


## The numbers of `shown`: those of the run, or new ones for a run that did not come from here.
func tally_of(shown: Simulation, hero_id: int) -> RunTally:
	return tally if shown == simulation else RunTally.new(hero_id)


## The rooms of `shown`. A run that did not come from here, such as an opened situation, gets those
## of the dungeon of its seed.
func rooms_of(shown: Simulation) -> Array[Rect2i]:
	if shown == simulation:
		return _rooms
	return DungeonGenerator.generate(RULES, shown.seed_value).rooms
