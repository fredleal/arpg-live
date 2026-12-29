class_name Loot
extends RefCounted
## The rules of items on the floor: what the dead drop, who picks it up and who swaps it
## (ADR 0027).

## Meters from the middle of an actor to an item that it walks over or swaps.
const PICKUP_REACH := 0.5


static func drop(simulation: Simulation, dead: SimActor) -> void:
	# First: gold draws on its own, also from an actor that drops no item.
	GoldRules.drop(simulation, dead)
	if dead.stats.drops == null:
		return
	_draw_drop(simulation, dead)
	# Drawn only where an event asks for it, so that other runs draw as before.
	var more := simulation.run_events.more_loot_percent
	if more > 0 and simulation.rng.range_int(1, 100) <= more:
		_draw_drop(simulation, dead)


static func _draw_drop(simulation: Simulation, dead: SimActor) -> void:
	var item := dead.stats.drops.draw(simulation.rng)
	if item != null:
		lay(simulation, item, dead.position)


## Puts an item on the floor, with the next id.
static func lay(simulation: Simulation, item: Item, at: Vector2) -> void:
	simulation.items_laid += 1
	simulation.floor_items.append(FloorItem.new(simulation.items_laid, item, at))


## Gives `actor` an item it brings into a run: a potion is carried, anything else is worn.
static func give(actor: SimActor, item: Item) -> void:
	if item.kind == Item.Kind.POTION:
		Potions.take(actor, item)
	else:
		actor.wear(item)


## Returns null when no item on the floor has this id.
static func find(simulation: Simulation, item_id: int) -> FloorItem:
	for found: FloorItem in simulation.floor_items:
		if found.id == item_id:
			return found
	return null


static func in_reach(actor: SimActor, found: FloorItem) -> bool:
	return actor.position.distance_to(found.position) <= PICKUP_REACH


static func pick_up(simulation: Simulation) -> void:
	GoldRules.pick_up(simulation)
	# Most ticks: the run pays for loot only while something lies on the floor.
	if simulation.floor_items.is_empty():
		return
	for each: SimActor in simulation.near.living:
		if each.stats.picks_up and not each.health.is_dead():
			_wear_under(simulation, each)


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
static func _wear_under(simulation: Simulation, actor: SimActor) -> void:
	var floor_items := simulation.floor_items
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
			_note_find(simulation, actor, found)


## What the actor wore of that kind takes the place on the floor.
static func _swap(simulation: Simulation, actor: SimActor, found: FloorItem) -> void:
	simulation.floor_items.erase(found)
	var old := actor.wear(found.item)
	_note_find(simulation, actor, found)
	if old != null:
		lay(simulation, old, found.position)
		simulation.floor_items[-1].left_behind = true


## Taking back what was left behind finds nothing.
static func _note_find(simulation: Simulation, actor: SimActor, found: FloorItem) -> void:
	if not found.left_behind:
		simulation.events.append(SimEvent.new(SimEvent.Kind.FIND, actor.id, found.id))
