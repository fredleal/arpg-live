class_name PrepareRules
extends RefCounted
## An attack that is prepared first (ADR 0024): how it begins, and how it ends.


static func begin(simulation: Simulation, attacker: SimActor, target: SimActor) -> void:
	attacker.preparing = target.id
	attacker.prepared = attacker.attack
	attacker.aim = ArrowRules.toward(attacker.position, target.position)
	attacker.strike_tick = simulation.tick_count + attacker.attack.prepare_ticks
	if attacker.attack.charge_speed > 0.0:
		ChargerRules.aim(simulation, attacker)
	simulation.events.append(SimEvent.new(SimEvent.Kind.PREPARE, attacker.id, target.id))


## Whether the actor does nothing else: it prepares, runs, is stunned or recovers.
static func holds(simulation: Simulation, actor: SimActor) -> bool:
	if actor.preparing != 0 or ChargerRules.busy(actor):
		return true
	return recovers(actor, simulation.tick_count)


## The attacker stands until the strike tick. A target out of reach or behind a wall is missed,
## except by arrows all around or with a locked aim, which leave. A heal needs its target all the
## time: it ends at once when the healer cannot get to it. A charger then runs, and goes on here
## until it is over.
static func finish(simulation: Simulation, attacker: SimActor) -> void:
	if ChargerRules.busy(attacker):
		ChargerRules.act(simulation, attacker)
		return
	# Recovering: it only stands.
	if attacker.preparing == 0:
		return
	var target := simulation.actor(attacker.preparing)
	var cut := attacker.attack.healing > 0 and not AttackRules.can_hit(simulation, attacker, target)
	if simulation.tick_count < attacker.strike_tick and not cut:
		return
	attacker.preparing = 0
	# The cooldown counts from here, hit or miss.
	attacker.last_attack_tick = simulation.tick_count
	if attacker.attack.charge_speed > 0.0:
		attacker.charge.phase = Charge.Phase.RUN
		return
	var leaves := attacker.attack.directions > 1 or attacker.attack.locks_aim
	if leaves or AttackRules.can_hit(simulation, attacker, target):
		StrikeRules.strike(simulation, attacker, target)


## Whether it still stands after its prepared attack.
static func recovers(actor: SimActor, tick: int) -> bool:
	var used := actor.attack
	if used == null or used.recover_ticks <= 0 or actor.prepared != used:
		return false
	return tick <= actor.last_attack_tick + used.recover_ticks
