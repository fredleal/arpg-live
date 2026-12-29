class_name RobotDanger
extends RefCounted
## The places that are about to be hit, as the warnings and the arrows show them, and where to step
## to get out of them.

## Where a warned attack starts, and how far it reaches.
var _circles: Array[Dictionary] = []
## The lines that arrows fly along.
var _lines: Array[PackedVector2Array] = []
var _margin: float


func _init(eyes: RobotEyes, margin: float) -> void:
	_margin = margin
	for attacker: SimActor in eyes.warning:
		var attack := attacker.attack
		if attack.directions <= 1 and attack.arrow_speed <= 0.0:
			var hole := maxf(attack.inner_reach - margin, 0.0)
			var circle := {"center": attacker.position, "radius": attack.reach + margin}
			_circles.append(circle.merged({"hole": hole}))
			continue
		for way: Vector2 in ArrowRules.ways(attacker.aim, attack.directions):
			_add_line(attacker.position, attacker.position + way * attack.reach)
	for arrow: Arrow in eyes.arrows:
		_add_line(arrow.position, arrow.end)


func is_safe(point: Vector2) -> bool:
	for circle: Dictionary in _circles:
		var distance := point.distance_to(circle["center"])
		if distance <= circle["radius"] and distance >= circle["hole"]:
			return false
	for line: PackedVector2Array in _lines:
		var closest := Geometry2D.get_closest_point_to_segment(point, line[0], line[1])
		if point.distance_to(closest) <= ArrowRules.HIT_RADIUS + _margin:
			return false
	return true


## The shortest of `steps` from `from` that ends out of danger with no wall on the way, or
## `Vector2.INF` when none does. Of equally short ones, the farthest from the attackers.
func way_out(simulation: Simulation, from: Vector2, steps: PackedFloat32Array) -> Vector2:
	for length in steps:
		var best := Vector2.INF
		for way: Vector2 in ArrowRules.AROUND:
			var point := from + way * length
			if not is_open(simulation, from, point) or not is_safe(point):
				continue
			if best == Vector2.INF or _distance(point) > _distance(best):
				best = point
		if best != Vector2.INF:
			return best
	return Vector2.INF


func _add_line(from: Vector2, to: Vector2) -> void:
	_lines.append(PackedVector2Array([from, to]))


func _distance(point: Vector2) -> float:
	var total := 0.0
	for circle: Dictionary in _circles:
		total += point.distance_to(circle["center"])
	return total


static func is_open(simulation: Simulation, from: Vector2, to: Vector2) -> bool:
	if simulation.inside_bounds(to) != to:
		return false
	return simulation.sees(from, to)
