class_name ChestRules
extends RefCounted
## The rules of chests: who can open one and what comes out of it.

## Meters from the middle of an actor to a chest that it can open.
const OPEN_REACH := 1.0


## Returns null when no chest has this id.
static func find(simulation: Simulation, chest_id: int) -> Chest:
	if chest_id < 1 or chest_id > simulation.chests.size():
		return null
	return simulation.chests[chest_id - 1]


static func in_reach(actor: SimActor, chest: Chest) -> bool:
	return actor.position.distance_to(chest.position) <= OPEN_REACH


## How many of the chest's guards are alive. It is shut while this is above 0.
static func guards_left(simulation: Simulation, chest: Chest) -> int:
	var left := 0
	for id: int in chest.guards:
		if not simulation.actor(id).health.is_dead():
			left += 1
	return left


## One tick of an open order: walks to the chest and, in reach, opens it if no guard is left. The
## order ends there either way, or when another actor has opened the chest.
static func open(simulation: Simulation, actor: SimActor) -> void:
	var chest := find(simulation, actor.order_target)
	if not chest.opened and not in_reach(actor, chest):
		Walking.step(simulation, actor, chest.position)
	if not chest.opened and not in_reach(actor, chest):
		return
	actor.order = SimActor.Order.NONE
	if not chest.opened and guards_left(simulation, chest) == 0:
		_spill(simulation, chest)


static func _spill(simulation: Simulation, chest: Chest) -> void:
	chest.opened = true
	GoldRules.spill(simulation, chest)
	var item := chest.drops.draw(simulation.rng)
	if item != null:
		Loot.lay(simulation, item, chest.position)
