class_name PrepareRules
extends RefCounted
## An attack that is prepared first (ADR 0024): how it begins, and how it ends.


static func begin(simulation: Simulation, attacker: SimActor, target: SimActor) -> void:
	attacker.preparing = target.id
	attacker.prepared = attacker.attack
	attacker.aim = attacker.position.direction_to(target.position)
	# On top of each other there is no direction, and any one will do.
	if attacker.aim == Vector2.ZERO:
		attacker.aim = Vector2.RIGHT
	attacker.strike_tick = simulation.tick_count + attacker.attack.prepare_ticks
	simulation.events.append(SimEvent.new(SimEvent.Kind.PREPARE, attacker.id, target.id))


## The attacker stands until the strike tick. A target out of reach or behind a wall is missed,
## except by arrows all around, which leave anyway.
static func finish(simulation: Simulation, attacker: SimActor) -> void:
	if simulation.tick_count < attacker.strike_tick:
		return
	var target := simulation.actor(attacker.preparing)
	attacker.preparing = 0
	# The cooldown counts from here, hit or miss.
	attacker.last_attack_tick = simulation.tick_count
	var all_around := attacker.attack.directions > 1
	if all_around or AttackRules.can_hit(simulation, attacker, target):
		StrikeRules.strike(simulation, attacker, target)
