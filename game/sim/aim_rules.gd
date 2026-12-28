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
	var best := _best(simulation, striker, way, reach, radius)
	return best if best == Vector2.INF else middle(simulation, striker, best, radius)


## The middle of the group around `best`, or `best` itself when a wall hides the middle or a wide
## spread would leave some of the group out.
static func middle(
	simulation: Simulation, striker: SimActor, best: Vector2, radius: float
) -> Vector2:
	var group := BlowRules.enemies_near(simulation, striker, best, radius)
	var sum := Vector2.ZERO
	for each: SimActor in group:
		sum += each.position
	var found := sum / group.size()
	var fewer := BlowRules.enemies_near(simulation, striker, found, radius).size() < group.size()
	return best if fewer or not simulation.sees(striker.position, found) else found


## The direction of the charged attack toward that group, or zero. Its line is narrow: when the
## one through the middle hits fewer than the one at an enemy of the group, it takes the latter.
## A bolt bursts on whom it touches, so it always goes at an enemy of the group.
static func line(simulation: Simulation, holder: SimActor, way: Vector2, radius: float) -> Vector2:
	var reach := holder.reach(holder.stats.heavy)
	var best := _best(simulation, holder, way, reach, radius)
	if best == Vector2.INF:
		return Vector2.ZERO
	if SpellRules.is_spell(holder.stats.heavy):
		return holder.position.direction_to(best)
	var through := holder.position.direction_to(middle(simulation, holder, best, radius))
	var at_one := holder.position.direction_to(best)
	var fewer := (
		HeavyRules.reached(simulation, holder, through).size()
		< HeavyRules.reached(simulation, holder, at_one).size()
	)
	return at_one if fewer else through


## The enemy at the heart of the group, or `Vector2.INF`.
static func _best(
	simulation: Simulation, striker: SimActor, way: Vector2, reach: float, radius: float
) -> Vector2:
	var from := striker.position
	var foes := BlowRules.enemies_near(simulation, striker, from, reach)
	var near := _near(from, foes, way.normalized(), radius)
	return SpellRules.best_of(simulation, striker, near, radius)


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
