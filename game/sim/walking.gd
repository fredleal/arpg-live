class_name Walking
extends RefCounted
## How an actor walks in one tick, straight or around walls, and where it can get to.


static func step(simulation: Simulation, walker: SimActor, to: Vector2) -> void:
	var distance := walker.speed() / Simulation.TICKS_PER_SECOND
	var map := simulation.floor_map
	var aim := to
	if map != null:
		aim = simulation.routes().heading(walker, destination(simulation, walker, to))
	var next := aim
	if walker.position.distance_to(aim) > distance + Simulation.ARRIVAL_TOLERANCE:
		next = walker.position + walker.position.direction_to(aim) * distance
	walker.position = next if map == null else map.slide(walker.position, next)


## The point itself, or the closest one the walker can get to.
static func destination(simulation: Simulation, walker: SimActor, point: Vector2) -> Vector2:
	if simulation.floor_map == null:
		return simulation.inside_bounds(point)
	return simulation.routes().reachable(walker.position, point)
