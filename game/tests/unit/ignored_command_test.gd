extends GdUnitTestSuite
## Each command the simulation ignores is reported with its reason.

var _simulation: Simulation


## Actor 1 is alive, actor 2 is alive and actor 3 is dead.
func before_test() -> void:
	_simulation = Simulation.new(0, Rect2(-5, -5, 10, 10))
	for index in 3:
		_simulation.add_actor(Fight.ENEMY_STATS, Vector2(index, 0))
	_simulation.actor(3).health.apply_damage(_simulation.actor(3).health.maximum)


func test_each_ignored_command_has_its_reason() -> void:
	var cases := {
		"unknown actor": SimCommand.move(9, Vector2.ZERO),
		"dead actor": SimCommand.move(3, Vector2.ZERO),
		"unknown target": SimCommand.attack(1, 9),
		"dead target": SimCommand.attack(1, 3),
		"own target": SimCommand.attack(1, 1),
		"developer commands off": SimCommand.kill(2),
	}
	for reason: String in cases:
		_simulation.step([cases[reason]])

		var expected := [{"command": cases[reason], "reason": reason}]
		assert_array(_simulation.ignored).is_equal(expected)


func test_an_attack_order_to_an_actor_without_an_attack_has_its_reason() -> void:
	var harmless := ActorStats.new()
	harmless.max_health = 1
	var order := SimCommand.attack(_simulation.add_actor(harmless, Vector2.ZERO), 1)

	_simulation.step([order])

	assert_array(_simulation.ignored).is_equal([{"command": order, "reason": "no attack"}])


func test_developer_commands_need_a_living_actor() -> void:
	_simulation.allows_developer = true

	_simulation.step([SimCommand.heal(9), SimCommand.heal(3)])

	var reasons := _simulation.ignored.map(func(each: Dictionary) -> String: return each["reason"])
	assert_array(reasons).is_equal(["unknown actor", "dead actor"])


func test_an_obeyed_command_is_not_listed_and_the_list_is_of_one_tick() -> void:
	_simulation.step([SimCommand.move(9, Vector2.ZERO)])
	_simulation.step([SimCommand.attack(1, 2), SimCommand.move(2, Vector2.ZERO)])

	assert_array(_simulation.ignored).is_empty()
