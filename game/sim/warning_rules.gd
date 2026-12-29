class_name WarningRules
extends RefCounted
## Whether a place is about to be hit, as the warnings and the arrows of the enemies show it.


static func is_warned(simulation: Simulation, subject: SimActor, point: Vector2) -> bool:
	for each: SimActor in simulation.targets_of(subject.id):
		var charges := ChargerRules.runs(each)
		if (each.preparing != 0 or charges) and _covers(each, subject, point):
			return true
	for arrow: Arrow in simulation.arrows:
		var friendly := AttackRules.same_side(subject, simulation.actor(arrow.shooter))
		if not friendly and _is_on(point, arrow.position, arrow.end, ArrowRules.HIT_RADIUS):
			return true
	return false


## Whether the attack that `attacker` prepares or runs would hit at `point`.
static func _covers(attacker: SimActor, subject: SimActor, point: Vector2) -> bool:
	var used := attacker.attack
	if used.healing > 0:
		return false
	if used.charge_speed > 0.0:
		var lane := ChargerRules.half_width(attacker, subject)
		return _is_on(point, attacker.position, attacker.charge.end, lane)
	if used.arrow_speed <= 0.0:
		var within := AttackRules.is_in_reach(attacker.position, point, used.reach)
		return within and not AttackRules.is_inside(attacker, point)
	for way: Vector2 in ArrowRules.ways(attacker.aim, used.directions):
		var end := attacker.position + way * used.reach
		if _is_on(point, attacker.position, end, ArrowRules.HIT_RADIUS):
			return true
	return false


static func _is_on(point: Vector2, from: Vector2, to: Vector2, radius: float) -> bool:
	var closest := from + from.direction_to(to) * ArrowRules.along(from, to, point)
	return point.distance_to(closest) <= radius
