class_name StrikeRules
extends RefCounted
## What an attack does once it is allowed: it hits at once, shoots an arrow or
## heals, and how damage lands.


static func strike(simulation: Simulation, attacker: SimActor, target: SimActor) -> void:
	attacker.last_attack_tick = simulation.tick_count
	use(simulation, attacker, target)
	PowerUpRules.second_strike(simulation, attacker, target)
	StrideRules.lunge(simulation, attacker, target)


## One use of the attack on one target, without its cooldown.
static func use(simulation: Simulation, attacker: SimActor, target: SimActor) -> void:
	if attacker.attack.healing > 0:
		HealerRules.heal(simulation, attacker, target)
	elif attacker.attack.arrow_speed > 0.0:
		ArrowRules.launch(simulation, attacker, target)
	elif attacker.attack.arc_degrees > 0:
		ArcRules.swing(simulation, attacker, target)
	else:
		land(simulation, attacker, target)


## A hit of the attack that needs no arrow: a dashing target is missed.
static func land(simulation: Simulation, attacker: SimActor, target: SimActor) -> void:
	if not target.is_dashing(simulation.tick_count):
		damage(simulation, attacker, target, attacker.attack)


## The damage of `used`, an attack of `attacker`, lands on `target`, which may die of it. It
## leaves the mark of its element, except a blow or a quick one, which finish (`ElementRules`).
static func damage(
	simulation: Simulation, attacker: SimActor, target: SimActor, used: AttackStats, extra := 0
) -> void:
	if not GuardRules.blocks(simulation, target, attacker.position):
		deal(simulation, attacker, target, used, extra)


## As `damage`, for a hit that no parry can stop any more.
static func deal(
	simulation: Simulation, attacker: SimActor, target: SimActor, used: AttackStats, extra := 0
) -> void:
	if used != attacker.stats.blow and used != attacker.stats.quick:
		var element := PowerUpRules.element_of(simulation, attacker, used.element)
		ElementRules.mark(simulation, target, element)
	var from := simulation.events.size()
	hurt(simulation, attacker.id, target, attacker.damage(used) + extra)
	simulation.events[from].used = used
	MarkRules.cut(simulation, attacker, target, used)
	SkillRules.refund(simulation, attacker, used)


## `amount` less the armor comes off the shield and then the health of `target`, on the account of
## `attacker_id`. The event tells what the health lost.
static func hurt(simulation: Simulation, attacker_id: int, target: SimActor, amount: int) -> void:
	var safe := target.invincible or BossRules.is_changing(target, simulation.tick_count)
	var taken := 0 if safe else target.taken(amount)
	var shielded := mini(target.shield, taken)
	target.shield -= shielded
	taken -= shielded
	target.health.apply_damage(taken)
	BossRules.change_at_half(simulation, target)
	simulation.events.append(SimEvent.new(SimEvent.Kind.HIT, attacker_id, target.id, taken))
	if target.health.is_dead():
		simulation.die(target)
