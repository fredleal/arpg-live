class_name AimRules
extends RefCounted
## Where an action goes (issue #343): the player points a direction, and it looks for the centre of
## the nearest group near it. Without a direction it takes the nearest group.

## The whole angle around the direction in which a group counts as near it.
const DEGREES := 90


## The centre of the group within `reach`, with enemies up to `radius` around one of them.
## `Vector2.INF` when there is none, or none on the side of `way`.
static func point(
	simulation: Simulation, striker: SimActor, way: Vector2, reach: float, radius: float
) -> Vector2:
	var from := striker.position
	var foes := BlowRules.enemies_near(simulation, striker, from, reach)
	var near := _near(from, foes, way.normalized(), radius)
	var best := SpellRules.best_of(simulation, striker, near, radius)
	if best == Vector2.INF:
		return best
	var group := BlowRules.enemies_near(simulation, striker, best, radius)
	var sum := Vector2.ZERO
	for each: SimActor in group:
		sum += each.position
	return sum / group.size() if not group.is_empty() else best


## The enemies on the side of `way`, or without one those around the nearest enemy.
static func _near(
	from: Vector2, foes: Array[SimActor], way: Vector2, radius: float
) -> Array[SimActor]:
	if way != Vector2.ZERO:
		return foes.filter(
			func(each: SimActor) -> bool:
				return ArcRules.is_inside(each.position - from, way, DEGREES)
		)
	var nearest := PowerUpRules.nearest(foes, from, [])
	if nearest == null:
		return foes
	return foes.filter(
		func(each: SimActor) -> bool: return each.position.distance_to(nearest.position) <= radius
	)
