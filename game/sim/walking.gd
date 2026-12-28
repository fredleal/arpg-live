class_name Walking
extends RefCounted
## How an actor walks in one tick, straight or around walls, and where it can get to.


## One tick of a move order, which ends on arrival.
static func follow(simulation: Simulation, walker: SimActor) -> void:
	step(simulation, walker, walker.order_point)
	if walker.position == walker.order_point:
		walker.order = SimActor.Order.NONE


## Goes on with a move order while it does something else that allows it, such as a spin.
static func keep_on(simulation: Simulation, walker: SimActor) -> void:
	if walker.order == SimActor.Order.MOVE:
		follow(simulation, walker)
		walker.stay_in_room()


static func step(simulation: Simulation, walker: SimActor, to: Vector2) -> void:
	var pace := StrideRules.pace(simulation, walker) * ZoneRules.pace(simulation, walker)
	var distance := walker.speed() * pace / Simulation.TICKS_PER_SECOND
	var map := simulation.floor_map
	var aim := to
	if map != null:
		aim = simulation.routes().heading(walker, destination(simulation, walker, to))
	var next := aim
	if walker.position.distance_to(aim) > distance + Simulation.ARRIVAL_TOLERANCE:
		next = walker.position + walker.position.direction_to(aim) * distance
	BodyRules.step(simulation, walker, next, to)


## Where a step ends when only walls and the edge of the room are in the way.
static func slid(simulation: Simulation, from: Vector2, to: Vector2) -> Vector2:
	if simulation.floor_map == null:
		return simulation.inside_bounds(to)
	return simulation.floor_map.slide(from, to)


## The point itself, or the closest one the walker can get to.
static func destination(simulation: Simulation, walker: SimActor, point: Vector2) -> Vector2:
	if simulation.floor_map == null:
		return simulation.inside_bounds(point)
	return simulation.routes().reachable(walker.position, point)
