class_name DungeonDescent
extends RefCounted
## One run down the floors of a seed: which floor it is on, and what each floor is made of.

const RULES: DungeonRules = preload("res://features/dungeon/dungeon.tres")
const FLOORS: RunFloors = preload("res://features/dungeon/floors.tres")

var floor_number := 1
## The floor that was entered last, as it is played.
var simulation: Simulation
## Counts the whole run.
var tally: RunTally
var _hero_id: int
var _seed: int
var _rooms: Array[Rect2i] = []


func _init(seed_value: int) -> void:
	_seed = seed_value


func is_last() -> bool:
	return floor_number == FLOORS.count()


## Begins the floor in `world`, with the hero wearing `worn`. Returns the id of the hero.
func enter(world: World, worn: Array[Item]) -> int:
	var rules := FLOORS.rules(RULES, floor_number)
	var dungeon := FLOORS.dungeon(RULES, _seed, floor_number)
	_hero_id = DungeonRun.start(world, dungeon, rules, _seed)
	simulation = world.simulation
	_rooms = dungeon.rooms
	for item: Item in worn:
		simulation.actor(_hero_id).wear(item)
	if tally == null:
		tally = RunTally.new(_hero_id)
	else:
		tally.next_floor()
	return _hero_id


## Whether `shown` is the floor of this run, has been won and has another one below.
func leads_down(shown: Simulation) -> bool:
	if shown != simulation or is_last():
		return false
	return Outcome.of(simulation, _hero_id) == Outcome.Result.WON


## Enters the floor below, with what the hero wears. Returns the id of the hero.
func go_down(world: World) -> int:
	floor_number += 1
	return enter(world, simulation.actor(_hero_id).worn_items())


## The numbers of `shown`: those of the run, or new ones for a run that did not come from here.
func tally_of(shown: Simulation, hero_id: int) -> RunTally:
	return tally if shown == simulation else RunTally.new(hero_id)


## The rooms of `shown`. A run that did not come from here, such as an opened situation, gets those
## of the dungeon of its seed.
func rooms_of(shown: Simulation) -> Array[Rect2i]:
	if shown == simulation:
		return _rooms
	return DungeonGenerator.generate(RULES, shown.seed_value).rooms
