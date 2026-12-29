extends GdUnitTestSuite
## The wounds of the hero go down the stairs with it, less the part that comes back.

const RULES: DungeonRules = preload("res://features/dungeon/dungeon.tres")
const FLOORS: RunFloors = preload("res://features/dungeon/floors.tres")
const ROOM := Rect2(0, 0, 8, 8)


func test_going_down_gives_back_a_part_of_what_is_missing() -> void:
	var descent := Descent.new(7, RULES, FLOORS)
	var above := _simulation()
	_hurt(above, 50)

	assert_int(FLOORS.rest_percent).is_equal(30)
	assert_int(descent.gives_back(above.actor(1))).is_equal(15)
	var below := _below(descent, above)

	assert_int(_missing(below)).is_equal(35)


func test_a_dead_hero_gets_nothing_back() -> void:
	var descent := Descent.new(7, RULES, FLOORS)
	var above := _simulation()
	_hurt(above, above.actor(1).health.maximum)

	assert_bool(above.actor(1).health.is_dead()).is_true()
	assert_int(descent.gives_back(above.actor(1))).is_equal(0)


func test_the_wounds_add_up_over_the_floors() -> void:
	var descent := Descent.new(7, RULES, FLOORS)
	var first := _simulation()
	_hurt(first, 50)
	var second := _below(descent, first)
	_hurt(second, 20)

	var third := _below(descent, second)

	# 55 missing, of which 17 come back, rounded up from 16.5.
	assert_int(_missing(third)).is_equal(38)


func test_items_that_raise_the_health_do_not_heal() -> void:
	var descent := Descent.new(7, RULES, FLOORS)
	var above := _simulation()
	var coat: Item = load("res://features/loot/padded_coat.tres")
	above.actor(1).wear(coat)
	_hurt(above, 50)

	assert_int(_missing(_below(descent, above))).is_equal(35)


func test_a_recording_of_a_lower_floor_keeps_the_wounds() -> void:
	var played := _simulation()
	_hurt(played, 35)
	var data := Recording.of_start(played)
	data["ticks"] = 0

	var check := DataCheck.new()
	var replayed := Recording.replay(data, check)

	assert_array(check.errors).is_empty()
	assert_int(_missing(replayed)).is_equal(35)
	assert_bool(Recording.of_start(_simulation()).has("actors")).is_true()
	assert_bool(Recording.of_start(_simulation())["actors"][0].has("hurt")).is_false()


func test_a_copied_situation_opens_with_the_wounds() -> void:
	var played := _simulation()
	_hurt(played, 35)
	var recording := Recording.of_start(played)
	recording["ticks"] = 0

	var text := Situation.write(recording, played, {})
	var read := Situation.read(text, DataCheck.new())

	assert_that(int(read["recording"]["actors"][0]["hurt"])).is_equal(35)


func test_a_run_cannot_start_with_a_hero_without_health() -> void:
	var played := _simulation()
	var data := Recording.of_start(played)
	data["ticks"] = 0
	data["actors"][0]["hurt"] = played.actor(1).health.maximum

	var check := DataCheck.new()
	Recording.replay(data, check)

	assert_array(check.errors).is_not_empty()


func test_a_death_on_a_lower_floor_is_told_with_its_killer() -> void:
	var descent := Descent.new(7, RULES, FLOORS)
	var above := _simulation()
	_hurt(above, above.actor(1).health.maximum - 1)
	var tally := RunTally.new(1)
	tally.add_tick(above)
	var below := _below(descent, above)
	var killer := below.add_actor(load("res://features/brute/brute.tres"), Vector2(2, 1))
	below.hunt(killer, 1)
	tally.next_floor()

	for tick in 600:
		below.step([])
		tally.add_tick(below)

	assert_bool(below.actor(1).health.is_dead()).is_true()
	assert_str(tally.killer).is_equal("brute")
	assert_int(tally.taken).is_greater(0)


func _simulation() -> Simulation:
	var simulation := Simulation.new(7, ROOM)
	simulation.add_actor(DungeonRun.HERO_STATS, Vector2(1, 1))
	return simulation


func _below(descent: Descent, above: Simulation) -> Simulation:
	var below := _simulation()
	descent.enter(below, 1, descent.go_down(above, 1))
	return below


func _hurt(simulation: Simulation, amount: int) -> void:
	simulation.actor(1).health.apply_damage(amount)


func _missing(simulation: Simulation) -> int:
	var health := simulation.actor(1).health
	return health.maximum - health.current
