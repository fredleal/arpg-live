class_name BodyCheck
extends RefCounted
## For `FightCheck`: bodies do not overlap.


## The id of an actor that came closer to another than their bodies allow, or 0. Bodies may stay
## too close where they could not be placed apart, but never get closer. A run and a dash go
## through them.
static func overlapping(
	simulation: Simulation, positions: Dictionary[int, Vector2], charges: ChargeCheck
) -> int:
	var actors := simulation.actors()
	for first in actors:
		for second in actors:
			if first.id >= second.id or first.health.is_dead() or second.health.is_dead():
				continue
			if first.stats.body_radius <= 0.0 or second.stats.body_radius <= 0.0:
				continue
			if charges.ran(first) or charges.ran(second):
				continue
			var tick := simulation.tick_count
			# The tick it lands is checked: a dash does not end on a body.
			if first.is_dashing(tick + 1) or second.is_dashing(tick + 1):
				continue
			var apart := first.stats.body_radius + second.stats.body_radius - BodyRules.OVERLAP
			var now := first.position.distance_to(second.position)
			var before := positions[first.id].distance_to(positions[second.id])
			if now < minf(apart, before) - Simulation.ARRIVAL_TOLERANCE:
				return first.id
	return 0


## Looks at the tiles around the point itself, without the rules of `FloorMap`.
static func is_off_walls(map: FloorMap, at: Vector2) -> bool:
	if map == null:
		return true
	var local := at - Vector2(map.origin)
	var near := Simulation.ARRIVAL_TOLERANCE
	for y: int in [floori(local.y - near), floori(local.y + near)]:
		for x: int in [floori(local.x - near), floori(local.x + near)]:
			var inside := y >= 0 and y < map.rows.size() and x >= 0 and x < map.rows[y].length()
			if inside and map.rows[y][x] == FloorMap.FLOOR:
				return true
	return false
