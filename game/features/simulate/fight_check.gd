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
	_remember()
	return failure


func _remember() -> void:
	for each: SimActor in _simulation.actors():
		_positions[each.id] = each.position


func _check_events() -> Dictionary:
	_killers = {}
	var killer := 0
	for event: SimEvent in _simulation.events:
		if event.kind == SimEvent.Kind.DEATH:
			if _dead.has(event.actor):
				return _broken(event.actor, "death reported once")
			_dead[event.actor] = true
			_killers[event.actor] = killer
			continue
		killer = event.actor
		var rule := _broken_by_hit(event)
		if not rule.is_empty():
			return _broken(event.actor, rule)
	return {}


func _broken_by_hit(hit: SimEvent) -> String:
	if _dead.has(hit.actor) or _dead.has(hit.target):
		return "the dead do not hit or get hit"
	var attacker := _simulation.actor(hit.actor)
	# Actors act in id order: a target with a higher id had not moved yet.
	var aimed_at := _positions[hit.target]
	if hit.target < hit.actor:
		aimed_at = _simulation.actor(hit.target).position
	var reach := attacker.stats.attack.reach + Simulation.ARRIVAL_TOLERANCE
	if attacker.position.distance_to(aimed_at) > reach:
		return "hit within reach"
	var wait := maxi(attacker.stats.attack.cooldown_ticks, 1)
	if _simulation.tick_count - _last_hits.get(hit.actor, -wait) < wait:
		return "hit after cooldown"
	_last_hits[hit.actor] = _simulation.tick_count
	return ""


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
	# Killed by an actor that acts earlier in the same tick: it must not have moved either.
	var killed_first: bool = _killers.has(each.id) and each.id > _killers[each.id]
	if (was_dead or killed_first) and at != _positions[each.id]:
		return _broken(each.id, "the dead do not move")
	if each.health.is_dead() != _dead.has(each.id):
		return _broken(each.id, "death reported once")
	return {}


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
