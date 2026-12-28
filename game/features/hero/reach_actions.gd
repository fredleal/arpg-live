class_name ReachActions
## What the attack button does with no enemy near: opens or takes what is in reach.


## Opens a chest in reach that is not guarded.
static func open(orders: HeroOrders) -> bool:
	for chest: Chest in orders.shut_chests():
		var free := ChestRules.guards_left(orders.world.simulation, chest) == 0
		if free and ChestRules.in_reach(orders.hero(), chest):
			orders.open(chest.id)
			return true
	return false


## Swaps with the closest item in reach. One further away takes a tap.
static func take(orders: HeroOrders) -> bool:
	var hero_actor := orders.hero()
	var closest: FloorItem = null
	for found: FloorItem in orders.items():
		# A potion is taken by walking over it: it must not hide an item that can be swapped.
		if found.item.kind == Item.Kind.POTION or not Loot.in_reach(hero_actor, found):
			continue
		var distance := hero_actor.position.distance_squared_to(found.position)
		if closest == null or distance < hero_actor.position.distance_squared_to(closest.position):
			closest = found
	if closest:
		orders.take(closest.id)
	return closest != null
