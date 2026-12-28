class_name EliteRooms
extends RefCounted
## The room of the elite of a floor: the seed takes one of those with threats, and the elite is
## the last of them (`DungeonRules.kind_in`).


## Draws nothing for a floor without an elite.
static func place(rules: DungeonRules, rng: Rng, dungeon: Dungeon) -> void:
	var rooms := dungeon.threats.keys()
	if rules.elite == null or rooms.is_empty():
		return
	rooms.sort()
	dungeon.elite_room = rooms[rng.range_int(0, rooms.size() - 1)]
