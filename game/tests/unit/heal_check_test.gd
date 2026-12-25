extends GdUnitTestSuite
## Each check of the robots on a heal, on a state broken on purpose.

const HEALER_STATS: ActorStats = preload("res://features/healer/healer.tres")

var _simulation: Simulation
var _check: FightCheck


## The hero, a healer and two others: one 3 m from the healer and one out of its reach.
func before_test() -> void:
	_simulation = Simulation.new(0, Rect2(-20, -20, 40, 40))
	_simulation.add_actor(Fight.HERO_STATS, Vector2(-15, 0))
	for at: Vector2 in [Vector2.ZERO, Vector2(3, 0), Vector2(15, 0)]:
		_simulation.add_actor(HEALER_STATS if at == Vector2.ZERO else Fight.ENEMY_STATS, at)
	for hunter: int in [2, 3, 4]:
		_simulation.hunt(hunter, 1)
	_check = FightCheck.new(_simulation)


func test_a_prepared_heal_of_a_friend_passes() -> void:
	assert_str(_rule_after(HEALER_STATS.heal.prepare_ticks, _heal(2, 3, 5))).is_empty()


func test_broken_heals_are_caught() -> void:
	var wait := HEALER_STATS.heal.prepare_ticks
	var cases := [
		[wait - 1, _heal(2, 3, 5), "hit after preparing"],
		[wait, _heal(2, 4, 5), "hit within reach"],
		[wait, _heal(2, 3, 1000), "a heal gives at most its healing"],
		[wait, _heal(2, 3, 0), "a heal gives at most its healing"],
		[wait, _heal(2, 1, 5), "a healer heals its friends"],
		[wait, _heal(3, 2, 5), "a healer heals its friends"],
	]
	for each: Array in cases:
		before_test()

		assert_str(_rule_after(each[0], each[1])).is_equal(each[2])


func test_a_heal_of_the_dead_is_caught() -> void:
	_simulation.actor(3).health.apply_damage(1000)
	_simulation.step()
	_simulation.events = [SimEvent.new(SimEvent.Kind.DEATH, 3), _heal(2, 3, 5)]

	assert_str(_check.after_tick()["rule"]).is_equal("the dead do not heal or get healed")


func test_heals_that_follow_too_soon_are_caught() -> void:
	assert_str(_rule_after(HEALER_STATS.heal.prepare_ticks, _heal(2, 3, 5))).is_empty()

	assert_str(_rule_after(HEALER_STATS.heal.prepare_ticks, _heal(2, 3, 5))).is_equal(
		"hit after cooldown"
	)


## The healer 2 prepares for 3 in the first tick, and `event` comes `ticks` later.
func _rule_after(ticks: int, event: SimEvent) -> String:
	_simulation.step()
	_simulation.actor(2).attack = HEALER_STATS.heal
	_simulation.events = [SimEvent.new(SimEvent.Kind.PREPARE, 2, 3)]
	assert_dict(_check.after_tick()).is_empty()
	for tick in ticks:
		_simulation.step()
		if tick == ticks - 1:
			_simulation.events = [event]
		var failure := _check.after_tick()
		if not failure.is_empty():
			return failure["rule"]
	return ""


func _heal(healer: int, friend: int, healing: int) -> SimEvent:
	return SimEvent.new(SimEvent.Kind.HEAL, healer, friend, healing)
