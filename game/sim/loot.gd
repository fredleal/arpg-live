class_name Loot
extends RefCounted
## The rules of items on the floor: what the dead drop, and who picks it up (ADR 0027).

## Meters from the middle of an actor to an item that it walks over.
const PICKUP_REACH := 0.5


static func drop(simulation: Simulation, dead: SimActor) -> void:
	if dead.stats.drops == null:
		return
	var item := dead.stats.drops.draw(simulation.rng)
	if item != null:
		simulation.floor_items.append(FloorItem.new(item, dead.position))


static func pick_up(simulation: Simulation) -> void:
	# Most ticks: the run pays for loot only while something lies on the floor.
	if simulation.floor_items.is_empty():
		return
	for each: SimActor in simulation.actors():
		if each.stats.picks_up and not each.health.is_dead():
			_pick_up_under(simulation.floor_items, each)


## Every item under the actor is worn. What it wore of that kind takes the place on the floor.
static func _pick_up_under(floor_items: Array[FloorItem], actor: SimActor) -> void:
	# A copy: what is put down now is not looked at again in this tick.
	for found: FloorItem in floor_items.duplicate():
		if actor.position.distance_to(found.position) > PICKUP_REACH:
			if found.waits_for == actor.id:
				found.waits_for = 0
			continue
		if found.waits_for == actor.id:
			continue
		floor_items.erase(found)
		var old := actor.wear(found.item)
		if old != null:
			var put_down := FloorItem.new(old, found.position)
			put_down.waits_for = actor.id
			floor_items.append(put_down)
