class_name BossRules
extends RefCounted
## What a boss does: it slams what is near, shoots arrows all around, and goes home when its prey
## leaves its room.


## A slam when the prey is near, and arrows when it is far or the last attack was a slam. While
## neither is ready it walks as for the slam.
static func decide(simulation: Simulation, boss: SimActor, prey: SimActor) -> void:
	boss.attack = boss.stats.volley
	if not _takes_volley(simulation, boss, prey):
		boss.attack = boss.stats.attack
	ChaserRules.decide(boss, prey)


## Whether the actor hunts from a room that its living prey is not in.
static func is_left(simulation: Simulation, hunter: SimActor) -> bool:
	if hunter.prey == 0 or not hunter.room.has_area():
		return false
	var prey := simulation.actor(hunter.prey)
	return not prey.health.is_dead() and not _is_in_room(hunter, prey.position)


## The guard of the exit while it fights the hero: it lives and the hero is in its room. Or null.
static func fighting_guard(simulation: Simulation, hero_id: int) -> SimActor:
	if not Outcome.is_shut(simulation):
		return null
	var guard := simulation.actor(simulation.exit_guard)
	var at := simulation.actor(hero_id).position
	return guard if _is_in_room(guard, at) else null


static func _is_in_room(hunter: SimActor, at: Vector2) -> bool:
	return hunter.room.grow(Simulation.ARRIVAL_TOLERANCE).has_point(at)


## Back to where it started, unhurt. An attack it was preparing is given up.
static func go_home(boss: SimActor) -> void:
	boss.health.restore()
	boss.preparing = 0
	boss.charge = null
	boss.prepared = null
	boss.attack = boss.stats.attack
	boss.memory = SimActor.Memory.NONE
	boss.order = SimActor.Order.NONE if boss.position == boss.home else SimActor.Order.MOVE
	boss.order_point = boss.home


## Whether the volley is ready, would reach, and is the better one now.
static func _takes_volley(simulation: Simulation, boss: SimActor, prey: SimActor) -> bool:
	var tick := simulation.tick_count
	if not AttackRules.is_cooldown_over(boss.last_attack_tick, tick, boss.cooldown()):
		return false
	if not AttackRules.can_hit(simulation, boss, prey):
		return false
	var near := AttackRules.is_in_reach(boss.position, prey.position, boss.stats.attack.reach)
	return not near or boss.prepared == boss.stats.attack
