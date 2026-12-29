class_name AttackRules
extends RefCounted
## Pure rules that decide whether an attack may happen.


static func is_in_reach(from: Vector2, to: Vector2, reach: float) -> bool:
	var distance := from.distance_to(to)
	# Vector2 is less precise than float, so a target exactly at reach can measure slightly beyond.
	return distance <= reach or is_equal_approx(distance, reach)


## Whether `at` is in the safe middle of the ring of the attack of `attacker` (`inner_reach`).
static func is_inside(attacker: SimActor, at: Vector2) -> bool:
	return attacker.position.distance_to(at) < attacker.attack.inner_reach


## Whether two actors are friends: arrows, blows and charges pass them by, and a healer heals them.
## When both have a side it decides; otherwise the hunters of one prey are friends.
static func same_side(one: SimActor, other: SimActor) -> bool:
	if one.stats.side != 0 and other.stats.side != 0:
		return allies(one, other)
	return one.prey != 0 and one.prey == other.prey


## Friends by their side, who are not even targets of each other.
static func allies(one: SimActor, other: SimActor) -> bool:
	return one.stats.side != 0 and one.stats.side == other.stats.side


## In reach, and with no wall between.
static func can_hit(simulation: Simulation, attacker: SimActor, target: SimActor) -> bool:
	var reach := attacker.reach(attacker.attack)
	var near := is_in_reach(attacker.position, target.position, reach)
	return near and simulation.sees(attacker.position, target.position)


static func is_cooldown_over(last_attack_tick: int, current_tick: int, cooldown_ticks: int) -> bool:
	return current_tick - last_attack_tick >= cooldown_ticks


## The living others that are not its allies, in the order added (`Simulation.targets_of`).
static func targets_of(simulation: Simulation, attacker: SimActor) -> Array[SimActor]:
	var targets: Array[SimActor] = []
	for each: SimActor in simulation.near.living:
		var other := each != attacker and not each.health.is_dead()
		if other and not allies(attacker, each):
			targets.append(each)
	return targets
