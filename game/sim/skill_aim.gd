class_name SkillAim
extends RefCounted
## Where a skill goes: its aim, or without one the best group or the nearest enemy (ADR 0063).


## The place of the skill: the aim of the command, no farther than `far`, or else the enemy
## within `far` with the most enemies within `radius` of it. `Vector2.INF` when there is no such
## enemy, or a wall hides the aim.
static func place(
	simulation: Simulation, user: SimActor, command: SimCommand, far: float, radius: float
) -> Vector2:
	if command.aimed:
		return SpellRules.aimed_point(simulation, user, command.point, far)
	return SpellRules.most_crowded(simulation, user, far, radius)


## The direction of length 1 of the skill: toward its aim, or else toward the nearest enemy
## within `far`, or else to the right.
static func way(simulation: Simulation, user: SimActor, command: SimCommand, far: float) -> Vector2:
	var from := user.position
	if command.aimed:
		return ArrowRules.toward(from, command.point)
	var foes := BlowRules.enemies_near(simulation, user, from, far)
	var nearest := PowerUpRules.nearest(foes, from, [])
	return Vector2.RIGHT if nearest == null else ArrowRules.toward(from, nearest.position)
