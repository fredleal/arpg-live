class_name ChargerRules
extends RefCounted
## What a charger does once it has aimed (ADR 0039): it runs down its lane, hits whoever is in the
## way once, except its own side, and is stunned when a wall ends the run. It closes in and aims as
## a chaser does.

## Halvings that find where a wall cuts a lane, far below a millimeter.
const SEARCH_STEPS := 24


## Whether it runs or is stunned, and so does nothing else.
static func busy(actor: SimActor) -> bool:
	return actor.charge != null and actor.charge.phase != Charge.Phase.AIM


## Whether it aims or runs: its lane was checked from where it stands, so nothing moves it.
static func keeps_its_lane(actor: SimActor) -> bool:
	return runs(actor) or (actor.charge != null and actor.charge.phase == Charge.Phase.AIM)


static func runs(actor: SimActor) -> bool:
	return actor.charge != null and actor.charge.phase == Charge.Phase.RUN


## Meters from the middle of the lane of `charger` within which it hits `target`.
static func half_width(charger: SimActor, target: SimActor) -> float:
	var radii := charger.stats.body_radius + target.stats.body_radius
	return maxf(radii, ArrowRules.HIT_RADIUS)


## The lane is set when the preparation begins, and does not follow the target.
static func aim(simulation: Simulation, charger: SimActor) -> void:
	var charge := Charge.new()
	var full := charger.position + charger.aim * charger.attack.reach
	charge.end = _lane_end(simulation, charger, full)
	charge.walled = charge.end != full
	charger.charge = charge


## One tick of a run or of a stun.
static func act(simulation: Simulation, charger: SimActor) -> void:
	if charger.charge.phase == Charge.Phase.RUN:
		_run(simulation, charger)
	elif simulation.tick_count >= charger.charge.stun_until:
		charger.charge = null


static func _run(simulation: Simulation, charger: SimActor) -> void:
	var from := charger.position
	var step := charger.attack.charge_speed / Simulation.TICKS_PER_SECOND
	var arrives := from.distance_to(charger.charge.end) <= step + Simulation.ARRIVAL_TOLERANCE
	var next := charger.charge.end if arrives else from.move_toward(charger.charge.end, step)
	# Rounding must not put it a hair inside a wall.
	charger.position = simulation.inside_bounds(next)
	_strike_along(simulation, charger, from)
	if arrives:
		_stop(simulation, charger)


## Hits those that this step comes to, with no wall between.
static func _strike_along(simulation: Simulation, charger: SimActor, from: Vector2) -> void:
	var way := from.direction_to(charger.position)
	for each: SimActor in simulation.targets_of(charger.id):
		var allied := AttackRules.same_side(charger, each)
		if allied or each.id in charger.charge.struck or each.is_dashing(simulation.tick_count):
			continue
		var at := from + way * ArrowRules.along(from, charger.position, each.position)
		if each.position.distance_to(at) > half_width(charger, each):
			continue
		if simulation.sees(at, each.position):
			charger.charge.struck.append(each.id)
			StrikeRules.damage(simulation, charger, each, charger.attack)


## The end of a run: the cooldown counts from here, and it does not stay inside a body.
static func _stop(simulation: Simulation, charger: SimActor) -> void:
	charger.last_attack_tick = simulation.tick_count
	if charger.charge.walled:
		charger.charge.phase = Charge.Phase.STUN
		charger.charge.stun_until = simulation.tick_count + charger.attack.stun_ticks
		simulation.events.append(SimEvent.new(SimEvent.Kind.STUN, charger.id))
	else:
		charger.charge = null
	charger.position = PlaceRules.place(simulation, charger, charger.position)


## The full lane, or as much of it as is on the floor, and in the room of the charger.
static func _lane_end(simulation: Simulation, charger: SimActor, full: Vector2) -> Vector2:
	if _is_open(simulation, charger, full):
		return full
	var clear := 0.0
	var blocked := 1.0
	for halving in SEARCH_STEPS:
		var middle := (clear + blocked) / 2.0
		if _is_open(simulation, charger, charger.position.lerp(full, middle)):
			clear = middle
		else:
			blocked = middle
	return charger.position.lerp(full, clear)


static func _is_open(simulation: Simulation, charger: SimActor, to: Vector2) -> bool:
	if not charger.is_in_room(to):
		return false
	return simulation.inside_bounds(to) == to and simulation.sees(charger.position, to)
