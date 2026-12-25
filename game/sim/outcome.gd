class_name Outcome
extends RefCounted
## The rule that decides who won a fight of one hero against all the other actors. With an exit,
## the hero wins by getting to it; without one, by being the last alive.

enum Result { ONGOING, WON, LOST }


static func of(simulation: Simulation, hero_id: int) -> Result:
	var hero := simulation.actor(hero_id)
	if hero.health.is_dead():
		return Result.LOST
	var won := simulation.targets_of(hero_id).is_empty()
	if simulation.exit_radius > 0:
		var exit := simulation.exit_point
		won = AttackRules.is_in_reach(hero.position, exit, simulation.exit_radius)
	return Result.WON if won else Result.ONGOING
