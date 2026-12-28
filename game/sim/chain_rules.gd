class_name ChainRules
extends RefCounted
## Where a chain goes and whom it pulls (ADR 0064). Walls stop the chain and every pull, which are
## straight lines, so that nobody comes into a wall or through one.

## Meters between the points of a line that are looked at for a wall.
const STEP := 0.1


static func throw(
	simulation: Simulation, user: SimActor, skill: ChainSkill, command: SimCommand
) -> void:
	var at := end(simulation, user, skill.attack, command)
	var event := SimEvent.new(SimEvent.Kind.CHAIN, user.id)
	event.at = at
	simulation.events.append(event)
	var way := ArrowRules.toward(user.position, at)
	var front := stopped(simulation, user.position, user.position + way * skill.pull_to)
	var caught := SpellRules.group(simulation, user, at, skill.attack)
	# The nearest comes first, so that the others gather behind it.
	caught.sort_custom(
		func(one: SimActor, other: SimActor) -> bool:
			var first := one.position.distance_squared_to(front)
			var second := other.position.distance_squared_to(front)
			return first < second or (first == second and one.id < other.id)
	)
	for each: SimActor in caught:
		_pull(simulation, user, each, front, skill)


## Where the chain ends: at its aim, or else at the middle of the best group, as far as it reaches.
static func end(
	simulation: Simulation, user: SimActor, used: AttackStats, command: SimCommand
) -> Vector2:
	var wanted := command.point if command.aimed else _middle(simulation, user, used)
	var way := (wanted - user.position).limit_length(user.reach(used))
	return stopped(simulation, user.position, user.position + way)


## The last point of the line from `from` toward `to` before a wall.
static func stopped(simulation: Simulation, from: Vector2, to: Vector2) -> Vector2:
	var goal := simulation.inside_bounds(to)
	var steps := ceili(from.distance_to(goal) / STEP)
	var at := from
	for step in range(1, steps + 1):
		var next := from.lerp(goal, float(step) / steps)
		if not simulation.sees(from, next):
			break
		# Sight may cut a corner of a wall by less than a millimeter, where nobody may stand.
		if simulation.floor_map == null or simulation.floor_map.is_floor(next):
			at = next
	return at


## The middle of the best group, or its best enemy when a wall or a wide spread is in the way.
## `why_ignored` has said that there is one.
static func _middle(simulation: Simulation, user: SimActor, used: AttackStats) -> Vector2:
	var best := SpellRules.best_point(simulation, user, used)
	var group := SpellRules.group(simulation, user, best, used)
	var sum := Vector2.ZERO
	for each: SimActor in group:
		sum += each.position
	var middle := sum / group.size()
	var fewer := SpellRules.group(simulation, user, middle, used).size() < group.size()
	return best if fewer or not simulation.sees(user.position, middle) else middle


## A pull ends what its target was preparing. A boss does not move.
static func _pull(
	simulation: Simulation, user: SimActor, target: SimActor, front: Vector2, skill: ChainSkill
) -> void:
	if QuickRules.is_held_fast(simulation, target):
		return
	var part := 1.0
	if target.stats.max_health > skill.heavy_health:
		part = skill.heavy_percent / 100.0
	var goal := stopped(simulation, target.position, target.position.lerp(front, part))
	var spot := PlaceRules.place(simulation, target, goal)
	# A free spot next to the goal can lie behind a wall.
	if simulation.sees(goal, spot):
		target.position = spot
		target.stay_in_room()
		yanked(simulation, user, target)


## Whoever was moved by force gives up its walk and what it was preparing.
static func yanked(simulation: Simulation, user: SimActor, target: SimActor) -> void:
	target.preparing = 0
	target.route.clear()
	var event := SimEvent.new(SimEvent.Kind.YANK, user.id, target.id)
	event.at = target.position
	simulation.events.append(event)
