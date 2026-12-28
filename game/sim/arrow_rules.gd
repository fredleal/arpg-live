class_name ArrowRules
extends RefCounted
## Pure rules of arrows: how one leaves, flies straight and what stops it (ADR 0028).

## Meters from the line of an arrow within which it hits an actor.
const HIT_RADIUS := 0.4
## Half of the square root of 2.
const DIAGONAL := 0.7071067811865476
## Eight ways all around, as turns from the aim. Written out: the simulation uses no trigonometry.
const AROUND: Array[Vector2] = [
	Vector2(1, 0),
	Vector2(DIAGONAL, DIAGONAL),
	Vector2(0, 1),
	Vector2(-DIAGONAL, DIAGONAL),
	Vector2(-1, 0),
	Vector2(-DIAGONAL, -DIAGONAL),
	Vector2(0, -1),
	Vector2(DIAGONAL, -DIAGONAL),
]


## One arrow at where the target is now, or one in each direction of the attack, the first along
## the aim. Each flies as far as the reach of the attack.
static func launch(simulation: Simulation, archer: SimActor, target: SimActor) -> void:
	var count := archer.attack.directions
	var aimed := count <= 1 and not archer.attack.locks_aim
	var aim := toward(archer.position, target.position) if aimed else archer.aim
	for way: Vector2 in ways(aim, count):
		var end := archer.position + way * archer.reach(archer.attack)
		simulation.arrows.append(Arrow.new(archer.id, archer.attack, archer.position, end))


## One arrow of `used` in each direction of `ways`, from where the archer stands, as far as it
## reaches.
static func shoot(
	simulation: Simulation, archer: SimActor, used: AttackStats, directions: Array[Vector2]
) -> void:
	for way: Vector2 in directions:
		var end := archer.position + way * archer.reach(used)
		simulation.arrows.append(Arrow.new(archer.id, used, archer.position, end))


## `way` turned by `turn`, which holds the cosine and the sine of an angle: the simulation uses no
## trigonometry.
static func turned(way: Vector2, turn: Vector2) -> Vector2:
	return Vector2(way.x * turn.x - way.y * turn.y, way.x * turn.y + way.y * turn.x)


## The direction from one point to another. On top of each other there is none, and any one will do.
static func toward(from: Vector2, to: Vector2) -> Vector2:
	var way := from.direction_to(to)
	return Vector2.RIGHT if way == Vector2.ZERO else way


## The directions of an attack of `count` arrows around `aim`, evenly apart, `aim` first. 0 is 1.
static func ways(aim: Vector2, count: int) -> Array[Vector2]:
	var found: Array[Vector2] = []
	for index in maxi(count, 1):
		found.append(turned(aim, AROUND[index * AROUND.size() / maxi(count, 1)]))
	return found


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
	var step := arrow.attack.arrow_speed / Simulation.TICKS_PER_SECOND
	var next := arrow.position.move_toward(arrow.end, step)
	if _stops_at_someone(simulation, arrow, next):
		return false
	var walled := not simulation.sees(arrow.position, next)
	var outside := next != next.clamp(simulation.bounds.position, simulation.bounds.end)
	var flies := not walled and not outside and next != arrow.end
	# Behind a wall there is nothing to hit: it bursts on the near side.
	if arrow.attack.burst_radius > 0.0 and not flies:
		SpellRules.burst(simulation, arrow, arrow.position if walled or outside else next)
	arrow.position = next
	return flies


## Hits whoever this step touches, the nearest first, until one of them stops the arrow. True
## when one did. A parried one is stopped there: it hurts nobody and does not burst.
static func _stops_at_someone(simulation: Simulation, arrow: Arrow, next: Vector2) -> bool:
	var struck := _first_in_way(simulation, arrow, next)
	var back := arrow.position.direction_to(arrow.end)
	while struck != null:
		if GuardRules.blocks(simulation, struck, struck.position - back):
			return true
		if arrow.attack.burst_radius > 0.0:
			SpellRules.burst(simulation, arrow, struck.position)
			return true
		StrikeRules.deal(simulation, simulation.actor(arrow.shooter), struck, arrow.attack)
		if not _goes_through(arrow, struck):
			return true
		arrow.struck.append(struck.id)
		struck = _first_in_way(simulation, arrow, next)
	return false


static func _goes_through(arrow: Arrow, struck: SimActor) -> bool:
	var used := arrow.attack
	if used.pierce < 0:
		return true
	var weak := struck.stats.max_health <= used.pierce_health
	return weak and arrow.struck.size() < used.pierce


## The first actor that this step of the arrow touches, with no wall between, or null.
static func _first_in_way(simulation: Simulation, arrow: Arrow, next: Vector2) -> SimActor:
	var first: SimActor = null
	var nearest := INF
	var way := arrow.position.direction_to(next)
	for each: SimActor in simulation.targets_of(arrow.shooter):
		var allied := AttackRules.same_side(simulation.actor(arrow.shooter), each)
		if allied or each.id in arrow.struck or each.is_dashing(simulation.tick_count):
			continue
		var reached := along(arrow.position, next, each.position)
		var passes := each.position.distance_to(arrow.position + way * reached)
		if passes <= HIT_RADIUS and reached < nearest:
			if simulation.sees(arrow.position, each.position):
				first = each
				nearest = reached
	return first


## Meters from `from` to the point of the step to `to` that is closest to `point`.
static func along(from: Vector2, to: Vector2, point: Vector2) -> float:
	return clampf((point - from).dot(from.direction_to(to)), 0.0, from.distance_to(to))
