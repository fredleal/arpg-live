extends GdUnitTestSuite
## `NearBodies` finds the same bodies as looking at every one, in the same order.

const RADIUS := 0.4

var _simulation: Simulation
var _rng: Rng


func before_test() -> void:
	_simulation = Simulation.new(0, Rect2(-20, -20, 40, 40))
	_rng = Rng.new(84)


func test_same_bodies_in_the_same_order_as_the_simple_way() -> void:
	_fill(200)

	for round in 200:
		_compare(_somewhere(), _rng.range_float(0.0, 5.0))


func test_bodies_are_found_where_they_are_after_they_move() -> void:
	_fill(60)

	for round in 200:
		var moved := _simulation.actor(_rng.range_int(1, 60))
		# Often a short way, so that it crosses from one cell to the next one.
		var far := round % 2 == 0
		moved.position = _somewhere() if far else moved.position + Vector2(0.7, -0.7)
		_compare(moved.position, 1.0)


func test_a_wide_body_is_found_from_far_away() -> void:
	# Enough actors that the cells are looked up, and not every actor given.
	_fill(80)
	var wide := _simulation.add_actor(_stats(6.0), Vector2.ZERO)
	var at := _simulation.actor(wide).position + Vector2(5.5, 0)

	assert_array(_ids(_simulation.near.around(at, 0.0))).contains([wide])


func test_a_reach_over_the_whole_room_gives_every_body() -> void:
	_fill(30)

	assert_int(_simulation.near.around(Vector2.ZERO, 1.0e9).size()).is_equal(30)


## Every body within `reach` plus the widest radius on both axes must be there, and no body twice
## or out of order. More than those may be there: the caller measures the distance.
func _compare(at: Vector2, reach: float) -> void:
	var found := _ids(_simulation.near.around(at, reach))
	var needed: Array[int] = []
	for actor: SimActor in _simulation.actors():
		var apart := (actor.position - at).abs()
		if maxf(apart.x, apart.y) <= reach + RADIUS:
			needed.append(actor.id)
	var kept := found.filter(func(id: int) -> bool: return needed.has(id))
	assert_array(kept).is_equal(needed)
	var sorted := found.duplicate()
	sorted.sort()
	assert_array(found).is_equal(sorted)


func _ids(actors: Array[SimActor]) -> Array[int]:
	var ids: Array[int] = []
	for actor in actors:
		ids.append(actor.id)
	return ids


func _fill(count: int) -> void:
	for index in count:
		_simulation.add_actor(_stats(RADIUS), _somewhere())


func _somewhere() -> Vector2:
	return Vector2(_rng.range_float(-20, 20), _rng.range_float(-20, 20))


func _stats(radius: float) -> ActorStats:
	var stats := ActorStats.new()
	stats.body_radius = radius
	stats.max_health = 10
	return stats
