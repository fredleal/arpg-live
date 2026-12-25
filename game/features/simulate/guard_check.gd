class_name GuardCheck
extends RefCounted
## For `FightCheck`: the rules of a shut exit and of an actor that keeps to a room.


## The first broken rule, as `actor` and `rule`, or an empty dictionary.
static func broken(simulation: Simulation) -> Dictionary:
	if simulation.winner != 0 and Outcome.is_shut(simulation):
		return {"actor": simulation.winner, "rule": "no win while the exit is shut"}
	for each: SimActor in simulation.actors():
		var room := each.room.grow(Simulation.ARRIVAL_TOLERANCE)
		if each.room.has_area() and not room.has_point(each.position):
			return {"actor": each.id, "rule": "nobody leaves its room"}
	return {}
