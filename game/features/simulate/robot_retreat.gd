class_name RobotRetreat
extends RefCounted
## When the careful robot goes back from a group: to the last corridor it walked through, where it
## waits for the enemies.

var _habits: RobotHabits
## The last place of a corridor the hero stood on, or `Vector2.INF`.
var _corridor := Vector2.INF
var _going := false
## A walk back that takes longer is given up: a body it cannot see may be in the way.
var _give_up_at := 0
var _wait_until := 0
var _again_at := 0


func _init(habits: RobotHabits) -> void:
	_habits = habits


## The point to walk to, the place of the hero to wait there, or `Vector2.INF` to fight as usual.
func place(simulation: Simulation, hero: SimActor, enemies: Array[SimActor]) -> Vector2:
	var tick := simulation.tick_count
	if not _going:
		if _is_corridor(simulation.floor_map, hero.position):
			_corridor = hero.position
		if tick < _wait_until and not _is_in_reach(hero, enemies):
			return hero.position
		_going = _is_worth_it(tick, hero.position, enemies)
		if not _going:
			return Vector2.INF
		_give_up_at = tick + _habits.hold_ticks
	if hero.position.distance_to(_corridor) > Loot.PICKUP_REACH and tick < _give_up_at:
		return _corridor
	_going = false
	_wait_until = tick + _habits.hold_ticks
	_again_at = tick + _habits.retreat_every_ticks
	return hero.position


func _is_worth_it(tick: int, from: Vector2, enemies: Array[SimActor]) -> bool:
	if tick < _again_at or _corridor == Vector2.INF:
		return false
	var far := from.distance_to(_corridor)
	if far <= Loot.PICKUP_REACH or far > _habits.retreat_meters:
		return false
	var near := enemies.filter(
		func(each: SimActor) -> bool: return from.distance_to(each.position) <= _habits.group_radius
	)
	return near.size() >= _habits.group_size


static func _is_in_reach(hero: SimActor, enemies: Array[SimActor]) -> bool:
	return enemies.any(
		func(each: SimActor) -> bool:
			return AttackRules.is_in_reach(hero.position, each.position, hero.attack.reach)
	)


## A floor no wider than a corridor, across or along.
func _is_corridor(map: FloorMap, at: Vector2) -> bool:
	if map == null:
		return false
	var tile := Vector2i(at.floor()) - map.origin
	if not map.is_floor_tile(tile.x, tile.y):
		return false
	var widest := _habits.corridor_width
	return _run(map, tile, Vector2i.RIGHT) <= widest or _run(map, tile, Vector2i.DOWN) <= widest


## Floor tiles in a row through `tile`, counted no further than it takes to know.
func _run(map: FloorMap, tile: Vector2i, way: Vector2i) -> int:
	var count := 1
	for side: Vector2i in [way, -way]:
		var next := tile + side
		while count <= _habits.corridor_width and map.is_floor_tile(next.x, next.y):
			count += 1
			next += side
	return count
