class_name Loot
extends RefCounted
## The rules of items on the floor: what the dead drop, who picks it up and who swaps it
## (ADR 0027).

## Meters from the middle of an actor to an item that it walks over or swaps.
const PICKUP_REACH := 0.5


static func drop(simulation: Simulation, dead: SimActor) -> void:
	if dead.stats.drops == null:
		return
	var item := dead.stats.drops.draw(simulation.rng)
	if item != null:
		lay(simulation, item, dead.position)


## Puts an item on the floor, with the next id.
static func lay(simulation: Simulation, item: Item, at: Vector2) -> void:
	simulation.items_laid += 1
	simulation.floor_items.append(FloorItem.new(simulation.items_laid, item, at))


## Returns null when no item on the floor has this id.
static func find(simulation: Simulation, item_id: int) -> FloorItem:
	for found: FloorItem in simulation.floor_items:
		if found.id == item_id:
			return found
	return null


static func in_reach(actor: SimActor, found: FloorItem) -> bool:
	return actor.position.distance_to(found.position) <= PICKUP_REACH


static func pick_up(simulation: Simulation) -> void:
	# Most ticks: the run pays for loot only while something lies on the floor.
	if simulation.floor_items.is_empty():
		return
	for each: SimActor in simulation.actors():
		if each.stats.picks_up and not each.health.is_dead():
			_wear_under(simulation.floor_items, each)


## One tick of a take order: walks to the item and, in reach, swaps it with the worn one. The order
## ends there, or when the item is gone.
static func take(simulation: Simulation, actor: SimActor) -> void:
	var found := find(simulation, actor.order_target)
	if found != null and not in_reach(actor, found):
		Walking.step(simulation, actor, found.position)
	if found != null and not in_reach(actor, found):
		return
	actor.order = SimActor.Order.NONE
	if found == null:
		return
	if found.item.kind != Item.Kind.POTION:
		_swap(simulation, actor, found)
	elif Potions.take(actor, found.item):
		simulation.floor_items.erase(found)


## Every item under the actor whose place is empty is worn, and every potion it has room for is
## carried.
static func _wear_under(floor_items: Array[FloorItem], actor: SimActor) -> void:
	# A copy: the loop takes items away.
	for found: FloorItem in floor_items.duplicate():
		if not in_reach(actor, found):
			continue
		if found.item.kind == Item.Kind.POTION:
			if Potions.take(actor, found.item):
				floor_items.erase(found)
		elif not actor.worn.has(found.item.kind):
			floor_items.erase(found)
			actor.wear(found.item)


## What the actor wore of that kind takes the place on the floor.
static func _swap(simulation: Simulation, actor: SimActor, found: FloorItem) -> void:
	simulation.floor_items.erase(found)
	var old := actor.wear(found.item)
	if old != null:
		lay(simulation, old, found.position)
