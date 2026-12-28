class_name QuickRules
extends RefCounted
## The second ability of a weapon (ADR 0056): a short cone or a thrust through a line that hits at
## once, on its own cooldown. It finishes marks as a blow does, leaves none and may push.

## Meters of each step of a push, so that a wall stops it.
const PUSH_STEP := 0.1


## `CommandRules` has said yes, so there is an enemy to aim at.
static func use(simulation: Simulation, striker: SimActor) -> void:
	var used := striker.stats.quick
	var way := aim(simulation, striker)
	striker.quick_ready = simulation.tick_count + striker.cooldown_of(used)
	var event := SimEvent.new(SimEvent.Kind.QUICK, striker.id)
	event.at = way
	simulation.events.append(event)
	var targets := reached(simulation, striker, way)
	BlowRules.finish_on(simulation, striker, used, targets)
	if used.push > 0.0:
		for target: SimActor in targets:
			push_away(simulation, striker, target, used.push)


## The direction of length 1 to the nearest enemy whose mark it can finish, or else to the nearest
## enemy in reach. `Vector2.ZERO` when there is none.
static func aim(simulation: Simulation, striker: SimActor) -> Vector2:
	var used := striker.stats.quick
	var from := striker.position
	var foes := BlowRules.enemies_near(simulation, striker, from, striker.reach(used))
	var marked := foes.filter(finishes.bind(simulation, used))
	var found := PowerUpRules.nearest(foes if marked.is_empty() else marked, from, [])
	return Vector2.ZERO if found == null else ArrowRules.toward(from, found.position)


## Whether a finisher of `used` sets off a reaction on the mark of `target`.
static func finishes(target: SimActor, simulation: Simulation, used: AttackStats) -> bool:
	return ElementRules.reaction_to(simulation, target, used.element) != null


## The enemies it hits toward `way`, which has length 1: those in the arc, or in the line.
static func reached(simulation: Simulation, striker: SimActor, way: Vector2) -> Array[SimActor]:
	var used := striker.stats.quick
	var reach := striker.reach(used)
	if used.arc_degrees > 0:
		return ArcRules.cone(simulation, striker, way, reach, used.arc_degrees)
	var near := BlowRules.enemies_near(simulation, striker, striker.position, reach)
	return near.filter(
		func(each: SimActor) -> bool:
			return in_line(each.position - striker.position, way, used.line_width)
	)


## Whether `offset` from the striker is ahead, in a line `width` meters across toward `way`.
static func in_line(offset: Vector2, way: Vector2, width: float) -> bool:
	return offset.dot(way) >= 0.0 and absf(offset.cross(way)) <= width / 2.0


## A boss stays where it is, and so does one that dashes, and a charger that aims or runs: its lane
## was checked for walls from where it stands.
static func is_held_fast(simulation: Simulation, target: SimActor) -> bool:
	var held := target.stats.volley != null or ChargerRules.keeps_its_lane(target)
	return held or target.is_dashing(simulation.tick_count)


## Straight away from the striker, unless it is held fast.
static func push_away(
	simulation: Simulation, striker: SimActor, target: SimActor, meters: float
) -> void:
	if target.health.is_dead() or is_held_fast(simulation, target):
		return
	var way := ArrowRules.toward(striker.position, target.position)
	force(simulation, target, way * PUSH_STEP, roundi(meters / PUSH_STEP))


## A move that is not its own, `count` times `step`: walls stop it, and it does not end on a body.
static func force(simulation: Simulation, target: SimActor, step: Vector2, count: int) -> void:
	var at := target.position
	for part in count:
		at = Walking.slid(simulation, at, at + step)
	target.position = PlaceRules.place(simulation, target, at)
	target.stay_in_room()
	target.route.clear()


## Pushes only the weak: those with no more full health than `used` can push.
static func push_weak(
	simulation: Simulation, striker: SimActor, target: SimActor, used: AttackStats
) -> void:
	if used.push > 0.0 and target.stats.max_health <= used.push_health:
		push_away(simulation, striker, target, used.push)
