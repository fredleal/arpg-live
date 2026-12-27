class_name SkillAim
extends RefCounted
## Where a skill goes: its aim, or without one the best group or the nearest enemy (ADR 0063).


## The place of the skill: the aim of the command, no farther than `far` and in sight, or else the
## enemy within `far` with the most enemies within `radius` of it. Without one, where the user is.
static func place(
	simulation: Simulation, user: SimActor, command: SimCommand, far: float, radius: float
) -> Vector2:
	var from := user.position
	if command.aimed:
		var aimed := simulation.inside_bounds(from + (command.point - from).limit_length(far))
		return aimed if simulation.sees(from, aimed) else from
	var best := from
	var most := 0
	for each: SimActor in BlowRules.enemies_near(simulation, user, from, far):
		var count := BlowRules.enemies_near(simulation, user, each.position, radius).size()
		var closer := from.distance_to(each.position) < from.distance_to(best)
		if count > most or (count == most and closer):
			best = each.position
			most = count
	return best


## The direction of length 1 of the skill: toward its aim, or else toward the nearest enemy
## within `far`, or else to the right.
static func way(simulation: Simulation, user: SimActor, command: SimCommand, far: float) -> Vector2:
	var from := user.position
	if command.aimed:
		return ArrowRules.toward(from, command.point)
	var foes := BlowRules.enemies_near(simulation, user, from, far)
	var nearest := PowerUpRules.nearest(foes, from, [])
	return Vector2.RIGHT if nearest == null else ArrowRules.toward(from, nearest.position)
