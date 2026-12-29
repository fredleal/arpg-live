class_name BossRules
extends RefCounted
## What a boss does: it slams what is near, shoots arrows all around, and goes home when its prey
## leaves its room. At half of its health it changes, and has one more attack from then on.

## Ticks that its prey may be out of its room before it gets its health back: five seconds.
const GRACE := 5 * Simulation.TICKS_PER_SECOND


## A slam when the prey is near, and arrows when it is far or the last attack was a slam. While
## neither is ready it walks as for the slam.
static func decide(simulation: Simulation, boss: SimActor, prey: SimActor) -> void:
	if not _takes_turned(simulation, boss, prey):
		boss.attack = boss.stats.volley
		if not _takes_volley(simulation, boss, prey):
			boss.attack = boss.stats.attack
	ChaserRules.decide(boss, prey)


## Once, when a hit leaves less than half of the health: what it prepared is given up, and for a
## while it neither acts nor can be hurt.
static func change_at_half(simulation: Simulation, boss: SimActor) -> void:
	var ability := boss.stats.volley_ability()
	var due := ability != null and ability.turn_ticks > 0 and boss.changed_until == 0
	if not due or boss.health.is_dead() or boss.health.current * 2 >= boss.health.maximum:
		return
	boss.changed_until = simulation.tick_count + ability.turn_ticks
	boss.preparing = 0
	boss.prepared = null


## Whether it is in the middle of that change.
static func is_changing(actor: SimActor, tick: int) -> bool:
	return tick < actor.changed_until


## Whether no hit hurts it now: in the middle of its change, or while its prey is out of its room,
## so that nobody wins by hitting it from there.
static func is_safe(simulation: Simulation, actor: SimActor) -> bool:
	return is_changing(actor, simulation.tick_count) or is_left(simulation, actor)


## The lines of `StateHash`: nothing before a change, so that other runs keep their hash.
static func hashed(simulation: Simulation) -> String:
	var lines := ""
	for each: SimActor in simulation.actors():
		if each.changed_until != 0:
			lines += "changed %d %d\n" % [each.id, each.changed_until]
		if each.left_at != 0:
			lines += "left %d %d\n" % [each.id, each.left_at]
	return lines


## Whether the actor hunts from a room that its living prey is not in.
static func is_left(simulation: Simulation, hunter: SimActor) -> bool:
	if hunter.prey == 0 or not hunter.room.has_area():
		return false
	var prey := simulation.actor(hunter.prey)
	return not prey.health.is_dead() and not hunter.is_in_room(prey.position)


## The guard of the exit while it fights the hero: it lives and the hero is in its room. Or null.
static func fighting_guard(simulation: Simulation, hero_id: int) -> SimActor:
	if not Outcome.is_shut(simulation):
		return null
	var guard := simulation.actor(simulation.exit_guard)
	var at := simulation.actor(hero_id).position
	return guard if guard.room.has_area() and guard.is_in_room(at) else null


## Whether the prey of `boss` left its room. Then it goes back to where it started and gives up the
## attack it was preparing. It is unhurt once `GRACE` is over, and keeps its wounds until then.
static func goes_home(simulation: Simulation, boss: SimActor) -> bool:
	if not is_left(simulation, boss):
		boss.left_at = 0
		return false
	if boss.left_at == 0 and boss.health.current < boss.health.maximum:
		boss.left_at = simulation.tick_count
	if boss.left_at == 0 or simulation.tick_count - boss.left_at >= GRACE:
		boss.health.restore()
		boss.changed_until = 0
	_go_home(boss)
	return true


static func _go_home(boss: SimActor) -> void:
	boss.preparing = 0
	boss.charge = null
	boss.elements = ElementState.new()
	boss.prepared = null
	boss.attack = boss.stats.attack
	boss.memory = SimActor.Memory.NONE
	boss.order = SimActor.Order.NONE if boss.position == boss.home else SimActor.Order.MOVE
	boss.order_point = boss.home


## Whether the attack of the second half is ready, would reach, and is due: it is every other one.
## Sets it as the attack in use then.
static func _takes_turned(simulation: Simulation, boss: SimActor, prey: SimActor) -> bool:
	var ability := boss.stats.volley_ability()
	var used: AttackStats = null if ability == null else ability.turned
	if used == null or boss.changed_until == 0 or boss.prepared == used:
		return false
	var before := boss.attack
	boss.attack = used
	var tick := simulation.tick_count
	var ready := AttackRules.is_cooldown_over(boss.last_attack_tick, tick, boss.cooldown())
	if ready and AttackRules.can_hit(simulation, boss, prey):
		return true
	boss.attack = before
	return false


## Whether the volley is ready, would reach, and is the better one now.
static func _takes_volley(simulation: Simulation, boss: SimActor, prey: SimActor) -> bool:
	var tick := simulation.tick_count
	if not AttackRules.is_cooldown_over(boss.last_attack_tick, tick, boss.cooldown()):
		return false
	if not AttackRules.can_hit(simulation, boss, prey):
		return false
	var near := AttackRules.is_in_reach(boss.position, prey.position, boss.stats.attack.reach)
	return not near or boss.prepared == boss.stats.attack
