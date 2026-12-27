class_name LightRules
extends RefCounted
## The burst of light (ADR 0057): with a companion that has one, a blow, spell or quick one of the
## hero that hits spends the whole shield on it.


## Whether the next hit of `striker` sets off a burst.
static func is_ready(simulation: Simulation, striker: SimActor) -> bool:
	var companion := simulation.companion
	if companion == null or striker.id != Outcome.HERO or striker.shield <= 0:
		return false
	return (companion.stats as CompanionStats).burst_reach > 0.0


## Call it after the attack on `targets`. A dashing one was not hit.
static func after(simulation: Simulation, striker: SimActor, targets: Array[SimActor]) -> void:
	if not is_ready(simulation, striker):
		return
	var tick := simulation.tick_count
	if targets.any(func(each: SimActor) -> bool: return not each.is_dashing(tick)):
		_burst(simulation, striker)


## The hero is healed, and the enemies around it are hurt, both by a share of the shield.
static func _burst(simulation: Simulation, hero: SimActor) -> void:
	var stats := simulation.companion.stats as CompanionStats
	var spent := hero.shield
	hero.shield = 0
	simulation.events.append(SimEvent.new(SimEvent.Kind.LIGHT, hero.id))
	var given := hero.health.heal(spent * stats.burst_heal_percent / 100)
	if given > 0:
		simulation.events.append(SimEvent.new(SimEvent.Kind.HEAL, hero.id, hero.id, given))
	var near := BlowRules.enemies_near(simulation, hero, hero.position, stats.burst_reach)
	for each: SimActor in near:
		if not each.is_dashing(simulation.tick_count):
			StrikeRules.hurt(simulation, hero.id, each, spent * stats.burst_damage_percent / 100)
