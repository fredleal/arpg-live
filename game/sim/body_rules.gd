class_name BodyRules
extends RefCounted
## Bodies do not overlap: where a walker can step. `PlaceRules` finds where a new actor fits.

## Meters that two bodies may overlap. No step or placement goes deeper.
const OVERLAP := 0.05


## Moves the walker towards `next`, on the way to `goal`, without walking into a body. It steps
## around the body in the way, or trades places with it, or stays.
static func step(simulation: Simulation, walker: SimActor, next: Vector2, goal: Vector2) -> void:
	var end := _end_of(simulation, walker, next)
	var blocker := in_the_way(simulation, walker, end)
	if blocker == null:
		walker.turn = 0
		walker.position = end
		return
	var taken := blocker.position.distance_to(goal) < apart(walker, blocker)
	if taken and walker.order in [SimActor.Order.MOVE, SimActor.Order.TAKE, SimActor.Order.OPEN]:
		walker.order = SimActor.Order.NONE
		# A search for the prey ends here too, or the next tick would order the same walk again.
		if walker.memory == SimActor.Memory.SEEKS:
			walker.memory = SimActor.Memory.NONE
	else:
		_get_past(simulation, walker, blocker, end, goal)


## Along one side of the blocker. When that is shut: past it by trading places, or else along the
## other side. A walker turns back only once until it walks straight again, so it does not shake.
static func _get_past(
	simulation: Simulation, walker: SimActor, blocker: SimActor, end: Vector2, goal: Vector2
) -> void:
	if walker.turn == 0:
		var side := walker.position.direction_to(blocker.position).orthogonal()
		walker.turn = 1 if side.dot(end - walker.position) >= 0.0 else -1
	if _step_around(simulation, walker, blocker, end):
		return
	if _may_trade(simulation, walker, blocker, goal):
		_trade(simulation, walker, blocker)
	elif absi(walker.turn) == 1:
		walker.turn *= -2
		_step_around(simulation, walker, blocker, end)


## The shortest distance allowed between two actors. 0 or less when either has no body.
static func apart(body: SimActor, other: SimActor) -> float:
	if body.stats.body_radius <= 0.0 or other.stats.body_radius <= 0.0:
		return 0.0
	return body.stats.body_radius + other.stats.body_radius - OVERLAP


## The living bodies that could overlap `body` within `reach` meters around a point.
static func obstacles(
	simulation: Simulation, body: SimActor, at: Vector2, reach: float
) -> Array[SimActor]:
	# Two bodies are never farther apart than their radii, and `around` adds the other's.
	var close := simulation.near.around(at, reach + body.stats.body_radius)
	return close.filter(
		func(other: SimActor) -> bool:
			if other == body or other.health.is_dead():
				return false
			return at.distance_to(other.position) <= reach + apart(body, other)
	)


## Whether the body would be clear of the others there. The one in the way goes first in the list:
## it is likely in the way of the next spots too, and a crowd takes thousands of them.
static func is_free(body: SimActor, at: Vector2, others: Array[SimActor]) -> bool:
	for index in others.size():
		var other := others[index]
		if at.distance_to(other.position) < apart(body, other):
			others[index] = others[0]
			others[0] = other
			return false
	return true


## Whether two actors would both stay in their rooms and be clear of all the others after they trade
## places. A room would pull one that left it back, onto the other.
static func _can_swap(simulation: Simulation, walker: SimActor, blocker: SimActor) -> bool:
	if not (walker.is_in_room(blocker.position) and blocker.is_in_room(walker.position)):
		return false
	var around_blocker := obstacles(simulation, walker, blocker.position, 0.0)
	var around_walker := obstacles(simulation, blocker, walker.position, 0.0)
	around_blocker.erase(blocker)
	around_walker.erase(walker)
	return (
		is_free(walker, blocker.position, around_blocker)
		and is_free(blocker, walker.position, around_walker)
	)


## The nearest living body that a step to `at` would overlap too much. A step that does not come
## closer is free, so that bodies that could not be placed apart can leave each other.
static func in_the_way(simulation: Simulation, walker: SimActor, at: Vector2) -> SimActor:
	var nearest: SimActor = null
	var radius := walker.stats.body_radius
	if radius <= 0.0:
		return nearest
	for other: SimActor in simulation.near.around(at, radius):
		var distance := at.distance_to(other.position)
		# Most are far: they are left before anything that costs a call.
		if distance >= radius + other.stats.body_radius:
			continue
		if other == walker or other.health.is_dead():
			continue
		if distance >= apart(walker, other):
			continue
		if distance >= walker.position.distance_to(other.position):
			continue
		if nearest == null or distance < at.distance_to(nearest.position):
			nearest = other
	return nearest


## Where a step to `to` ends: walls and the room of the walker cut it short before the bodies are
## looked at, or the room would push it into one afterwards.
static func _end_of(simulation: Simulation, walker: SimActor, to: Vector2) -> Vector2:
	var end := Walking.slid(simulation, walker.position, to)
	var room := walker.room
	return end.clamp(room.position, room.end) if room.has_area() else end


## A step of the same length along the side of the blocker that the walker has turned to.
static func _step_around(
	simulation: Simulation, walker: SimActor, blocker: SimActor, end: Vector2
) -> bool:
	var length := walker.position.distance_to(end)
	var side := walker.position.direction_to(blocker.position).orthogonal() * signi(walker.turn)
	var spot := _end_of(simulation, walker, walker.position + side * length)
	# A wall can cut a side step short. A tiny rest of it is no way around.
	if walker.position.distance_to(spot) < length * 0.5:
		return false
	if in_the_way(simulation, walker, spot) != null:
		return false
	walker.position = spot
	return true


## The way past a body in a one-tile corridor: a walker with a move order may trade places with
## anybody, and a chasing hunter with one that stands idle. Only when that brings it closer to
## its goal.
static func _may_trade(
	simulation: Simulation, walker: SimActor, blocker: SimActor, goal: Vector2
) -> bool:
	# A goal inside the blocker is not past it: trading back and forth would never end.
	if blocker.preparing != 0 or blocker.blow_strike != 0 or ChargerRules.runs(blocker):
		return false
	if blocker.position.distance_to(goal) < apart(walker, blocker):
		return false
	# Where enemies take turns, one that waits walks around its prey and never trades with it.
	if simulation.close_attackers > 0 and blocker.id == walker.prey:
		return false
	if walker.order == SimActor.Order.ATTACK:
		if blocker.order != SimActor.Order.NONE or blocker.id == walker.order_target:
			return false
	if _way(simulation, blocker.position, goal) >= _way(simulation, walker.position, goal):
		return false
	return _can_swap(simulation, walker, blocker)


## Meters to walk from one floor point to another, around the walls.
static func _way(simulation: Simulation, from: Vector2, to: Vector2) -> float:
	if simulation.sees(from, to):
		return from.distance_to(to)
	var length := 0.0
	var at := from
	for corner: Vector2 in simulation.routes().paths.find(from, to):
		length += at.distance_to(corner)
		at = corner
	return length + at.distance_to(to)


static func _trade(simulation: Simulation, walker: SimActor, blocker: SimActor) -> void:
	var from := walker.position
	walker.position = blocker.position
	blocker.position = from
	walker.route.clear()
	blocker.route.clear()
	simulation.events.append(SimEvent.new(SimEvent.Kind.SWAP, walker.id, blocker.id))
