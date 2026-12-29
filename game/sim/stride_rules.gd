class_name StrideRules
extends RefCounted
## Attacking while walking (ADR 0058), for an actor whose attack has a `walk_percent`: its attack
## goes on by itself, the enemy it chose comes first, and a hit may take a short step.

## Meters of each part of a step, so that a wall or a body stops it.
const STEP_PART := 0.05


static func strides(walker: SimActor) -> bool:
	return walker.attack != null and walker.attack.walk_percent > 0


## Strikes if the cooldown is over: the chosen enemy while it can be hit, else the nearest one.
static func attack(simulation: Simulation, walker: SimActor) -> void:
	var last := walker.last_attack_tick
	var tick := simulation.tick_count
	if not strides(walker) or not AttackRules.is_cooldown_over(last, tick, walker.cooldown()):
		return
	if not simulation.is_on_beat():
		return
	var at := walker.position
	var reach := walker.reach(walker.attack)
	var foes := BlowRules.enemies_near(simulation, walker, at, reach)
	var target := simulation.actor(walker.chosen)
	if target == null or not foes.has(target):
		target = PowerUpRules.nearest(foes, at, [])
	if target != null:
		StrikeRules.strike(simulation, walker, target)


## Whether an attack order on this one only chooses it, so that the walk goes on.
static func only_chooses(simulation: Simulation, walker: SimActor, target: SimActor) -> bool:
	var walks := strides(walker) and walker.order == SimActor.Order.MOVE
	return walks and target != null and AttackRules.can_hit(simulation, walker, target)


## The share of its speed that it walks at now.
static func pace(simulation: Simulation, walker: SimActor) -> float:
	if walker.blow_strike != 0:
		return walker.stats.blow.walk_percent / 100.0
	if walker.held_since != 0:
		return walker.stats.heavy.walk_percent / 100.0
	if not strides(walker) or walker.last_attack_tick <= 0:
		return 1.0
	var since := simulation.tick_count - walker.last_attack_tick
	return walker.attack.walk_percent / 100.0 if since <= walker.attack.walk_ticks else 1.0


## The short step of a hit toward its target. Walls and bodies stop it. It does not end in a
## warning, unless the walker is on its way to that side anyway.
static func lunge(simulation: Simulation, walker: SimActor, target: SimActor) -> void:
	if walker.attack.step <= 0.0:
		return
	var way := ArrowRules.toward(walker.position, target.position)
	var end := _end_of_step(simulation, walker, way)
	var walks := walker.order == SimActor.Order.MOVE
	var wanted := walks and (walker.order_point - walker.position).dot(way) > 0.0
	if wanted or not WarningRules.is_warned(simulation, walker, end):
		walker.position = end


static func _end_of_step(simulation: Simulation, walker: SimActor, way: Vector2) -> Vector2:
	var at := walker.position
	for part in roundi(walker.attack.step / STEP_PART):
		var next := Walking.slid(simulation, at, at + way * STEP_PART)
		var blocked := BodyRules.in_the_way(simulation, walker, next) != null
		if blocked or not walker.is_in_room(next):
			break
		at = next
	return at
