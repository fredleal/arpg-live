class_name BodyCheck
## For `FightCheck`: bodies do not overlap.


## The first actor that got too close to another, or 0. Bodies may stay too close where they could
## not be placed apart, but never get closer. `before` has where everyone was after the tick before.
static func overlapping(simulation: Simulation, before: Dictionary[int, Vector2]) -> int:
	var actors := simulation.actors()
	for first in actors:
		for second in actors:
			if first.id >= second.id or first.health.is_dead() or second.health.is_dead():
				continue
			if first.stats.body_radius <= 0.0 or second.stats.body_radius <= 0.0:
				continue
			var apart := first.stats.body_radius + second.stats.body_radius - BodyRules.OVERLAP
			var now := first.position.distance_to(second.position)
			var then := before[first.id].distance_to(before[second.id])
			if now < minf(apart, then) - Simulation.ARRIVAL_TOLERANCE:
				return first.id
	return 0
