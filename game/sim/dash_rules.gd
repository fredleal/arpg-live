class_name DashRules
extends RefCounted
## A dash: a quick way out that walls stop and bodies do not. Blows and arrows miss while it lasts
## (`SimActor.is_dashing`), and it never ends on a body.

## Parts of each step of the trail that are tried when the dash would end on a body.
const PARTS := 5


## It drops the order and what was being prepared, so that the actor does not walk back.
static func begin(simulation: Simulation, dasher: SimActor, way: Vector2) -> void:
	var stats := dasher.stats.dash
	var dash := Dash.new()
	dash.way = ArrowRules.toward(Vector2.ZERO, way)
	dash.end = simulation.tick_count + stats.ticks - 1
	dash.ready = simulation.tick_count + stats.cooldown_ticks
	dash.trail = [dasher.position]
	dasher.dash = dash
	dasher.halt()


## One tick of a dash under way. It slides along walls and stays in its room, as a walk does.
static func step(simulation: Simulation, dasher: SimActor) -> void:
	var stats := dasher.stats.dash
	var length := stats.distance / stats.ticks
	var to := dasher.position + dasher.dash.way * length
	dasher.position = Walking.slid(simulation, dasher.position, to)
	if dasher.room.has_area():
		dasher.position = dasher.position.clamp(dasher.room.position, dasher.room.end)
	dasher.dash.trail.append(dasher.position)
	if simulation.tick_count == dasher.dash.end:
		dasher.position = _landing(simulation, dasher)


## Where the dash ends: here, or back along the way it came, at the first spot without a body.
## When bodies have filled all of it, the nearest free spot.
static func _landing(simulation: Simulation, dasher: SimActor) -> Vector2:
	var here := dasher.position
	var trail := dasher.dash.trail
	var far := dasher.stats.dash.distance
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


static func _is_floor(simulation: Simulation, spot: Vector2) -> bool:
	return simulation.floor_map == null or simulation.floor_map.is_floor(spot)
