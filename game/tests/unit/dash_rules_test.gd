extends GdUnitTestSuite
## The parts of a dash that no scenario shows: what misses, what is ignored and what is written.

const DASHER: ActorStats = preload("res://features/hero/hero.tres")

var _simulation: Simulation


## Actor 1 can dash. Actor 2 is an archer that hunts it from 4 m. Actor 3 stands far away, so that
## the hero has not won when the archer is dead.
func before_test() -> void:
	_simulation = Simulation.new(0, Rect2(-20, -20, 40, 40))
	_simulation.add_actor(DASHER, Vector2.ZERO)
	var archer: ActorStats = load("res://features/archer/archer.tres")
	_simulation.hunt(_simulation.add_actor(archer, Vector2(4, 0)), 1)
	_simulation.add_actor(Fight.ENEMY_STATS, Vector2(0, 19))


func test_an_arrow_flies_past_a_hero_that_dashes() -> void:
	_shoot()
	var hero := _simulation.actor(1)
	_simulation.actor(2).health.apply_damage(1000)
	while _simulation.arrows[0].position.x > 0.8:
		_simulation.step()

	_simulation.step([SimCommand.dash(1, Vector2(1, 0))])
	while not _simulation.arrows.is_empty():
		_simulation.step()

	assert_int(hero.health.current).is_equal(hero.health.maximum)


func test_without_a_dash_the_same_arrow_hits() -> void:
	_shoot()
	_simulation.actor(2).health.apply_damage(1000)
	while not _simulation.arrows.is_empty():
		_simulation.step()

	assert_int(_simulation.actor(1).health.current).is_less(DASHER.max_health)


func test_a_dash_without_one_or_during_one_is_ignored_with_its_reason() -> void:
	_simulation.step([SimCommand.dash(2, Vector2(1, 0)), SimCommand.dash(1, Vector2(0, 1))])
	assert_array(_reasons()).is_equal(["no dash"])

	_simulation.step([SimCommand.dash(1, Vector2(0, 1))])
	assert_array(_reasons()).is_equal(["dash not ready"])


func test_the_cooldown_is_part_of_the_state_hash_until_it_is_over() -> void:
	_simulation.step([SimCommand.dash(1, Vector2(0, 1))])
	assert_str(StateHash.text(_simulation)).contains("\ndash 1 12 91\n")

	for tick in _simulation.actor(1).stats.dash.cooldown_ticks:
		_simulation.step()
	assert_str(StateHash.text(_simulation)).not_contains("\ndash ")


func test_a_recording_keeps_the_dash_of_the_actor_and_the_command() -> void:
	var data := Recording.of_start(_simulation)
	Recording.add_command(data, 1, SimCommand.dash(1, Vector2(0, 1)))
	data["ticks"] = 12
	var check := DataCheck.new()

	var replayed := Recording.replay(data, check)

	assert_array(check.errors).is_empty()
	assert_vector(replayed.actor(1).position).is_equal_approx(Vector2(0, 3), Vector2(0.001, 0.001))


func test_a_dash_that_lasts_no_tick_is_refused() -> void:
	var data := Recording.of_start(_simulation)
	data["actors"][0]["dash"]["ticks"] = 0
	data["ticks"] = 0
	var check := DataCheck.new()

	Recording.read(data, check)

	assert_array(check.errors).is_not_empty()


func _shoot() -> void:
	while _simulation.arrows.is_empty():
		_simulation.step()


func _reasons() -> Array:
	return _simulation.ignored.map(func(each: Dictionary) -> String: return each["reason"])
