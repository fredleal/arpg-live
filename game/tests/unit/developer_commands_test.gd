extends GdUnitTestSuite

## Developer commands in recordings and runs. Their rules are in `tests/scenarios/developer_*.json`.

const BOUNDS := Rect2(-10, -10, 20, 20)


func test_a_recording_with_developer_commands_replays_to_the_same_state() -> void:
	var live := _simulation(true)
	var data := Recording.of_start(live)
	var commands := _commands()
	for command in commands:
		Recording.add_command(data, 1, command)
	data["ticks"] = 3
	live.step(commands)
	live.step()
	live.step()

	var check := DataCheck.new()
	var replayed := Recording.replay(data, check)

	assert_array(check.errors).is_empty()
	assert_str(StateHash.text(replayed)).is_equal(StateHash.text(live))
	assert_bool(replayed.actor(1).invincible).is_true()


func test_a_recording_keeps_whether_developer_commands_are_allowed() -> void:
	assert_bool(Recording.of_start(_simulation(true))["developer"]).is_true()
	assert_bool(Recording.of_start(_simulation(false)).has("developer")).is_false()


func test_developer_must_be_true_or_false() -> void:
	var data := Recording.of_start(_simulation(false))
	data["developer"] = "yes"
	data["ticks"] = 0
	var check := DataCheck.new()

	Recording.read(data, check)

	assert_array(check.errors).contains_exactly(["run: 'developer' must be true or false"])


func test_a_switch_that_is_not_a_switch_is_a_problem() -> void:
	for value: Variant in [false, "yes", 1, null]:
		var data := Recording.of_start(_simulation(true))
		data["commands"] = [{"tick": 1, "actor": 1, "kill": value}]
		data["ticks"] = 1
		var check := DataCheck.new()

		Recording.read(data, check)

		assert_array(check.errors).contains_exactly(["command 1: 'kill' must be true"])


func _simulation(developer: bool) -> Simulation:
	var simulation := Simulation.new(1, BOUNDS, developer)
	simulation.add_actor(_stats(), Vector2.ZERO)
	return simulation


func _commands() -> Array[SimCommand]:
	return [
		SimCommand.invincible(1, true),
		SimCommand.teleport(1, Vector2(2, 3)),
		SimCommand.add_actor(_stats(), Vector2(5, 5), 1),
		SimCommand.kill(2),
		SimCommand.heal(1),
	]


func _stats() -> ActorStats:
	var stats := ActorStats.new()
	stats.speed = 6.0
	stats.max_health = 10
	stats.attack = AttackStats.new()
	return stats
