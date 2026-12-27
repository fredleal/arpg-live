class_name FightCheck
extends RefCounted
## The rules that no fight may break, checked after every tick. It remembers the tick before and
## does its own arithmetic, so that a mistake in the rules of the game does not hide itself.

var _simulation: Simulation
var _positions: Dictionary[int, Vector2] = {}
## Actors whose death was reported.
var _dead: Dictionary[int, bool] = {}
## Who killed whom in this tick.
var _killers: Dictionary[int, int] = {}
var _last_hits: Dictionary[int, int] = {}
## Actors that traded places in this tick.
var _swapped: Dictionary[int, bool] = {}
## For each actor that prepared an attack or a heal: the tick it is due, at whom, and after how
## many ticks.
var _due: Dictionary[int, Vector3i] = {}
var _attacks: FightAttacks
var _blows := BlowCheck.new()
var _charges: ChargeCheck


## `simulation` has its actors and has not advanced.
func _init(simulation: Simulation) -> void:
	_simulation = simulation
	_attacks = FightAttacks.new(simulation)
	_charges = ChargeCheck.new(simulation)
	_remember()


## The first broken rule, as `actor` and `rule`, or an empty dictionary.
func after_tick() -> Dictionary:
	var dead_before := _dead.duplicate()
	var failure := _check_events()
	GuardCheck.forget_given_up(_simulation, _due)
	for each: SimActor in _simulation.actors():
		if failure.is_empty():
			failure = _check_actor(each, dead_before.has(each.id))
	var close := BodyCheck.overlapping(_simulation, _positions, _charges)
	if failure.is_empty() and close != 0:
		failure = _broken(close, "bodies do not overlap")
	_remember()
	return failure if failure else GuardCheck.broken(_simulation)


func _remember() -> void:
	for each: SimActor in _simulation.actors():
		_positions[each.id] = each.position
	_attacks.remember()
	_charges.remember()


func _check_events() -> Dictionary:
	_killers = {}
	_swapped = {}
	_attacks.count_landed()
	var killer := 0
	for event: SimEvent in _simulation.events:
		if event.kind == SimEvent.Kind.DEATH:
			if _dead.has(event.actor):
				return _broken(event.actor, "death reported once")
			_dead[event.actor] = true
			_killers[event.actor] = killer
			continue
		if event.kind == SimEvent.Kind.PREPARE:
			var wait := _attacks.used(_simulation.actor(event.actor)).prepare_ticks
			_due[event.actor] = Vector3i(_simulation.tick_count + wait, event.target, wait)
			continue
		if event.kind == SimEvent.Kind.SWAP:
			_trade(event.actor, event.target)
			continue
		killer = event.actor if event.kind == SimEvent.Kind.HIT else killer
		var rule := _broken_by_act(event)
		if not rule.is_empty():
			return _broken(event.actor, rule)
	return {}


func _broken_by_act(event: SimEvent) -> String:
	if _blows.takes(_simulation, event):
		var gone := _dead.has(event.actor) or _dead.has(event.target)
		var rule := _blows.broken_by(_simulation, event, _positions)
		return "the dead do not hit or get hit" if gone else rule
	if event.kind == SimEvent.Kind.HIT:
		return _broken_by_hit(event)
	return _broken_by_heal(event) if event.kind == SimEvent.Kind.HEAL else ""


## A heal also keeps the rules of a blow: its reach, its preparation and its cooldown.
func _broken_by_heal(heal: SimEvent) -> String:
	if _dead.has(heal.actor) or _dead.has(heal.target):
		return "the dead do not heal or get healed"
	var rule := HealCheck.broken_by(_simulation, heal)
	return rule if rule else _broken_by_blow(heal, _simulation.actor(heal.actor))


func _broken_by_hit(hit: SimEvent) -> String:
	var attacker := _simulation.actor(hit.actor)
	var arrow := _attacks.is_arrow(attacker)
	if _dead.has(hit.target) or (not arrow and _dead.has(hit.actor)):
		return "the dead do not hit or get hit"
	if attacker.stats.attack.charge_speed > 0.0:
		var began: int = _due.get(hit.actor, Vector3i.ZERO).x
		return _charges.broken_by(hit, began, _positions[hit.actor], _aimed_at(hit))
	return "" if arrow else _broken_by_blow(hit, attacker)


