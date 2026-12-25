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
## For each actor that prepared an attack or a heal: the tick it is due, at whom, and the tick it
## began.
var _due: Dictionary[int, Vector3i] = {}


## `simulation` has its actors and has not advanced.
func _init(simulation: Simulation) -> void:
	_simulation = simulation
	_remember()


## The first broken rule, as `actor` and `rule`, or an empty dictionary.
func after_tick() -> Dictionary:
	var dead_before := _dead.duplicate()
	var failure := _check_events()
	for each: SimActor in _simulation.actors():
		if failure.is_empty():
			failure = _check_actor(each, dead_before.has(each.id))
	if failure.is_empty():
		failure = _check_bodies()
	_remember()
	return failure


func _remember() -> void:
	for each: SimActor in _simulation.actors():
		_positions[each.id] = each.position


func _check_events() -> Dictionary:
	_killers = {}
	_swapped = {}
	var killer := 0
	for event: SimEvent in _simulation.events:
		if event.kind == SimEvent.Kind.DEATH:
			if _dead.has(event.actor):
				return _broken(event.actor, "death reported once")
			_dead[event.actor] = true
			_killers[event.actor] = killer
			continue
		if event.kind == SimEvent.Kind.PREPARE:
			var now := _simulation.tick_count
			_due[event.actor] = Vector3i(now + _wait_of(event), event.target, now)
			continue
		if event.kind == SimEvent.Kind.SWAP:
			_trade(event.actor, event.target)
			continue
		var heals := event.kind == SimEvent.Kind.HEAL
		if not heals:
			killer = event.actor
		var rule := _broken_by_heal(event) if heals else _broken_by_hit(event)
		if not rule.is_empty():
			return _broken(event.actor, rule)
	return {}


func _wait_of(preparation: SimEvent) -> int:
	var stats := _simulation.actor(preparation.actor).stats
	if HealCheck.is_for_friend(_simulation, preparation.actor, preparation.target):
		return stats.heal.prepare_ticks
	return stats.attack.prepare_ticks


func _broken_by_heal(heal: SimEvent) -> String:
	if _dead.has(heal.actor) or _dead.has(heal.target):
		return "the dead do not heal or get healed"
	var due: int = _due.get(heal.actor, Vector3i.ZERO).x
	return HealCheck.broken_by(_simulation, heal, due, _apart_when_acting(heal))


## Meters between the two: actors act in id order, so a target with a higher id had not moved yet. 0
## when a trade later in the tick moved one of them, which hides where they were.
func _apart_when_acting(event: SimEvent) -> float:
	if _swapped.has(event.actor) or _swapped.has(event.target):
		return 0.0
	var at := _positions[event.target]
	if event.target < event.actor:
		at = _simulation.actor(event.target).position
	return _simulation.actor(event.actor).position.distance_to(at)


func _broken_by_hit(hit: SimEvent) -> String:
	var attacker := _simulation.actor(hit.actor)
	# An arrow hits when it arrives, so reach and times say nothing, and its archer may have died.
	var arrow: bool = attacker.stats.attack.arrow_speed > 0.0
	if _dead.has(hit.target) or (not arrow and _dead.has(hit.actor)):
		return "the dead do not hit or get hit"
	if arrow:
		return ""
	var reach := attacker.stats.attack.reach + Simulation.ARRIVAL_TOLERANCE
	if _apart_when_acting(hit) > reach:
		return "hit within reach"
	var prepare := attacker.stats.attack.prepare_ticks
	if prepare > 0 and _due.get(hit.actor, Vector3i.ZERO).x != _simulation.tick_count:
		return "hit after preparing"
	# A prepared attack also waits its preparation after the cooldown.
	var wait := maxi(attacker.stats.attack.cooldown_ticks, 1) + prepare
	if _simulation.tick_count - _last_hits.get(hit.actor, -wait) < wait:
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


## Bodies may stay too close where they could not be placed apart, but never get closer.
func _check_bodies() -> Dictionary:
	var actors := _simulation.actors()
	for first in actors:
		for second in actors:
			if first.id >= second.id or first.health.is_dead() or second.health.is_dead():
				continue
			if first.stats.body_radius <= 0.0 or second.stats.body_radius <= 0.0:
				continue
			var apart := first.stats.body_radius + second.stats.body_radius - BodyRules.OVERLAP
			var now := first.position.distance_to(second.position)
			var before := _positions[first.id].distance_to(_positions[second.id])
			if now < minf(apart, before) - Simulation.ARRIVAL_TOLERANCE:
				return _broken(first.id, "bodies do not overlap")
	return {}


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
	# Killed by an actor that acts earlier in the same tick: it must not have moved either.
	var killed_first: bool = _killers.has(actor) and actor > _killers[actor]
	if was_dead or killed_first:
		return "the dead do not move"
	return "a preparing attacker does not move" if _is_preparing(actor) else ""


## From the tick after it began, as it may walk into reach in that one, until the tick its attack is
## due, unless the death of the target freed it before, or a healer lost its friend.
func _is_preparing(actor: int) -> bool:
	if not _due.has(actor):
		return false
	var due := _due[actor]
	var now := _simulation.tick_count
	if HealCheck.is_for_friend(_simulation, actor, due.y) and _simulation.actor(actor).preparing == 0:
		return false
	return now > due.z and now <= due.x and not _dead.has(due.y)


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
