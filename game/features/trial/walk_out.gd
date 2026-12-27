class_name WalkOut
extends RefCounted
## A hero of the prototype in the middle of a group of its enemies, on open floor: what a test and a
## test scene use to see that walking avoids their attacks.

const ENEMY: ActorStats = preload("res://features/trial/trial_enemy.tres")
const ARCHER: ActorStats = preload("res://features/trial/trial_archer.tres")
const BOUNDS := Rect2(-12, -12, 24, 24)
## Meters from the hero at which the group starts.
const AWAY := 4.0
## Of 5 enemies, one is an archer.
const ARCHER_EVERY := 5


## A new run on open floor with the hero in the middle of `size` enemies.
static func group(size: int) -> Simulation:
	var simulation := Simulation.new(1, BOUNDS)
	fill(simulation, size)
	return simulation


## Puts the hero in the middle of `simulation`, which has no actors yet, and `size` enemies in a
## circle around it, all hunting it.
static func fill(simulation: Simulation, size: int) -> void:
	simulation.close_attackers = TrialFloor.RULES.close_attackers
	var hero := simulation.add_actor(
		Trial._hero(ElementState.Element.NONE, Trial.SWORD), Vector2.ZERO
	)
	for index in size:
		var kind := ARCHER if index % ARCHER_EVERY == ARCHER_EVERY - 1 else ENEMY
		var eighth := index * ArrowRules.AROUND.size() / size
		var at := ArrowRules.AROUND[eighth] * (AWAY + index % 2)
		simulation.hunt(simulation.add_actor(TrialFloor._enemy(kind), at), hero)


## What a player does who stands and fights: an attack on the nearest enemy, and no other order.
static func standing(simulation: Simulation) -> Array[SimCommand]:
	var hero := simulation.actor(Outcome.HERO)
	if hero.order == SimActor.Order.ATTACK:
		return []
	var nearest: SimActor = null
	for each: SimActor in simulation.targets_of(hero.id):
		var near := hero.position.distance_squared_to(each.position)
		if nearest == null or near < hero.position.distance_squared_to(nearest.position):
			nearest = each
	var found: Array[SimCommand] = []
	if nearest != null:
		found.append(SimCommand.attack(hero.id, nearest.id))
	return found
