extends GdUnitTestSuite
## The parts of a blow all around that no scenario shows: what is ignored and what is written, the
## robot, and the button, the key and the gamepad.

const SCENE := "res://tests/scenes/blow.tscn"
const HERO: ActorStats = preload("res://features/hero/hero.tres")

var _simulation: Simulation


## Actor 1 can strike all around. Actor 2 cannot, and stands in its reach.
func before_test() -> void:
	_simulation = Simulation.new(0, Rect2(-20, -20, 40, 40))
	_simulation.add_actor(HERO, Vector2.ZERO)
	_simulation.add_actor(Fight.ENEMY_STATS, Vector2(1.5, 0))


func test_a_blow_without_one_or_during_one_is_ignored_with_its_reason() -> void:
	_simulation.step([SimCommand.blow(2), SimCommand.blow(1)])
	assert_array(_reasons()).is_equal(["no blow"])

	_simulation.step([SimCommand.blow(1)])
	assert_array(_reasons()).is_equal(["blow not ready"])


func test_the_blow_is_part_of_the_state_hash_until_its_cooldown_is_over() -> void:
	_simulation.step([SimCommand.blow(1)])
	assert_str(StateHash.text(_simulation)).contains("\nblow 1 19 0\n")

	var blow := _simulation.actor(1).stats.blow
	for tick in blow.prepare_ticks + blow.cooldown_ticks:
		_simulation.step()
	assert_str(StateHash.text(_simulation)).not_contains("\nblow ")


func test_a_recording_keeps_the_blow_of_the_actor_and_the_command() -> void:
	var data := Recording.of_start(_simulation)
	Recording.add_command(data, 1, SimCommand.blow(1))
	data["ticks"] = 30
	var check := DataCheck.new()

	var replayed := Recording.replay(data, check)

	assert_array(check.errors).is_empty()
	assert_int(replayed.actor(2).health.current).is_less(Fight.ENEMY_STATS.max_health)


func test_a_blow_with_an_arrow_is_refused() -> void:
	var data := ActorData.write(HERO, Vector2.ZERO, 0)
	data["blow"]["arrow_speed"] = 5
	var check := DataCheck.new()

	ActorData.read_stats(data, "actor", check)

	assert_array(check.errors).is_not_empty()


func test_the_robot_strikes_all_around_only_with_two_in_reach() -> void:
	var one := DungeonRobot.commands(_simulation)
	_simulation.add_actor(Fight.ENEMY_STATS, Vector2(-1.5, 0))
	var two := DungeonRobot.commands(_simulation)

	assert_int(one[0].kind).is_equal(SimCommand.Kind.ORDER)
	assert_int(two[0].kind).is_equal(SimCommand.Kind.USE)


func test_the_key_and_the_gamepad_button_strike_and_the_button_shows_the_cooldown() -> void:
	var runner := scene_runner(SCENE)
	var world: World = runner.scene().get_node("World")
	var button: SkillButton = runner.scene().get_node("Blow/Layer/Button")
	var hero := world.simulation.actor(1)
	await get_tree().process_frame

	_until_ready(world, hero)
	DeviceInput.key(KEY_R, true)
	DeviceInput.key(KEY_R, false)
	world.step()
	assert_int(hero.blow_strike).is_greater(0)

	_until_ready(world, hero)
	DeviceInput.pad(JOY_BUTTON_LEFT_SHOULDER, true)
	DeviceInput.pad(JOY_BUTTON_LEFT_SHOULDER, false)
	world.step()
	assert_int(hero.blow_strike).is_greater(0)

	_until_ready(world, hero)
	PointerInput.click(runner.scene().get_viewport(), button.get_global_rect().get_center())
	world.step()
	assert_int(hero.blow_strike).is_greater(0)
	for tick in hero.stats.blow.prepare_ticks:
		world.step()
	await get_tree().process_frame
	assert_float(button.waiting).is_greater(0.9)


func _until_ready(world: World, hero: SimActor) -> void:
	# Nobody dies, so that the run is not over before the last strike.
	hero.invincible = true
	for each: SimActor in world.simulation.actors():
		each.health.restore()
	while hero.blow_strike != 0 or world.simulation.tick_count < hero.blow_ready:
		world.step()


func _reasons() -> Array:
	return _simulation.ignored.map(func(each: Dictionary) -> String: return each["reason"])
