class_name ArrivalRules
extends RefCounted
## How the rules add an enemy during a run.


## Adds an actor at the free spot nearest to `at`. It first acts on the next tick, and hunts
## `prey` unless that is 0. Returns its id, or 0 when there is no room and none arrives.
static func arrive(simulation: Simulation, stats: ActorStats, at: Vector2, prey: int) -> int:
	var body := SimActor.new(0, stats, simulation.inside_bounds(at))
	var spot := PlaceRules.place(simulation, body, body.position)
	if not BodyRules.is_free(body, spot, BodyRules.obstacles(simulation, body, spot, 0.0)):
		return 0
	var id := simulation.add_actor(stats, spot)
	simulation.actor(id).first_tick = simulation.tick_count + 1
	if prey != 0:
		simulation.hunt(id, prey)
	return id
