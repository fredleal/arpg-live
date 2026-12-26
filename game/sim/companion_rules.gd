class_name CompanionRules
extends RefCounted
## The companion of the hero (ADR 0050). It is not one of the actors, so nothing targets it, hits it
## or bumps into it. It follows the hero and attacks or heals by itself.

## The actor id of the companion in events. No actor has it.
const ID := 0


static func join(simulation: Simulation, stats: CompanionStats, at: Vector2) -> void:
	simulation.companion = SimActor.new(ID, stats, simulation.inside_bounds(at))
	if simulation.floor_map != null:
		simulation.routes().prepare(simulation.companion.position)


static func act(simulation: Simulation) -> void:
	var companion := simulation.companion
	var hero := simulation.actor(Outcome.HERO)
	if companion == null or hero == null or hero.health.is_dead():
		return
	_follow(simulation, companion, hero)
	var tick := simulation.tick_count
	if not AttackRules.is_cooldown_over(companion.last_attack_tick, tick, companion.cooldown()):
		return
	if companion.attack.healing > 0:
		_tend(simulation, companion, hero)
	else:
		_fight(simulation, companion, hero)


static func _follow(simulation: Simulation, companion: SimActor, hero: SimActor) -> void:
	var stats := companion.stats as CompanionStats
	var away := companion.position.distance_to(hero.position)
	var lost := away > stats.stay and _is_shut_out(simulation, companion, hero)
	if away > stats.leash or lost:
		companion.position = hero.position
		companion.route.clear()
	elif away > stats.stay:
		Walking.step(simulation, companion, hero.position)


## Whether no way leads to the hero, such as with a room that shut between them.
static func _is_shut_out(simulation: Simulation, companion: SimActor, hero: SimActor) -> bool:
	var map := simulation.floor_map
	if map == null:
		return false
	if not map.is_floor(companion.position):
		return true
	return simulation.routes().reachable(companion.position, hero.position) != hero.position


## Heals while the hero is hurt or has room for more shield.
static func _tend(simulation: Simulation, companion: SimActor, hero: SimActor) -> void:
	var limit := (companion.stats as CompanionStats).shield_limit
	var wanted := hero.health.current < hero.health.maximum or hero.shield < limit
	if wanted and AttackRules.can_hit(simulation, companion, hero):
		StrikeRules.strike(simulation, companion, hero)


static func _fight(simulation: Simulation, companion: SimActor, hero: SimActor) -> void:
	var reach := companion.reach(companion.attack)
	var foes := BlowRules.enemies_near(simulation, hero, companion.position, reach)
	if foes.is_empty():
		return
	if not (companion.stats as CompanionStats).hits_all:
		foes = _chosen(simulation, companion.position, foes)
	companion.last_attack_tick = simulation.tick_count
	for foe: SimActor in foes:
		_hit(simulation, companion, foe)


## The nearest one, and with the twin card the next nearest too. The first added wins a tie.
static func _chosen(
	simulation: Simulation, from: Vector2, foes: Array[SimActor]
) -> Array[SimActor]:
	var twin := PowerUpRules.card_of(simulation, PowerUp.Effect.TWIN) != null
	var chosen: Array[SimActor] = []
	while not foes.is_empty() and chosen.size() < (2 if twin else 1):
		var next := foes[0]
		for each: SimActor in foes:
			if from.distance_squared_to(each.position) < from.distance_squared_to(next.position):
				next = each
		foes.erase(next)
		chosen.append(next)
	return chosen


static func _hit(simulation: Simulation, companion: SimActor, foe: SimActor) -> void:
	if foe.is_dashing(simulation.tick_count):
		return
	var element := PowerUpRules.element_of(simulation, companion, companion.attack.element)
	ElementRules.mark(simulation, foe, element)
	StrikeRules.hurt(simulation, ID, foe, companion.damage(companion.attack))
