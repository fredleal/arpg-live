class_name BlowRules
extends RefCounted
## A blow all around (ADR 0038): the actor stands while it prepares it, and then every enemy in
## reach that no wall hides is hit once, in the order of the actors.


## An attack that was being prepared is given up. The order stays, and goes on after the blow.
static func begin(simulation: Simulation, striker: SimActor) -> void:
	striker.preparing = 0
	striker.blow_strike = simulation.tick_count + striker.stats.blow.prepare_ticks


## One tick of a blow being prepared. The cooldown counts from when it lands.
static func finish(simulation: Simulation, striker: SimActor) -> void:
	var tick := simulation.tick_count
	if tick < striker.blow_strike:
		return
	striker.blow_strike = 0
	striker.blow_ready = tick + striker.cooldown_of(striker.stats.blow)
	simulation.events.append(SimEvent.new(SimEvent.Kind.BLOW, striker.id))
	for target: SimActor in reached(simulation, striker):
		if not target.is_dashing(tick):
			StrikeRules.damage(simulation, striker.id, target, striker.stats.blow)


## The enemies a blow would hit from where the striker stands.
static func reached(simulation: Simulation, striker: SimActor) -> Array[SimActor]:
	var reach := striker.reach(striker.stats.blow)
	var found: Array[SimActor] = []
	for each: SimActor in simulation.targets_of(striker.id):
		if AttackRules.same_side(striker, each):
			continue
		if not AttackRules.is_in_reach(striker.position, each.position, reach):
			continue
		if simulation.sees(striker.position, each.position):
			found.append(each)
	return found
