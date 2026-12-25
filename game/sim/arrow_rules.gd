class_name ArrowRules
extends RefCounted
## Pure rules of arrows: how one leaves, flies straight and what stops it (ADR 0028).

## Meters from the line of an arrow within which it hits an actor.
const HIT_RADIUS := 0.4


## Aimed at where the target is now, as far as the reach of the attack.
static func launch(simulation: Simulation, archer: SimActor, target: SimActor) -> void:
	var way := archer.position.direction_to(target.position)
	# On top of each other there is no direction, and any one hits.
	if way == Vector2.ZERO:
		way = Vector2.RIGHT
	var end := archer.position + way * archer.stats.attack.reach
	simulation.arrows.append(Arrow.new(archer.id, archer.position, end))


## One tick of every arrow, in the order they were shot.
static func fly(simulation: Simulation) -> void:
	# Most ticks have no arrow, and this runs in every one.
	if simulation.arrows.is_empty():
		return
	var still: Array[Arrow] = []
	for arrow: Arrow in simulation.arrows:
		if _advance(simulation, arrow):
			still.append(arrow)
	simulation.arrows = still


## Whether the arrow is still in the air after this tick.
static func _advance(simulation: Simulation, arrow: Arrow) -> bool:
	var attack := simulation.actor(arrow.shooter).stats.attack
	var step := attack.arrow_speed / Simulation.TICKS_PER_SECOND
	var next := arrow.position.move_toward(arrow.end, step)
	var struck := _first_in_way(simulation, arrow, next)
	if struck != null:
		StrikeRules.damage(simulation, arrow.shooter, struck)
		return false
	var walled := not simulation.sees(arrow.position, next)
	var outside := next != next.clamp(simulation.bounds.position, simulation.bounds.end)
	arrow.position = next
	return not walled and not outside and next != arrow.end


## The first actor that this step of the arrow touches, with no wall between, or null.
static func _first_in_way(simulation: Simulation, arrow: Arrow, next: Vector2) -> SimActor:
	var first: SimActor = null
	var nearest := INF
	var way := arrow.position.direction_to(next)
	var length := arrow.position.distance_to(next)
	for each: SimActor in simulation.targets_of(arrow.shooter):
		if _same_side(simulation.actor(arrow.shooter), each):
			continue
		var along := clampf((each.position - arrow.position).dot(way), 0.0, length)
		var passes := each.position.distance_to(arrow.position + way * along)
		if passes <= HIT_RADIUS and along < nearest:
			if simulation.sees(arrow.position, each.position):
				first = each
				nearest = along
	return first


## Hunters of the same prey do not hurt each other.
static func _same_side(archer: SimActor, other: SimActor) -> bool:
	return archer.prey != 0 and archer.prey == other.prey
