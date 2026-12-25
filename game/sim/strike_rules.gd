class_name StrikeRules
extends RefCounted
## What an attack does once it is allowed: it hits at once or shoots an arrow, and how damage lands.


static func strike(simulation: Simulation, attacker: SimActor, target: SimActor) -> void:
	attacker.last_attack_tick = simulation.tick_count
	if attacker.stats.attack.arrow_speed > 0.0:
		ArrowRules.launch(simulation, attacker, target)
	else:
		damage(simulation, attacker.id, target)


## The damage of the attack of `attacker_id` lands on `target`, which may die of it.
static func damage(simulation: Simulation, attacker_id: int, target: SimActor) -> void:
	var attack := simulation.actor(attacker_id).stats.attack
	var amount := 0 if target.invincible else attack.damage
	target.health.apply_damage(amount)
	simulation.events.append(SimEvent.new(SimEvent.Kind.HIT, attacker_id, target.id, amount))
	if target.health.is_dead():
		simulation.die(target)
