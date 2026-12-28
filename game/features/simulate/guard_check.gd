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


## A stun or a freeze ends what was being prepared, and a boss gives its attack up when its living
## prey is not in its room (`BossRules`): takes those out of `due`, which has the attacks that are
## prepared, by actor.
static func forget_given_up(simulation: Simulation, due: Dictionary[int, Vector3i]) -> void:
	for id: int in due.keys():
		var boss := simulation.actor(id)
		if ElementRules.is_held(simulation, boss):
			due.erase(id)
			continue
		if boss.prey == 0 or not boss.room.has_area():
			continue
		var prey := simulation.actor(boss.prey)
		var room := boss.room.grow(Simulation.ARRIVAL_TOLERANCE)
		if not prey.health.is_dead() and not room.has_point(prey.position):
			due.erase(id)
