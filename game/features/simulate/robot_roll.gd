class_name RobotRoll
extends RefCounted
## When the careful robot rolls: walking would not get it out before the hit lands.

## Meters between the points of a walk that are tried.
const STRIDE := 0.1


## The roll to send, or null to walk to `out`, which is `Vector2.INF` when no walk ends safe. The
## game says whether a roll is allowed now.
static func instead(
	simulation: Simulation, hero: SimActor, danger: RobotDanger, out: Vector2
) -> SimCommand:
	if hero.stats.dash == null or _walks_out(hero, danger, out):
		return null
	var far := PackedFloat32Array([hero.stats.dash.distance])
	var to := danger.way_out(simulation, hero.position, far)
	if to == Vector2.INF:
		return null
	var roll := SimCommand.dash(hero.id, to - hero.position)
	return roll if CommandRules.why_ignored(simulation, roll).is_empty() else null


## Whether a walk toward `out` leaves the danger before the first hit on the hero lands.
static func _walks_out(hero: SimActor, danger: RobotDanger, out: Vector2) -> bool:
	if out == Vector2.INF or hero.speed() <= 0.0:
		return false
	var point := hero.position
	while point != out and not danger.is_safe(point):
		point = point.move_toward(out, STRIDE)
	var meters := hero.position.distance_to(point)
	return meters * Simulation.TICKS_PER_SECOND / hero.speed() <= danger.ticks_left(hero.position)
