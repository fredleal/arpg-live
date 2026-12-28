class_name SpellRules
extends RefCounted
## The spell and the burst of a ranged weapon (ADR 0055). A strong attack with a `burst_radius` is
## a spell: a blow that lands where it was aimed, up to its reach, and not around the striker.


static func is_spell(used: AttackStats) -> bool:
	return used != null and used.burst_radius > 0.0


## Where the spell of this command goes: its aim, or the best group. `Vector2.INF` when there is
## no enemy to choose, or a wall hides the aim.
static func aim(simulation: Simulation, striker: SimActor, command: SimCommand) -> Vector2:
	if not command.aimed:
		return best_point(simulation, striker, striker.stats.blow)
	return aimed_point(simulation, striker, command.point, striker.reach(striker.stats.blow))


## `point`, no farther than `far` from the striker. `Vector2.INF` when a wall hides it.
static func aimed_point(
	simulation: Simulation, striker: SimActor, point: Vector2, far: float
) -> Vector2:
	var way := (point - striker.position).limit_length(far)
	var at := simulation.inside_bounds(striker.position + way)
	return at if simulation.sees(striker.position, at) else Vector2.INF


## The place of the enemy within reach of `used` that has the most enemies within its burst
## radius. Of equal ones the nearest. `Vector2.INF` when no enemy is in reach.
static func best_point(simulation: Simulation, striker: SimActor, used: AttackStats) -> Vector2:
	return most_crowded(simulation, striker, striker.reach(used), used.burst_radius)


## The same for any reach and radius.
static func most_crowded(
	simulation: Simulation, striker: SimActor, far: float, radius: float
) -> Vector2:
	var best := Vector2.INF
	var most := 0
	var from := striker.position
	for each: SimActor in BlowRules.enemies_near(simulation, striker, from, far):
		var count := BlowRules.enemies_near(simulation, striker, each.position, radius).size()
		var closer := from.distance_to(each.position) < from.distance_to(best)
		if count > most or (count == most and closer):
			best = each.position
			most = count
	return best


## The enemies that `used` hurts when it bursts at `at`.
static func group(
	simulation: Simulation, striker: SimActor, at: Vector2, used: AttackStats
) -> Array[SimActor]:
	return BlowRules.enemies_near(simulation, striker, at, used.burst_radius)


## An arrow with a burst radius stops at `at` and hurts every enemy around it.
static func burst(simulation: Simulation, arrow: Arrow, at: Vector2) -> void:
	var shooter := simulation.actor(arrow.shooter)
	var event := SimEvent.new(SimEvent.Kind.BURST, shooter.id)
	event.at = at
	simulation.events.append(event)
	for each: SimActor in group(simulation, shooter, at, arrow.attack):
		if not each.is_dashing(simulation.tick_count):
			StrikeRules.damage(simulation, shooter, each, arrow.attack)
