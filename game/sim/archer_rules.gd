class_name ArcherRules
extends RefCounted
## What an archer does while it notices its prey: it steps back when the prey is closer than
## `keep_distance`, and otherwise attacks it as a chaser does, which shoots once in reach.


static func decide(simulation: Simulation, archer: SimActor, prey: SimActor) -> void:
	var distance := archer.position.distance_to(prey.position)
	if distance < archer.stats.keep_distance:
		var step := archer.stats.speed / Simulation.TICKS_PER_SECOND
		var away := prey.position.direction_to(archer.position)
		var back := _walked(simulation, archer.position, archer.position + away * step)
		# Cornered, or nearly: it would hardly get farther, so it shoots.
		if back.distance_to(prey.position) - distance > step * 0.5:
			archer.order = SimActor.Order.MOVE
			archer.order_point = back
			return
	ChaserRules.decide(archer, prey)


## Where a step ends: walls and the bounds stop it.
static func _walked(simulation: Simulation, from: Vector2, to: Vector2) -> Vector2:
	if simulation.floor_map == null:
		return simulation.inside_bounds(to)
	return simulation.floor_map.slide(from, to)
