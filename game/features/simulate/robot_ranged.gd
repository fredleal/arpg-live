class_name RobotRanged
extends RefCounted
## How the robots play a ranged weapon: they shoot at the best group in reach, and step away from
## who is near while the next bolt is not ready.

## In meters. An enemy closer than this is too near.
const NEAR := 3.5
## In meters. The length of one step away.
const STEP := 1.5


## The enemy at the middle of the best group in reach, or `otherwise` when none is in reach.
static func target(simulation: Simulation, hero: SimActor, otherwise: SimActor) -> SimActor:
	var point := SpellRules.best_point(simulation, hero, hero.attack)
	for each: SimActor in simulation.targets_of(hero.id):
		if each.position == point:
			return each
	return otherwise


## Where to step to, or `Vector2.INF` to stand and shoot.
static func step_back(
	simulation: Simulation, hero: SimActor, enemies: Array[SimActor], danger: RobotDanger
) -> Vector2:
	var next_tick := simulation.tick_count + 1
	if AttackRules.is_cooldown_over(hero.last_attack_tick, next_tick, hero.cooldown()):
		return Vector2.INF
	var best := Vector2.INF
	var room := _room(hero.position, enemies)
	if room >= NEAR:
		return best
	for way: Vector2 in ArrowRules.AROUND:
		var point := hero.position + way * STEP
		var open := simulation.inside_bounds(point) == point
		if open and simulation.sees(hero.position, point) and danger.is_safe(point):
			if _room(point, enemies) > room:
				best = point
				room = _room(point, enemies)
	return best


## Meters to the nearest enemy.
static func _room(from: Vector2, enemies: Array[SimActor]) -> float:
	var least := INF
	for each: SimActor in enemies:
		least = minf(least, from.distance_to(each.position))
	return least
