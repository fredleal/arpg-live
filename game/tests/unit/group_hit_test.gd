extends GdUnitTestSuite
## How many enemies one hit of the hero reached, and how heavy that makes it.

const HERO := 1


func test_three_enemies_reached_by_one_swing_make_a_group() -> void:
	assert_object(GroupHit.data_for(_swing(3), HERO)).is_same(GroupHit.GROUP)


func test_six_make_a_heavier_one() -> void:
	assert_object(GroupHit.data_for(_swing(6), HERO)).is_same(GroupHit.CRUSH)
	assert_float(GroupHit.CRUSH.freeze_seconds).is_greater(GroupHit.GROUP.freeze_seconds)
	assert_float(GroupHit.CRUSH.shake_meters).is_greater(GroupHit.GROUP.shake_meters)


func test_two_are_no_group() -> void:
	assert_object(GroupHit.data_for(_swing(2), HERO)).is_null()


func test_one_enemy_hit_twice_counts_once() -> void:
	var events := _swing(2)
	events.append(SimEvent.new(SimEvent.Kind.HIT, HERO, 2, 4))

	assert_int(GroupHit.reached(events, HERO)).is_equal(2)


func test_hits_that_take_no_health_and_hits_of_others_do_not_count() -> void:
	var events := _swing(2)
	events.append(SimEvent.new(SimEvent.Kind.HIT, HERO, 8, 0))
	events.append(SimEvent.new(SimEvent.Kind.HIT, 9, HERO, 4))

	assert_int(GroupHit.reached(events, HERO)).is_equal(2)


## Burns that bite many in the same tick are not one hit.
func test_hits_without_a_strike_of_the_hero_do_not_count() -> void:
	var events := _swing(5)
	events.pop_front()

	assert_int(GroupHit.reached(events, HERO)).is_equal(0)


func test_a_blow_a_quick_one_and_a_burst_are_strikes_too() -> void:
	for kind in [SimEvent.Kind.BLOW, SimEvent.Kind.QUICK, SimEvent.Kind.BURST]:
		var events := _swing(3)
		events[0] = SimEvent.new(kind, HERO)

		assert_int(GroupHit.reached(events, HERO)).is_equal(3)


func _swing(enemies: int) -> Array[SimEvent]:
	var events: Array[SimEvent] = [SimEvent.new(SimEvent.Kind.SWING, HERO, 2)]
	for index in enemies:
		events.append(SimEvent.new(SimEvent.Kind.HIT, HERO, 2 + index, 4))
	return events
