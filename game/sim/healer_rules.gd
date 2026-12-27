class_name HealerRules
extends RefCounted
## What a healer does: it keeps away from its prey and heals the friend that lost the most health.
## Near friends that are not hurt it waits. Alone it attacks as an archer does or, without an
## attack, only keeps away.


static func decide(simulation: Simulation, healer: SimActor, prey: SimActor) -> void:
	if ArcherRules.steps_back(simulation, healer, prey) or tends(simulation, healer):
		return
	healer.attack = healer.stats.attack
	var alone := _neediest(simulation, healer, healer.stats.detection) == null
	if alone and healer.stats.has_attack():
		ChaserRules.decide(healer, prey)
	else:
		healer.order = SimActor.Order.NONE


## Orders the heal of a hurt friend, which first walks into reach of it. False when it notices none,
## or when the actor is no healer. A healer does this also while it does not notice its prey.
static func tends(simulation: Simulation, healer: SimActor) -> bool:
	if healer.stats.heal == null:
		return false
	var friend := _neediest(simulation, healer, healer.stats.heal.reach)
	if not _is_hurt(friend):
		friend = _neediest(simulation, healer, healer.stats.detection)
	if not _is_hurt(friend):
		return false
	healer.attack = healer.stats.heal
	healer.order = SimActor.Order.ATTACK
	healer.order_target = friend.id
	return true


## Another healer may have been faster: a heal that gives nothing did not happen.
static func heal(simulation: Simulation, healer: SimActor, friend: SimActor) -> void:
	var companion := healer.stats as CompanionStats
	var aside := 0
	if companion != null:
		var share := healer.attack.healing * companion.shield_percent / 100
		aside = clampi(companion.shield_limit - friend.shield, 0, share)
	var given := friend.health.heal(healer.attack.healing - aside)
	if companion != null:
		var spilled := healer.attack.healing - given
		friend.shield = mini(friend.shield + spilled, companion.shield_limit)
	if given > 0:
		simulation.events.append(SimEvent.new(SimEvent.Kind.HEAL, healer.id, friend.id, given))


static func _is_hurt(friend: SimActor) -> bool:
	return friend != null and friend.health.current < friend.health.maximum


## Of the friends that it sees within `meters`, the one that lost the most health, which may be
## none, or null without a friend there. The first one added wins a tie.
static func _neediest(simulation: Simulation, healer: SimActor, meters: float) -> SimActor:
	var found: SimActor = null
	var most := -1
	for each: SimActor in simulation.near.living:
		var lost := each.health.maximum - each.health.current
		var other := each != healer and not each.health.is_dead()
		if not other or lost <= most or not AttackRules.same_side(healer, each):
			continue
		# The line of sight last: it is the costly part.
		var near := AttackRules.is_in_reach(healer.position, each.position, meters)
		if near and simulation.sees(healer.position, each.position):
			found = each
			most = lost
	return found
