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
## It strikes all around, or along a line, when at least this many enemies are in reach.
const BLOW_AT := 2


## The commands for the next tick: none while nothing has to change.
static func commands(simulation: Simulation) -> Array[SimCommand]:
	return _orders(simulation) + WarriorSkills.commands(simulation) + drinks(simulation)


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
	var group := _at_a_group(simulation, hero)
	if not group.is_empty() or hero.held_since != 0:
		return group
	# An attack goes on until the target is dead, so that the robot does not change its mind.
	if hero.order == SimActor.Order.ATTACK:
		return []
	var enemy := _nearest_seen(simulation, hero)
	if enemy != null:
		return [SimCommand.attack(HERO, enemy.id)]
	if hero.order == SimActor.Order.MOVE:
		return []
	return [SimCommand.move(HERO, simulation.exit_point)]


## The blow or else the charged attack, when one is ready and would hit a group.
static func _at_a_group(simulation: Simulation, hero: SimActor) -> Array[SimCommand]:
	if hero.held_since != 0:
		return _lets_go(simulation, hero)
	if _strikes_all_around(simulation, hero):
		return [SimCommand.blow(HERO)]
	if _breaks_a_line(simulation, hero):
		return [SimCommand.heavy(HERO)]
	var skill := _skill(simulation, hero)
	if skill != null:
		return [skill]
	return []


## The spin when it is ready and would hit a group, or else the chain to bring one for it.
static func _skill(simulation: Simulation, hero: SimActor) -> SimCommand:
	var spin := SimCommand.use(HERO, "spin")
	if CommandRules.why_ignored(simulation, spin).is_empty():
		var used := (hero.stats.command("spin") as SpinSkill).attack
		var near := BlowRules.enemies_near(simulation, hero, hero.position, hero.reach(used))
		if near.size() >= BLOW_AT:
			return spin
	var chain := SimCommand.use(HERO, "chain")
	if CommandRules.why_ignored(simulation, chain).is_empty():
		var used := (hero.stats.command("chain") as ChainSkill).attack
		var at := ChainRules.end(simulation, hero, used, chain)
		if SpellRules.group(simulation, hero, at, used).size() >= BLOW_AT:
			return chain
	return null


## Lets the charged attack go once it is ready, toward the nearest enemy.
static func _lets_go(simulation: Simulation, hero: SimActor) -> Array[SimCommand]:
	if not HeavyRules.is_full(simulation, hero):
		return []
	return [SimCommand.let_go(HERO, Vector2.ZERO)]


## Whether the charged attack is ready and its line would hit at least two.
static func _breaks_a_line(simulation: Simulation, hero: SimActor) -> bool:
	if not CommandRules.why_ignored(simulation, SimCommand.heavy(HERO)).is_empty():
		return false
	var way := HeavyRules.aim(simulation, hero, Vector2.ZERO)
	return HeavyRules.reached(simulation, hero, way).size() >= BLOW_AT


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
