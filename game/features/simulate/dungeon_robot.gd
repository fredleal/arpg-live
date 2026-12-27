class_name DungeonRobot
extends RefCounted
## Plays a dungeon as a simple player: attacks an enemy that it sees nearby, otherwise walks to
## the exit, strikes all around when enemies surround it, and drinks a potion when badly hurt.
## It only gives the commands a player can give.

const HERO := 1
## It drinks below one part in this many of its health.
const DRINK_BELOW := 3
## Meters. About as far as an enemy notices the hero.
const SIGHT := 8.0
## It strikes all around when at least this many enemies are in reach.
const BLOW_AT := 2


## The commands for the next tick: none while nothing has to change.
static func commands(simulation: Simulation) -> Array[SimCommand]:
	return _orders(simulation) + drinks(simulation)


## A drink when the hero is badly hurt and has a potion, otherwise nothing.
static func drinks(simulation: Simulation) -> Array[SimCommand]:
	var hero := simulation.actor(HERO)
	var low := hero.health.current * DRINK_BELOW < hero.health.maximum
	if low and hero.potions > 0 and not hero.health.is_dead():
		return [SimCommand.drink(HERO)]
	return []


## None while the order of the hero is still the right one.
static func _orders(simulation: Simulation) -> Array[SimCommand]:
	var hero := simulation.actor(HERO)
	if hero.health.is_dead():
		return []
	if _strikes_all_around(simulation, hero):
		return [SimCommand.blow(HERO)]
	# An attack goes on until the target is dead, so that the robot does not change its mind.
	if hero.order == SimActor.Order.ATTACK:
		return []
	var enemy := _nearest_seen(simulation, hero)
	if enemy != null:
		return [SimCommand.attack(HERO, enemy.id)]
	if hero.order == SimActor.Order.MOVE:
		return []
	return [SimCommand.move(HERO, simulation.exit_point)]


## Whether the blow is ready and would hit at least two.
static func _strikes_all_around(simulation: Simulation, hero: SimActor) -> bool:
	if not CommandRules.why_ignored(simulation, SimCommand.blow(HERO)).is_empty():
		return false
	return BlowRules.reached(simulation, hero).size() >= BLOW_AT


static func _nearest_seen(simulation: Simulation, hero: SimActor) -> SimActor:
	var nearest: SimActor = null
	var closest := SIGHT * SIGHT
	for each: SimActor in simulation.targets_of(HERO):
		var distance := hero.position.distance_squared_to(each.position)
		if distance <= closest and simulation.sees(hero.position, each.position):
			nearest = each
			closest = distance
	return nearest
