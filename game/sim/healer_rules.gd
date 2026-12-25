class_name HealerRules
extends RefCounted
## What a healer does: it keeps away from its prey and heals the friend that lost the most health.
## With nobody to heal it attacks as an archer does or, without an attack, only keeps away.


static func decide(simulation: Simulation, healer: SimActor, prey: SimActor) -> void:
	if ArcherRules.steps_back(simulation, healer, prey) or tends(simulation, healer):
		return
	healer.attack = healer.stats.attack
	if healer.stats.has_attack():
		ChaserRules.decide(healer, prey)
	else:
		healer.order = SimActor.Order.NONE


## Orders the heal of a hurt friend, which first walks into reach of it. False when it notices none,
## or when the actor is no healer. A healer does this also while it does not notice its prey.
static func tends(simulation: Simulation, healer: SimActor) -> bool:
	if healer.stats.heal == null:
		return false
	var friend := _most_hurt(simulation, healer, healer.stats.heal.reach)
	if friend == null:
		friend = _most_hurt(simulation, healer, healer.stats.detection)
	if friend == null:
		return false
	healer.attack = healer.stats.heal
	healer.order = SimActor.Order.ATTACK
	healer.order_target = friend.id
	return true


static func heal(simulation: Simulation, healer: SimActor, friend: SimActor) -> void:
	var given := friend.health.heal(healer.attack.healing)
	simulation.events.append(SimEvent.new(SimEvent.Kind.HEAL, healer.id, friend.id, given))


## Of the friends that it sees within `meters`, the one that lost the most health, or null when
## none is hurt. The first one added wins a tie.
static func _most_hurt(simulation: Simulation, healer: SimActor, meters: float) -> SimActor:
	var found: SimActor = null
	var most := 0
	for each: SimActor in simulation.targets_of(healer.id):
		var lost := each.health.maximum - each.health.current
		if lost <= most or not AttackRules.same_side(healer, each):
			continue
		# The line of sight last: it is the costly part.
		var near := AttackRules.is_in_reach(healer.position, each.position, meters)
		if near and simulation.sees(healer.position, each.position):
			found = each
			most = lost
	return found