## Actors act in id order: a target with a higher id had not moved yet.
func _aimed_at(hit: SimEvent) -> Vector2:
	if hit.target < hit.actor:
		return _simulation.actor(hit.target).position
	return _positions[hit.target]


func _broken_by_blow(hit: SimEvent, attacker: SimActor) -> String:
	var used := _attacks.used(attacker)
	var reach := FightAttacks.reach(attacker, used) + Simulation.ARRIVAL_TOLERANCE
	var moved: bool = _swapped.has(hit.actor) or _swapped.has(hit.target)  # By a later trade.
	if not moved and attacker.position.distance_to(_aimed_at(hit)) > reach:
		return "hit within reach"
	var prepare := used.prepare_ticks
	if prepare > 0 and _due.get(hit.actor, Vector3i.ZERO).x != _simulation.tick_count:
		return "hit after preparing"
	# A prepared attack also waits its preparation after the cooldown, which haste shortens.
	var wait := maxi(FightAttacks.cooldown(attacker, used), 1) + prepare
	var swung := used.arc_degrees > 0 and _attacks.is_first_on(hit)
	var same_swing: bool = swung and _last_hits.get(hit.actor) == _simulation.tick_count
	if not same_swing and _simulation.tick_count - _last_hits.get(hit.actor, -wait) < wait:
		return "hit after cooldown"
	_last_hits[hit.actor] = _simulation.tick_count
	return ""


## From here on, each one counts as having started where the other was.
func _trade(first: int, second: int) -> void:
	var from := _positions[first]
	_positions[first] = _positions[second]
	_positions[second] = from
	_swapped[first] = true
	_swapped[second] = true


func _check_actor(each: SimActor, was_dead: bool) -> Dictionary:
	if each.health.current < 0 or each.health.current > each.health.maximum:
		return _broken(each.id, "health in range")
	var room := _simulation.bounds.grow(Simulation.ARRIVAL_TOLERANCE)
	var at := each.position
	var low := at.x >= room.position.x and at.y >= room.position.y
	if not (at.is_finite() and low and at.x <= room.end.x and at.y <= room.end.y):
		return _broken(each.id, "position in room")
	if not _is_off_walls(at):
		return _broken(each.id, "nobody inside a wall")
	var rule := "" if at == _positions[each.id] else _broken_by_step(each.id, was_dead)
	if not rule.is_empty():
		return _broken(each.id, rule)
	if each.health.is_dead() != _dead.has(each.id):
		return _broken(each.id, "death reported once")
	return {}


## Why this actor was not allowed to move in this tick, or an empty text.
func _broken_by_step(actor: int, was_dead: bool) -> String:
	# Killed earlier in the same tick: it must not have moved either.
	var killed_first: bool = _killers.has(actor) and actor > _killers[actor]
	if was_dead or killed_first:
		return "the dead do not move"
	return "a preparing attacker does not move" if _is_preparing(actor) else ""


## From the tick after it began, as it may walk into reach in that one, until the tick its attack is
## due, unless its target died, a healer lost its friend, or a boss its prey before.
func _is_preparing(actor: int) -> bool:
	if not _due.has(actor):
		return false
	var due := _due[actor]
	var trapped := _simulation.actor(actor).snared_until > _simulation.tick_count
	if trapped or HealCheck.gave_up(_simulation, actor, due.y):
		return false
	var began := due.x - due.z
	var now := _simulation.tick_count
	return now > began and now <= due.x and not _dead.has(due.y)


## Looks at the tiles around the point itself, without the rules of `FloorMap`.
func _is_off_walls(at: Vector2) -> bool:
	var map := _simulation.floor_map
	if map == null:
		return true
	var local := at - Vector2(map.origin)
	var near := Simulation.ARRIVAL_TOLERANCE
	for y: int in [floori(local.y - near), floori(local.y + near)]:
		for x: int in [floori(local.x - near), floori(local.x + near)]:
			var inside := y >= 0 and y < map.rows.size() and x >= 0 and x < map.rows[y].length()
			if inside and map.rows[y][x] == FloorMap.FLOOR:
				return true
	return false


func _broken(actor: int, rule: String) -> Dictionary:
	return {"actor": actor, "rule": rule}
