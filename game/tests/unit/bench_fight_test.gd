extends GdUnitTestSuite


func test_every_actor_hunts_another_and_none_dies() -> void:
	var fight := BenchFight.create(50)

	for tick in 600:
		fight.step()

	for each: SimActor in fight.actors():
		assert_int(each.prey).is_not_equal(0)
		assert_int(each.prey).is_not_equal(each.id)
		assert_bool(each.health.is_dead()).is_false()


## A hunter does not notice prey behind a wall, so these need orders that do not depend on sight.
func test_every_walled_actor_has_an_attack_order_from_start_to_end() -> void:
	var fight := BenchFight.create(50, BenchFight.Floor.WALLED)

	for tick in 600:
		fight.step()

	for each: SimActor in fight.actors():
		assert_int(each.order).is_equal(SimActor.Order.ATTACK)


func test_in_the_shut_case_the_prey_of_all_is_in_a_closed_part() -> void:
	var fight := BenchFight.create(50, BenchFight.Floor.SHUT)
	var prey := fight.actor(50).position

	for tick in 600:
		fight.step()

	assert_vector(fight.actor(50).position).is_equal(prey)
	for id in range(1, 50):
		assert_int(fight.actor(id).order_target).is_equal(50)
		assert_vector(fight.routes().reachable(fight.actor(id).position, prey)).is_not_equal(prey)


func test_the_same_size_ends_in_the_same_state() -> void:
	var first := BenchFight.measure(2, 30)
	var second := BenchFight.measure(2, 30)

	assert_int(first["times"].size()).is_equal(30)
	assert_str(first["hash"]).is_equal(second["hash"])


func test_the_report_says_when_two_versions_did_different_work() -> void:
	var base := _version("aaa", 10.0)

	var lines := BenchReport.comparison(base, _version("bbb", 10.0))

	assert_str("\n".join(lines)).contains("did not do the same work")


func test_the_report_shows_both_versions_and_the_verdict() -> void:
	var lines := "\n".join(BenchReport.comparison(_version("aaa", 10.0), _version("aaa", 20.0)))

	assert_str(lines).contains("10.0").contains("20.0").contains("+100.0%, slower")
	assert_str(lines).not_contains("did not do the same work")


func _version(state_hash: String, time: float) -> Dictionary:
	var summary := {"value": time, "spread": 0.0}
	return {"2": {"hash": state_hash, "average": summary, "p95": summary, "slowest": summary}}


func test_the_slowest_tick_can_be_noise_too() -> void:
	var noise := BenchReport.noise(_version("aaa", 10.0), _version("aaa", 10.0))

	assert_array(noise["2"]).contains(["slowest"])
