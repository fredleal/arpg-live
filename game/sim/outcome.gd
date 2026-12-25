class_name Outcome
extends RefCounted
## The rule that decides who won a fight of one hero against all the other actors. With an exit,
## the hero wins by getting to it; without one, by being the last alive. A win is final.

enum Result { ONGOING, WON, LOST }

## The actor that a simulation takes for its hero.
const HERO := 1


static func of(simulation: Simulation, hero_id: int) -> Result:
	if simulation.winner == hero_id:
		return Result.WON
	var hero := simulation.actor(hero_id)
	if hero.health.is_dead():
		return Result.LOST
	var won := simulation.targets_of(hero_id).is_empty()
	if simulation.exit_radius > 0:
		var exit := simulation.exit_point
		won = AttackRules.is_in_reach(hero.position, exit, simulation.exit_radius)
	return Result.WON if won else Result.ONGOING


## Called at the end of each tick: remembers a win of the hero, who is not hurt after it. A hero
## alone in a run without an exit has had nothing to win.
static func settle(simulation: Simulation) -> void:
	var hero := simulation.actor(HERO)
	if simulation.winner != 0 or hero == null:
		return
	if simulation.exit_radius <= 0 and simulation.actors().size() < 2:
		return
	if of(simulation, HERO) == Result.WON:
		simulation.winner = HERO
		hero.invincible = true
