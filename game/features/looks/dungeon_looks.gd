class_name DungeonLooks
## The places of the church, from the floor at the top to the one at the bottom.

const ALL: Array[DungeonLook] = [
	preload("res://features/looks/nave.tres"),
	preload("res://features/looks/crypt.tres"),
	preload("res://features/looks/catacomb.tres"),
]


## The place of `floor_number`, from 1. A run that goes further down stays in the last one.
static func of(floor_number: int) -> DungeonLook:
	return ALL[clampi(floor_number, 1, ALL.size()) - 1]
