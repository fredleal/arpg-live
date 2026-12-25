class_name BodyRules
extends RefCounted
## Bodies do not overlap: where a walker can step, and where a new or teleported actor fits.

## Meters that two bodies may overlap. No step or placement goes deeper.
const OVERLAP := 0.05
## Meters between the spots tried around a taken one, and how many rings of them are tried.
const SPACING := 0.1
const RINGS := 30


## Moves the walker towards `next`, on the way to `goal`, without walking into a body. It steps
## around the body in the way, or trades places with it, or stays.
static func step(simulation: Simulation, walker: SimActor, next: Vector2, goal: Vector2) -> void:
	var end := Walking.slid(simulation, walker.position, next)
	var blocker := in_the_way(simulation, walker, end)
	if blocker == null:
		walker.turn = 0
		walker.position = end
		return
	var taken := blocker.position.distance_to(goal) < _apart(walker, blocker)
	if taken and walker.order == SimActor.Order.MOVE:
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


## The point itself when the body fits there, or else the nearest free spot tried around it.
## The point too when none has room.
static func place(simulation: Simulation, body: SimActor, at: Vector2) -> Vector2:
	# Listed once: a crowd on one spot tries thousands of spots for each body.
	var others := simulation.actors()
	if _fits(others, body, at):
		return at
	for ring in range(1, RINGS + 1):
		var best := at
		for offset: Vector2i in _ring(ring):
			var spot := at + Vector2(offset) * SPACING
			var closer := best == at or at.distance_squared_to(spot) < at.distance_squared_to(best)
			if closer and _is_reachable(simulation, at, spot) and _fits(others, body, spot):
				best = spot
		if best != at:
			return best
	return at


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


## The shortest distance allowed between two actors. 0 or less when either has no body.
static func _apart(body: SimActor, other: SimActor) -> float:
	if body.stats.body_radius <= 0.0 or other.stats.body_radius <= 0.0:
		return 0.0
	return body.stats.body_radius + other.stats.body_radius - OVERLAP


## Whether the body would be clear of every living one there, apart from `partner`.
static func _fits(
	others: Array[SimActor], body: SimActor, at: Vector2, partner: SimActor = null
) -> bool:
	var radius := body.stats.body_radius
	for other: SimActor in others:
		# Most are far: they are left before anything that costs a call.
		if at.distance_to(other.position) >= radius + other.stats.body_radius:
			continue
		if other == body or other == partner or other.health.is_dead():
			continue
		if at.distance_to(other.position) < _apart(body, other):
			return false
	return true


## The nearest living body that a step to `at` would overlap too much. A step that does not come
## closer is free, so that bodies that could not be placed apart can leave each other.
static func in_the_way(simulation: Simulation, walker: SimActor, at: Vector2) -> SimActor:
	var nearest: SimActor = null
	var radius := walker.stats.body_radius
	if radius <= 0.0:
		return nearest
	for other: SimActor in simulation.actors():
		var distance := at.distance_to(other.position)
		# Most are far: they are left before anything that costs a call.
		if distance >= radius + other.stats.body_radius:
			continue
		if other == walker or other.health.is_dead():
			continue
		if distance >= _apart(walker, other):
			continue
		if distance >= walker.position.distance_to(other.position):
			continue
		if nearest == null or distance < at.distance_to(nearest.position):
			nearest = other
	return nearest


## A step of the same length along the side of the blocker that the walker has turned to.
static func _step_around(
	simulation: Simulation, walker: SimActor, blocker: SimActor, end: Vector2
) -> bool:
	var length := walker.position.distance_to(end)
	var side := walker.position.direction_to(blocker.position).orthogonal() * signi(walker.turn)
	var spot := Walking.slid(simulation, walker.position, walker.position + side * length)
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
	if blocker.preparing != 0 or blocker.position.distance_to(goal) < _apart(walker, blocker):
		return false
	if walker.order == SimActor.Order.ATTACK:
		if blocker.order != SimActor.Order.NONE or blocker.id == walker.order_target:
			return false
	if _way(simulation, blocker.position, goal) >= _way(simulation, walker.position, goal):
		return false
	return (
		_fits(simulation.actors(), walker, blocker.position, blocker)
		and _fits(simulation.actors(), blocker, walker.position, walker)
	)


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
