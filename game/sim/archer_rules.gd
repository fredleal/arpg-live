class_name ArcherRules
extends RefCounted
## What an archer does while it notices its prey: it steps back when the prey is closer than
## `keep_distance`, and otherwise attacks it as a chaser does, which shoots once in reach.


static func decide(simulation: Simulation, archer: SimActor, prey: SimActor) -> void:
	if not steps_back(simulation, archer, prey):
		ChaserRules.decide(archer, prey)


## Orders the step away from a prey that is too close. False when there is none to take.
static func steps_back(simulation: Simulation, archer: SimActor, prey: SimActor) -> bool:
	var distance := archer.position.distance_to(prey.position)
	if distance < archer.stats.keep_distance:
		var step := archer.speed() / Simulation.TICKS_PER_SECOND
		var away := prey.position.direction_to(archer.position)
		var back := Walking.slid(simulation, archer.position, archer.position + away * step)
		# Cornered by walls or a body, or nearly: it would hardly get farther, so it stays.
		var gains := back.distance_to(prey.position) - distance > step * 0.5
		if gains and BodyRules.in_the_way(simulation, archer, back) == null:
			archer.order = SimActor.Order.MOVE
			archer.order_point = back
			return true
	return false
