class_name RunFloors
extends Resource
## The floors of a run, from the first to the last. One seed gives all of them.

## Keeps the seeds of the lower floors away from those of the next runs.
const SALT := 1000003007

@export var floors: Array[FloorRules] = []


func count() -> int:
	return floors.size()


## The rules of `floor_number`, from 1, on top of those that all floors share.
func rules(base: DungeonRules, floor_number: int) -> DungeonRules:
	return floors[floor_number - 1].applied_to(base)


## The dungeon of one floor of the run of `run_seed`.
func dungeon(base: DungeonRules, run_seed: int, floor_number: int) -> Dungeon:
	var floor_rules := rules(base, floor_number)
	return DungeonGenerator.generate(floor_rules, seed_of(run_seed, floor_number))


## The first floor has the seed of the run; the others draw theirs from it.
static func seed_of(run_seed: int, floor_number: int) -> int:
	if floor_number == 1:
		return run_seed
	return Rng.new(run_seed + (floor_number - 1) * SALT).range_int(-SALT, SALT)
