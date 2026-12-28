class_name BodyCheck
extends RefCounted
## For `FightCheck`: bodies do not overlap.


## The id of an actor that came closer to another than their bodies allow, or 0. Bodies may stay
## too close where they could not be placed apart, but never get closer. A run and a dash go
## through them.
static func overlapping(
	simulation: Simulation, positions: Dictionary[int, Vector2], charges: ChargeCheck
) -> int:
	var solid := simulation.actors().filter(
		func(each: SimActor) -> bool:
			return each.stats.body_radius > 0.0 and not each.health.is_dead()
	)
	# The tick it lands is checked: a dash does not end on a body.
	var next_tick := simulation.tick_count + 1
	for index in solid.size():
		var first: SimActor = solid[index]
		for other in range(index + 1, solid.size()):
			var second: SimActor = solid[other]
			var apart := first.stats.body_radius + second.stats.body_radius - BodyRules.OVERLAP
			var now := first.position.distance_to(second.position)
			# Nearly every pair is far apart, and there are many of them.
			if now >= apart - Simulation.ARRIVAL_TOLERANCE:
				continue
			if charges.ran(first) or charges.ran(second):
				continue
			if first.is_dashing(next_tick) or second.is_dashing(next_tick):
				continue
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
