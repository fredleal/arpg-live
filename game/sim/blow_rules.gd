class_name BlowRules
extends RefCounted
## A blow all around (ADR 0041): the actor stands while it prepares it, and then every enemy in
## reach that no wall hides is hit once, in the order of the actors.


## An attack that was being prepared is given up. The order stays, and goes on after the blow.
static func begin(simulation: Simulation, striker: SimActor, command: SimCommand) -> void:
	if SpellRules.is_spell(striker.stats.blow):
		striker.blow_at = SpellRules.aim(simulation, striker, command)
	striker.preparing = 0
	striker.blow_strike = simulation.tick_count + striker.stats.blow.prepare_ticks


## As `finish`, with the walk of a blow that has a walking pace.
static func walk_and_finish(simulation: Simulation, striker: SimActor) -> void:
	if striker.stats.blow.walk_percent > 0 and striker.order == SimActor.Order.MOVE:
		Walking.follow(simulation, striker)
		striker.stay_in_room()
	finish(simulation, striker)


## One tick of a blow being prepared. The cooldown counts from when it lands.
static func finish(simulation: Simulation, striker: SimActor) -> void:
	var tick := simulation.tick_count
	if tick < striker.blow_strike:
		return
	striker.blow_strike = 0
	striker.blow_ready = tick + striker.cooldown_of(striker.stats.blow)
	simulation.events.append(SimEvent.new(SimEvent.Kind.BLOW, striker.id))
	_strike(simulation, striker)


## The enemies a blow would hit from where the striker stands, or a spell where it is aimed.
static func reached(simulation: Simulation, striker: SimActor) -> Array[SimActor]:
	if SpellRules.is_spell(striker.stats.blow):
		return SpellRules.group(simulation, striker, striker.blow_at, striker.stats.blow)
	var reach := striker.reach(striker.stats.blow)
	return enemies_near(simulation, striker, striker.position, reach)


## The enemies of `striker` within `reach` of `at` that no wall hides from there.
static func enemies_near(
	simulation: Simulation, striker: SimActor, at: Vector2, reach: float
) -> Array[SimActor]:
	var found: Array[SimActor] = []
	for each: SimActor in simulation.targets_of(striker.id):
		if AttackRules.same_side(striker, each):
			continue
		if not AttackRules.is_in_reach(at, each.position, reach):
			continue
		if simulation.sees(at, each.position):
			found.append(each)
	return found


## The shield is extra damage on each of them, and is spent when there is one. With a burst of
## light it is spent on that instead.
static func _strike(simulation: Simulation, striker: SimActor) -> void:
	var targets := reached(simulation, striker)
	var extra := 0 if LightRules.is_ready(simulation, striker) else striker.shield
	finish_on(simulation, striker, striker.stats.blow, targets, extra)
	LightRules.after(simulation, striker, targets)


## Hits the targets with a finisher. All are hit first, and then the reactions go off, so that no
## one is hit after it died of one. A dashing target is missed.
static func finish_on(
	simulation: Simulation,
	striker: SimActor,
	used: AttackStats,
	targets: Array[SimActor],
	shield := 0
) -> void:
	var reacting: Dictionary[SimActor, Reaction] = {}
	for target: SimActor in targets:
		if target.is_dashing(simulation.tick_count):
			continue
		var reaction := ElementRules.take_mark(simulation, target, used.element)
		if reaction != null:
			reacting[target] = reaction
		StrikeRules.damage(simulation, striker, target, used, shield)
		if shield > 0:
			striker.shield = 0
	for target: SimActor in reacting:
		ElementRules.set_off(simulation, striker, target, reacting[target])
	PowerUpRules.spread(simulation, striker, reacting)
