class_name DungeonLooks
## The looks there are, and which one the dungeon of a seed has.

const ALL: Array[DungeonLook] = [
	preload("res://features/looks/slate.tres"),
	preload("res://features/looks/sandstone.tres"),
	preload("res://features/looks/moss.tres"),
	preload("res://features/looks/ember.tres"),
]
## Keeps these draws apart from those that shape the dungeon of the same seed.
const SALT := 7_919


## It has its own generator, so the simulation draws the same numbers with or without it.
static func of(seed_value: int) -> DungeonLook:
	return ALL[Rng.new(seed_value + SALT).range_int(0, ALL.size() - 1)]
