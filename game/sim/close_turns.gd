class_name CloseTurns
extends RefCounted
## Only `Simulation.close_attackers` enemies prepare a close attack against one prey at once. The
## turns go to the nearest that are ready, and the others wait on a ring around the prey, each on
## its own side of it. Nothing is drawn by chance, and nothing is remembered.

## Meters from the prey at which an enemy waits.
const RING := 2.6
## Meters around the prey within which the ready ones are ranked. Farther ones just come closer.
const NEAR := 6.0
## Eighths of a turn between the places of two actors with ids that follow each other.
const SPREAD := 3


## An attack that reaches only who is close, and is prepared first.
static func is_close(attack: AttackStats) -> bool:
	if attack == null or attack.prepare_ticks <= 0 or attack.healing > 0:
		return false
	return attack.arrow_speed <= 0.0 and attack.charge_speed <= 0.0


## Whether the hunter has no turn now. One with abilities never waits.
static func waits(simulation: Simulation, hunter: SimActor, prey: SimActor) -> bool:
	if simulation.close_attackers <= 0 or not hunter.stats.ways().is_empty():
		return false
	if not is_close(hunter.attack):
		return false
	if not _ready(simulation, hunter):
		return true
	var free := simulation.close_attackers - _preparing(simulation, prey)
	return free <= 0 or _rank(simulation, hunter, prey) >= free


## Orders the hunter to its place on the ring, an eighth of a turn at a time, so that it goes around
## the prey and not through it.
static func wait(simulation: Simulation, hunter: SimActor, prey: SimActor) -> void:
	var from := _eighth(hunter.position - prey.position)
	var turn := posmod(hunter.id * SPREAD - from, ArrowRules.AROUND.size())
	var next := from
	if turn != 0:
		next += 1 if turn <= ArrowRules.AROUND.size() / 2 else -1
	var way := ArrowRules.AROUND[posmod(next, ArrowRules.AROUND.size())]
	var spot := Walking.destination(simulation, hunter, prey.position + way * RING)
	var there := hunter.position.distance_to(spot) <= hunter.stats.body_radius
	hunter.order = SimActor.Order.NONE if there else SimActor.Order.MOVE
	hunter.order_point = spot


static func _ready(simulation: Simulation, hunter: SimActor) -> bool:
	var tick := simulation.tick_count
	return AttackRules.is_cooldown_over(hunter.last_attack_tick, tick, hunter.cooldown())


static func _preparing(simulation: Simulation, prey: SimActor) -> int:
	var count := 0
	for each: SimActor in simulation.near.living:
		if each.preparing == prey.id and is_close(each.attack):
			count += 1
	return count


## How many others that are ready for a turn come before the hunter.
static func _rank(simulation: Simulation, hunter: SimActor, prey: SimActor) -> int:
	var mine := hunter.position.distance_squared_to(prey.position)
	if mine > NEAR * NEAR:
		return 0
	var rank := 0
	for each: SimActor in simulation.near.around(prey.position, NEAR):
		var theirs := each.position.distance_squared_to(prey.position)
		if each == hunter or theirs > mine or (theirs == mine and each.id > hunter.id):
			continue
		if _wants_turn(simulation, each, prey):
			rank += 1
	return rank


static func _wants_turn(simulation: Simulation, each: SimActor, prey: SimActor) -> bool:
	if each.prey != prey.id or each.health.is_dead() or each.preparing != 0:
		return false
	if not each.stats.ways().is_empty() or not is_close(each.attack):
		return false
	# One that a reaction keeps from acting would hold its turn and never use it.
	if ElementRules.is_held(simulation, each) or ElementRules.is_blind(simulation, each):
		return false
	if simulation.tick_count < each.snared_until:
		return false
	return _ready(simulation, each) and simulation.sees(each.position, prey.position)


## The one of the eight ways that is nearest to `way`.
static func _eighth(way: Vector2) -> int:
	var found := 0
	for index in ArrowRules.AROUND.size():
		if way.dot(ArrowRules.AROUND[index]) > way.dot(ArrowRules.AROUND[found]):
			found = index
	return found
