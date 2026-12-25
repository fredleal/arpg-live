class_name PlaceRules
extends RefCounted
## Where a new or teleported actor fits, so that bodies do not overlap.

## Meters between the spots tried around a taken one, and how many rings of them are tried.
const SPACING := 0.1
const RINGS := 30


## The point itself when the body fits there, or else the nearest free spot tried around it.
## The point too when none has room.
static func place(simulation: Simulation, body: SimActor, at: Vector2) -> Vector2:
	var near := _near(simulation, body, at)
	if _is_free(body, at, near):
		return at
	for ring in range(1, RINGS + 1):
		var best := at
		for offset: Vector2i in _ring(ring):
			var spot := at + Vector2(offset) * SPACING
			var closer := best == at or at.distance_squared_to(spot) < at.distance_squared_to(best)
			if closer and _is_free(body, spot, near) and _is_reachable(simulation, at, spot):
				best = spot
		if best != at:
			return best
	return at


## The living bodies that could overlap a spot that is tried.
static func _near(simulation: Simulation, body: SimActor, at: Vector2) -> Array[SimActor]:
	var farthest := (Vector2.ONE * SPACING * RINGS).length()
	return simulation.actors().filter(
		func(other: SimActor) -> bool:
			var reach := farthest + BodyRules.apart(body, other)
			var is_other := other != body and not other.health.is_dead()
			return is_other and at.distance_to(other.position) <= reach
	)


## Whether the body would be clear of the others there. The one in the way goes first in the list:
## it is likely in the way of the next spots too, and a crowd takes thousands of them.
static func _is_free(body: SimActor, at: Vector2, others: Array[SimActor]) -> bool:
	for index in others.size():
		var other := others[index]
		if at.distance_to(other.position) < BodyRules.apart(body, other):
			others[index] = others[0]
			others[0] = other
			return false
	return true


## The offsets on the edge of a square around zero.
static func _ring(ring: int) -> Array[Vector2i]:
	var offsets: Array[Vector2i] = []
	for along in range(-ring, ring):
		offsets.append(Vector2i(along, -ring))
		offsets.append(Vector2i(ring, along))
		offsets.append(Vector2i(-along, ring))
		offsets.append(Vector2i(-ring, -along))
	return offsets


static func _is_reachable(simulation: Simulation, from: Vector2, spot: Vector2) -> bool:
	if simulation.floor_map == null:
		return simulation.bounds.grow(Simulation.ARRIVAL_TOLERANCE).has_point(spot)
	if not simulation.floor_map.is_floor(spot):
		return false
	return simulation.routes().reachable(from, spot) == spot
