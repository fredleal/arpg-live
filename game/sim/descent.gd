class_name Descent
extends RefCounted
## The rules of going down the floors of a run: what each floor is made of, what goes on to the
## next one and when. The game and the robots share them.

var floor_number := 1
var _seed: int
var _base: DungeonRules
var _floors: RunFloors
## What the hero takes down besides its items: open slots, or 0 on the first floor, and charge.
var _open := 0
var _filled := 0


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
		return _floors.dungeon(_base, _seed, floor_number)
	return DungeonGenerator.generate(_base, _seed)


## Call it once the floor is filled and before its first tick: the hero wears and carries what it
## brings, and the floor draws its own loot.
func enter(simulation: Simulation, hero_id: int, brought: Array[Item]) -> void:
	simulation.rng.reseed(RunFloors.seed_of(_seed, floor_number))
	var hero := simulation.actor(hero_id)
	for item: Item in brought:
		Loot.give(hero, item)
	if _open > 0:
		hero.open_skills = _open
		hero.filled = _filled


## Moves on to the floor below. Returns what the hero of `simulation` takes there.
func go_down(simulation: Simulation, hero_id: int) -> Array[Item]:
	floor_number += 1
	var hero := simulation.actor(hero_id)
	_open = hero.open_skills + 1
	_filled = hero.filled
	return hero.worn_items() + Potions.carried(hero)


## Whether the floor of `simulation` has been won and has another one below.
func leads_down(simulation: Simulation, hero_id: int) -> bool:
	return not is_last() and Outcome.of(simulation, hero_id) == Outcome.Result.WON
