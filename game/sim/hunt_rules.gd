class_name HuntRules
extends RefCounted
## When a hunter notices its prey, and the walk to where it last saw it when a wall gets in the way.
## What it does while it notices it is in the class of its kind.


static func decide(simulation: Simulation, hunter: SimActor) -> void:
	var prey := simulation.actor(hunter.prey)
	var acts := hunter.stats.has_attack()
	for ability: Ability in hunter.stats.abilities:
		acts = acts or ability.acts()
	var able := acts and not prey.health.is_dead()
	var near := AttackRules.is_in_reach(hunter.position, prey.position, hunter.stats.detection)
	# A line of sight is costly on a large floor, and only these two cases depend on it (ADR 0030).
	var looks := able and (near or hunter.memory == SimActor.Memory.SEES)
	var seen := looks and simulation.sees(hunter.position, prey.position)
	if seen and near and not AttackRules.allies(hunter, prey):
		_chase(simulation, hunter, prey)
	elif able and _tends(simulation, hunter):
		hunter.memory = SimActor.Memory.NONE
	elif able and _searches(hunter, seen):
		_search(simulation, hunter)
	else:
		hunter.memory = SimActor.Memory.NONE
		hunter.order = SimActor.Order.NONE


static func _chase(simulation: Simulation, hunter: SimActor, prey: SimActor) -> void:
	# Without abilities it fights: it keeps its distance, if it has one, and goes for its prey.
	if CloseTurns.waits(simulation, hunter, prey):
		CloseTurns.wait(simulation, hunter, prey)
	elif hunter.stats.abilities.is_empty():
		ArcherRules.decide(simulation, hunter, prey)
	else:
		hunter.stats.abilities[0].decide(simulation, hunter, prey)
	# Without walls sight is never lost, so there is nothing to remember.
	if simulation.floor_map != null:
		hunter.memory = SimActor.Memory.SEES
		hunter.seen_at = prey.position


static func _tends(simulation: Simulation, hunter: SimActor) -> bool:
	for ability: Ability in hunter.stats.abilities:
		if ability.tends(simulation, hunter):
			return true
	return false


## Whether it goes on to where it saw its prey. A search starts only when a wall hides the prey: one
## that only got too far away is given up.
static func _searches(hunter: SimActor, seen: bool) -> bool:
	if hunter.memory == SimActor.Memory.SEES:
		return not seen
	return hunter.memory == SimActor.Memory.SEEKS


static func _search(simulation: Simulation, hunter: SimActor) -> void:
	var there := Walking.destination(simulation, hunter, hunter.seen_at)
	var arrived := hunter.position == there
	hunter.memory = SimActor.Memory.NONE if arrived else SimActor.Memory.SEEKS
	hunter.order = SimActor.Order.NONE if arrived else SimActor.Order.MOVE
	hunter.order_point = there
