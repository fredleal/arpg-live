class_name CirclingRobot
extends CarefulRobot
## Dodges as `CarefulRobot` does and else walks around the enemies, while its shots leave by
## themselves. The robots of the archer and the mage say which skill they use, and when.

## Meters it keeps from the middle of the enemies.
const ROUND := 5.0
## Radians ahead on that circle that it walks to.
const AHEAD := 0.6

## Which way round it walks: 1 or -1.
var _turn := 1.0


## A charge under way is let go when it is full, whatever else happens.
func commands(simulation: Simulation) -> Array[SimCommand]:
	var hero := simulation.actor(HERO)
	if hero.held_since != 0 and HeavyRules.is_full(simulation, hero):
		return [SimCommand.let_go(HERO, _charge_way(simulation, hero))]
	return super(simulation)


func _skills(_simulation: Simulation) -> Array[SimCommand]:
	return []


## The way of a charge that is let go, or zero for the best group or the nearest enemy.
func _charge_way(_simulation: Simulation, _hero: SimActor) -> Vector2:
	return Vector2.ZERO


## The skill or the charge to use now, or null.
func _strike(_simulation: Simulation, _hero: SimActor) -> SimCommand:
	return null


func _go_on(simulation: Simulation, hero: SimActor, danger: RobotDanger) -> Array[SimCommand]:
	if _eyes.enemies.is_empty():
		return super(simulation, hero, danger)
	var found := _strike(simulation, hero)
	if found == null:
		return _round(simulation, hero, danger) + _choose(simulation, hero)
	return [found]


static func _allowed(simulation: Simulation, command: SimCommand) -> bool:
	return CommandRules.why_ignored(simulation, command).is_empty()


## Walks on a circle around the enemies, and turns back where the floor ends.
func _round(simulation: Simulation, hero: SimActor, danger: RobotDanger) -> Array[SimCommand]:
	var middle := Vector2.ZERO
	for each: SimActor in _eyes.enemies:
		middle += each.position / _eyes.enemies.size()
	var out := ArrowRules.toward(middle, hero.position)
	var to := middle + out.rotated(AHEAD * _turn) * ROUND
	if simulation.inside_bounds(to) != to:
		_turn = -_turn
		to = middle + out.rotated(AHEAD * _turn) * ROUND
	return _walk_clear(hero, danger, simulation.inside_bounds(to))


## Chooses the middle of the best group for its shots, without stopping.
func _choose(simulation: Simulation, hero: SimActor) -> Array[SimCommand]:
	var target := RobotRanged.target(simulation, hero, null)
	var moving := hero.order == SimActor.Order.MOVE
	if target == null or not moving or hero.chosen == target.id:
		return []
	return [SimCommand.attack(HERO, target.id)]
