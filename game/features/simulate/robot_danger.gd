class_name RobotDanger
extends RefCounted
## The places that are about to be hit, as the warnings and the arrows show them, and where to step
## to get out of them.

## Where a warned attack starts, how far it reaches and the ticks until it lands.
var _circles: Array[Dictionary] = []
## The lines that arrows fly along and the lanes of charges: `from`, `to`, `radius`, the `wait` in
## ticks until what runs along it starts, and its `speed` in meters per tick.
var _lines: Array[Dictionary] = []
var _margin: float


func _init(eyes: RobotEyes, margin: float) -> void:
	_margin = margin
	for attacker: SimActor in eyes.warning:
		_add_warning(eyes.hero, attacker, maxi(attacker.strike_tick - eyes.tick, 0))
	for arrow: Arrow in eyes.arrows:
		_add_line(arrow.position, arrow.end, ArrowRules.HIT_RADIUS, 0, arrow.attack.arrow_speed)


func is_safe(point: Vector2) -> bool:
	return ticks_left(point) == INF


## Ticks until the first hit at `point` lands, or `INF` when nothing is on its way there.
func ticks_left(point: Vector2) -> float:
	var left := INF
	for circle: Dictionary in _circles:
		var distance := point.distance_to(circle["center"])
		if distance <= circle["radius"] and distance >= circle["hole"]:
			left = minf(left, circle["wait"])
	for line: Dictionary in _lines:
		var closest := Geometry2D.get_closest_point_to_segment(point, line["from"], line["to"])
		if point.distance_to(closest) <= line["radius"]:
			var flight: float = closest.distance_to(line["from"]) / maxf(line["speed"], 0.001)
			left = minf(left, line["wait"] + (flight if line["speed"] > 0.0 else 0.0))
	return left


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


## A charge is its lane: while it is aimed, and while the charger runs down the rest of it.
func _add_warning(hero: SimActor, attacker: SimActor, wait: int) -> void:
	var attack := attacker.attack
	if attack.charge_speed > 0.0:
		var width := ChargerRules.half_width(attacker, hero)
		var left := 0 if ChargerRules.runs(attacker) else wait
		_add_line(attacker.position, attacker.charge.end, width, left, attack.charge_speed)
	elif attack.directions <= 1 and attack.arrow_speed <= 0.0:
		var circle := {"center": attacker.position, "radius": attack.reach + _margin, "wait": wait}
		_circles.append(circle.merged({"hole": maxf(attack.inner_reach - _margin, 0.0)}))
	else:
		for way: Vector2 in ArrowRules.ways(attacker.aim, attack.directions):
			var end := attacker.position + way * attack.reach
			_add_line(attacker.position, end, ArrowRules.HIT_RADIUS, wait, attack.arrow_speed)


## `speed` is in meters per second.
func _add_line(from: Vector2, to: Vector2, radius: float, wait: int, speed: float) -> void:
	var line := {"from": from, "to": to, "radius": radius + _margin, "wait": wait}
	line["speed"] = speed / Simulation.TICKS_PER_SECOND
	_lines.append(line)


func _distance(point: Vector2) -> float:
	var total := 0.0
	for circle: Dictionary in _circles:
		total += point.distance_to(circle["center"])
	return total


static func is_open(simulation: Simulation, from: Vector2, to: Vector2) -> bool:
	if simulation.inside_bounds(to) != to:
		return false
	return simulation.sees(from, to)
