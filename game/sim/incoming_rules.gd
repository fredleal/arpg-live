class_name IncomingRules
extends RefCounted
## The hits that are on their way to an actor: attacks being prepared, runs of a charger, arrows.


## Where the next of them comes from and the ticks until it lands, by `from` and `ticks`. Empty
## when nothing is on its way.
static func next(simulation: Simulation, target: SimActor) -> Dictionary:
	var first := {}
	for each: Dictionary in _of_enemies(simulation, target) + _of_arrows(simulation, target):
		if first.is_empty() or each.ticks < first.ticks:
			first = each
	return first


static func _of_enemies(simulation: Simulation, target: SimActor) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for each: SimActor in simulation.near.living:
		var from := each.position
		if ChargerRules.runs(each) and _passes(from, each.charge.end, target, each):
			found.append({"from": from, "ticks": 0})
		elif each.preparing == target.id:
			var within := AttackRules.is_in_reach(from, target.position, each.reach(each.attack))
			if within and not AttackRules.is_inside(each, target.position):
				found.append({"from": from, "ticks": each.strike_tick - simulation.tick_count})
	return found


static func _of_arrows(simulation: Simulation, target: SimActor) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for arrow: Arrow in simulation.arrows:
		var along := ArrowRules.along(arrow.position, arrow.end, target.position)
		var at := arrow.position + arrow.position.direction_to(arrow.end) * along
		var hits := at.distance_to(target.position) <= ArrowRules.HIT_RADIUS
		if hits and arrow.shooter != target.id and simulation.sees(arrow.position, target.position):
			var ticks := roundi(along * Simulation.TICKS_PER_SECOND / arrow.attack.arrow_speed)
			found.append({"from": arrow.position, "ticks": ticks})
	return found


## Whether the lane of a run goes through the target.
static func _passes(from: Vector2, end: Vector2, target: SimActor, runner: SimActor) -> bool:
	var at := from + from.direction_to(end) * ArrowRules.along(from, end, target.position)
	return at.distance_to(target.position) <= ChargerRules.half_width(runner, target)
