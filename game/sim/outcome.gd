class_name Outcome
extends RefCounted
## The rule that decides who won a fight of one hero against all the other actors.

enum Result { ONGOING, WON, LOST }


static func of(simulation: Simulation, hero_id: int) -> Result:
	if simulation.actor(hero_id).health.is_dead():
		return Result.LOST
	if simulation.targets_of(hero_id).is_empty():
		return Result.WON
	return Result.ONGOING
