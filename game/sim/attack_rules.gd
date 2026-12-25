class_name AttackRules
extends RefCounted
## Pure rules that decide whether an attack may happen.


static func is_in_reach(from: Vector2, to: Vector2, reach: float) -> bool:
	var distance := from.distance_to(to)
	# Vector2 is less precise than float, so a target exactly at reach can measure slightly beyond.
	return distance <= reach or is_equal_approx(distance, reach)


## Whether two actors hunt the same prey: they are friends, who do not hurt each other.
static func same_side(one: SimActor, other: SimActor) -> bool:
	return one.prey != 0 and one.prey == other.prey


## In reach, and with no wall between.
static func can_hit(simulation: Simulation, attacker: SimActor, target: SimActor) -> bool:
	var reach := attacker.reach(attacker.attack)
	var near := is_in_reach(attacker.position, target.position, reach)
	return near and simulation.sees(attacker.position, target.position)


static func is_cooldown_over(last_attack_tick: int, current_tick: int, cooldown_ticks: int) -> bool:
	return current_tick - last_attack_tick >= cooldown_ticks
