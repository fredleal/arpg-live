extends GdUnitTestSuite
## What the scenarios cannot say about a charge, and that `FightCheck` catches a broken one.

const STATS: ActorStats = preload("res://features/charger/charger.tres")
const HERO: ActorStats = preload("res://features/hero/hero.tres")

var _simulation: Simulation


func before_test() -> void:
	_simulation = Simulation.new(1, Rect2(-10, -10, 20, 20), true)
	_simulation.add_actor(HERO, Vector2(3, 0))
	_simulation.add_actor(STATS, Vector2.ZERO)
	_simulation.hunt(2, 1)


func test_a_teleport_ends_a_run() -> void:
	_run_until_it_runs()

	_simulation.step([SimCommand.teleport(2, Vector2(-5, -5))])

	assert_object(_simulation.actor(2).charge).is_null()


func test_a_run_stays_in_the_room_of_the_charger() -> void:
	_simulation.keep_in(2, Rect2(-1, -1, 6, 2))
	_run_until_it_runs()

	assert_float(_simulation.actor(2).charge.end.x).is_equal_approx(5.0, 0.001)
	assert_bool(_simulation.actor(2).charge.walled).is_true()


func test_a_whole_run_breaks_no_rule() -> void:
	var check := FightCheck.new(_simulation)
	for tick in 300:
		_simulation.step()
		assert_dict(check.after_tick()).is_empty()


func test_a_second_hit_in_one_run_is_a_broken_rule() -> void:
	var check := FightCheck.new(_simulation)
	while _simulation.actor(1).health.current == HERO.max_health:
		_simulation.step()
		check.after_tick()

	_simulation.step()
	_simulation.events = [SimEvent.new(SimEvent.Kind.HIT, 2, 1, 1)]

	assert_str(check.after_tick().get("rule", "")).is_equal("one hit per run")


func _run_until_it_runs() -> void:
	while not ChargerRules.runs(_simulation.actor(2)):
		_simulation.step()
