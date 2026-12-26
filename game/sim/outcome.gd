class_name Outcome
extends RefCounted
## The rule that decides who won a fight of one hero against all the other actors. With an exit,
## the hero wins by getting to it, once the guard of the exit is dead if it has one; without an
## exit, by being the last alive. A run can instead be won by living through all waves, and no run
## is won by being the last alive while waves are still to come. A win is final.

enum Result { ONGOING, WON, LOST }

## The actor that a simulation takes for its hero.
const HERO := 1


static func of(simulation: Simulation, hero_id: int) -> Result:
	if simulation.winner == hero_id:
		return Result.WON
	var hero := simulation.actor(hero_id)
	if hero.health.is_dead():
		return Result.LOST
	var waves := simulation.waves
	if waves.wins:
		return Result.WON if waves.all_cleared() else Result.ONGOING
	var won := waves.all_cleared() and simulation.targets_of(hero_id).is_empty()
	if simulation.exit_radius > 0:
		var exit := simulation.exit_point
		var there := AttackRules.is_in_reach(hero.position, exit, simulation.exit_radius)
		won = there and not is_shut(simulation)
	return Result.WON if won else Result.ONGOING


## Whether the guard of the exit still lives, so that nobody can win by getting there.
static func is_shut(simulation: Simulation) -> bool:
	if simulation.exit_radius <= 0 or simulation.exit_guard == 0:
		return false
	return not simulation.actor(simulation.exit_guard).health.is_dead()


## Called at the end of each tick: remembers a win of the hero, who is not hurt after it. A hero
## alone in a run without an exit has had nothing to win.
static func settle(simulation: Simulation) -> void:
	var hero := simulation.actor(HERO)
	if simulation.winner != 0 or hero == null:
		return
	if simulation.exit_radius <= 0 and simulation.actor(2) == null:
		return
	if of(simulation, HERO) == Result.WON:
		simulation.winner = HERO
		hero.invincible = true
