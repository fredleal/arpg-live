extends GdUnitTestSuite
## What the scenarios cannot show about an actor that chooses its own target (`TargetRules`).

var _simulation: Simulation


func before_test() -> void:
	_simulation = Simulation.new(1, Rect2(-20, -20, 40, 40))


func test_an_enemy_outside_the_room_of_a_seeker_is_not_chosen() -> void:
	var seeker := _add(Vector2.ZERO, 1, true)
	_simulation.keep_in(seeker, Rect2(-5, -5, 10, 10))
	_add(Vector2(6, 0), 2)
	var inside := _add(Vector2(0, -5), 2)
	_simulation.step()
	assert_int(_simulation.actor(seeker).prey).is_equal(inside)


func test_a_preparation_keeps_the_target() -> void:
	var seeker := _add(Vector2.ZERO, 1, true)
	var first := _add(Vector2(1, 0), 2)
	var other := _add(Vector2(0, 5), 2)
	_simulation.actor(seeker).attack.prepare_ticks = 10
	_simulation.step()
	_simulation.actor(first).position = Vector2(30, 0)
	_simulation.step()
	assert_int(_simulation.actor(seeker).prey).is_not_equal(other)


func test_a_recording_keeps_how_an_actor_picks() -> void:
	var seeker := _add(Vector2.ZERO, 1, true)
	var written := Recording.of_start(_simulation)
	written["ticks"] = 0
	var check := DataCheck.new()
	var read := Recording.replay(written, check)
	assert_array(check.errors).is_empty()
	assert_bool(read.actor(seeker).stats.seeks).is_true()


func test_the_hash_text_has_the_target_of_a_seeker_only() -> void:
	var seeker := _add(Vector2.ZERO, 1, true)
	var enemy := _add(Vector2(3, 0), 2)
	_simulation.hunt(enemy, seeker)
	_simulation.step()
	assert_str(StateHash.text(_simulation)).contains("chooses %d %d\n" % [seeker, enemy])
	assert_str(StateHash.text(_simulation)).not_contains("chooses %d " % enemy)


func _add(at: Vector2, side: int, seeks: bool = false) -> int:
	var stats := ActorStats.new()
	stats.speed = 3.0
	stats.max_health = 10
	stats.detection = 10.0
	stats.side = side
	stats.seeks = seeks
	stats.attack = AttackStats.new()
	stats.attack.damage = 1
	stats.attack.reach = 1.5
	stats.attack.cooldown_ticks = 30
	return _simulation.add_actor(stats, at)
