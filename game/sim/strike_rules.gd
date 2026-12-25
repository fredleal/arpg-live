class_name StrikeRules
extends RefCounted
## What an attack does once it is allowed: it hits at once, shoots an arrow or
## heals, and how damage lands.


static func strike(simulation: Simulation, attacker: SimActor, target: SimActor) -> void:
	attacker.last_attack_tick = simulation.tick_count
	if attacker.attack.healing > 0:
		HealerRules.heal(simulation, attacker, target)
	elif attacker.attack.arrow_speed > 0.0:
		ArrowRules.launch(simulation, attacker, target)
	elif not target.is_dashing(simulation.tick_count):
		damage(simulation, attacker.id, target, attacker.attack)


## The damage of `used`, an attack of `attacker_id`, lands on `target`, which may die of it.
static func damage(
	simulation: Simulation, attacker_id: int, target: SimActor, used: AttackStats
) -> void:
	var attacker := simulation.actor(attacker_id)
	var amount := 0 if target.invincible else target.taken(attacker.damage(used))
	target.health.apply_damage(amount)
	simulation.events.append(SimEvent.new(SimEvent.Kind.HIT, attacker_id, target.id, amount))
	if target.health.is_dead():
		simulation.die(target)
