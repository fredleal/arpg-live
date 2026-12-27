class_name DashRules
extends RefCounted
## A dash: a quick way out that walls stop and bodies do not. Blows and arrows miss while it lasts
## (`SimActor.is_dashing`), and it never ends on a body.

## Parts of each step of the trail that are tried when the dash would end on a body.
const PARTS := 5


## It drops the order and what was being prepared, so that the actor does not walk back.
static func begin(
	simulation: Simulation, dasher: SimActor, way: Vector2, leap: DashStats = null
) -> void:
	var stats := dasher.stats.dash if leap == null else leap
	var dash := Dash.new()
	dash.stats = leap
	dash.way = ArrowRules.toward(Vector2.ZERO, way)
	dash.end = simulation.tick_count + stats.ticks - 1
	dash.ready = simulation.tick_count + stats.cooldown_ticks
	# A leap leaves the wait of the dash as it is.
	if leap != null:
		dash.ready = 0 if dasher.dash == null else dasher.dash.ready
	dash.trail = [dasher.position]
	dasher.dash = dash
	dasher.halt()


## One tick of a dash under way. It slides along walls and stays in its room, as a walk does.
static func step(simulation: Simulation, dasher: SimActor) -> void:
	var stats := _stats_of(dasher)
	var length := stats.distance / stats.ticks
	var to := dasher.position + dasher.dash.way * length
	dasher.position = Walking.slid(simulation, dasher.position, to)
	dasher.stay_in_room()
	dasher.dash.trail.append(dasher.position)
	PowerUpRules.leave_trail(simulation, dasher)
	if simulation.tick_count == dasher.dash.end:
		dasher.position = _landing(simulation, dasher)


## Where the dash ends: here, or back along the way it came, at the first spot without a body.
## When bodies have filled all of it, the nearest free spot.
static func _landing(simulation: Simulation, dasher: SimActor) -> Vector2:
	var here := dasher.position
	var trail := dasher.dash.trail
	var far := _stats_of(dasher).distance
	var others := BodyRules.obstacles(simulation, dasher, here, far)
	if BodyRules.is_free(dasher, here, others):
		return here
	for index in range(trail.size() - 1, 0, -1):
		for part in range(1, PARTS + 1):
			var spot := trail[index].lerp(trail[index - 1], float(part) / PARTS)
			# A step slides along x, then y: the straight line between its ends can cut a corner.
			if _is_floor(simulation, spot) and BodyRules.is_free(dasher, spot, others):
				return spot
	return PlaceRules.place(simulation, dasher, here)


static func _stats_of(dasher: SimActor) -> DashStats:
	return dasher.stats.dash if dasher.dash.stats == null else dasher.dash.stats


static func _is_floor(simulation: Simulation, spot: Vector2) -> bool:
	return simulation.floor_map == null or simulation.floor_map.is_floor(spot)
