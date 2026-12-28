extends GdUnitTestSuite

## The parts of a charged attack that no scenario shows: what is ignored and written, the robot,
## the view, the sound and the press of a device.

const SCENE := "res://tests/scenes/heavy.tscn"
const WARRIOR: HeroClass = preload("res://features/classes/warrior.tres")


func test_it_is_ignored_with_its_reason() -> void:
	var run := _run()
	run.step([SimCommand.let_go(1, Vector2.RIGHT), SimCommand.heavy(2), SimCommand.heavy(1)])
	assert_array(_reasons(run)).is_equal(["charged attack not ready", "no charged attack"])

	run.step([SimCommand.heavy(1)])
	assert_array(_reasons(run)).is_equal(["charged attack not ready"])


func test_being_held_gives_the_charge_up() -> void:
	var run := _run()
	run.reactions = preload("res://features/elements/reactions.tres")
	run.step([SimCommand.heavy(1)])
	run.actor(1).elements.frozen_until = run.tick_count + 10

	run.step()

	assert_int(run.actor(1).held_since).is_equal(0)


func test_the_state_hash_knows_the_hold_and_the_cooldown() -> void:
	var run := _run()
	assert_str(StateHash.text(run)).not_contains("\nheavy ")
	run.step([SimCommand.heavy(1)])
	assert_str(StateHash.text(run)).contains("\nheavy 1 1 0\n")


func test_a_recording_keeps_the_charged_attack_and_its_commands() -> void:
	var run := _run()
	var data := Recording.of_start(run)
	Recording.add_command(data, 1, SimCommand.heavy(1))
	Recording.add_command(data, 40, SimCommand.let_go(1, Vector2.RIGHT))
	data["ticks"] = 40
	var check := DataCheck.new()

	var replayed := Recording.replay(data, check)

	assert_array(check.errors).is_empty()
	assert_int(replayed.actor(2).health.current).is_less(Fight.ENEMY_STATS.max_health)


func test_data_without_a_time_to_hold_is_refused() -> void:
	var data := ActorData.write(WARRIOR.armed_stats(), Vector2.ZERO, 0)
	data["heavy"].erase("hold_ticks")
	var check := DataCheck.new()

	ActorData.read_stats(data, "actor", check)

	assert_array(check.errors).is_not_empty()


func test_the_robot_raises_it_for_two_in_a_line_and_lets_go_when_ready() -> void:
	var run := _run()
	run.add_actor(Fight.ENEMY_STATS, Vector2(5, 0))

	var first := DungeonRobot.commands(run)
	run.step(first)
	var meanwhile := DungeonRobot.commands(run)
	for tick in run.actor(1).stats.heavy.hold_ticks:
		run.step()
	var last := DungeonRobot.commands(run)

	assert_str(first[0].skill).is_equal("heavy")
	assert_bool(first[0].aimed).is_false()
	assert_array(meanwhile).is_empty()
	assert_bool(last[0].aimed).is_true()


func test_a_tap_of_the_button_makes_the_normal_attack() -> void:
	var runner := scene_runner(SCENE)
	var world: World = runner.scene().get_node("World")
	var hero := world.simulation.actor(1)
	await get_tree().process_frame
	_ready_again(world, hero)

	DeviceInput.pad(JOY_BUTTON_X, true)
	DeviceInput.pad(JOY_BUTTON_X, false)
	world.step()

	assert_int(hero.held_since).is_equal(0)
	assert_int(hero.heavy_ready).is_equal(0)
	assert_int(hero.order).is_equal(SimActor.Order.ATTACK)


func test_a_button_held_long_enough_makes_the_charged_attack() -> void:
	var runner := scene_runner(SCENE)
	var world: World = runner.scene().get_node("World")
	var effects: CombatEffects = runner.scene().get_node("CombatEffects")
	var hero := world.simulation.actor(1)
	await get_tree().process_frame
	_ready_again(world, hero)

	DeviceInput.pad(JOY_BUTTON_X, true)
	for tick in hero.stats.heavy.hold_ticks + 2:
		world.step()
	effects.heavy.refresh()
	var shown := effects.heavy.get_children().filter(
		func(each: Node3D) -> bool: return each.visible
	)
	DeviceInput.pad(JOY_BUTTON_X, false)
	world.step()

	assert_int(shown.size()).is_equal(3)
	assert_int(hero.heavy_ready).is_greater(world.simulation.tick_count)


func test_only_the_input_that_raised_it_lets_it_go() -> void:
	var runner := scene_runner(SCENE)
	var world: World = runner.scene().get_node("World")
	var viewport := runner.scene().get_viewport()
	var hero := world.simulation.actor(1)
	await get_tree().process_frame
	_ready_again(world, hero)

	DeviceInput.pad(JOY_BUTTON_X, true)
	PointerInput.click(viewport, Vector2(8, viewport.get_visible_rect().size.y - 8))
	world.step()
	var held := hero.held_since
	DeviceInput.pad(JOY_BUTTON_X, false)
	world.step()

	assert_int(held).is_greater(0)
	assert_int(hero.held_since).is_equal(0)


func test_a_tap_is_not_heard_as_a_charge_and_a_charge_is() -> void:
	var run := _run()
	var heard: Array[SimEvent.Kind] = []
	run.step([SimCommand.heavy(1)])
	for tick in HeavyRules.TAP_TICKS:
		for event: SimEvent in run.events:
			heard.append(event.kind)
		run.step()
	assert_array(heard).not_contains([SimEvent.Kind.HEAVY_RAISE])
	(
		assert_array(run.events.map(func(each: SimEvent) -> int: return each.kind))
		. contains([SimEvent.Kind.HEAVY_RAISE])
	)


func test_a_blow_too_soon_after_one_is_caught_also_with_a_charged_one_between() -> void:
	var run := _run()
	var check := FightCheck.new(run)
	var rules: Array = []
	var kinds := [SimEvent.Kind.BLOW, SimEvent.Kind.HEAVY, SimEvent.Kind.BLOW]
	for kind: SimEvent.Kind in kinds:
		for tick in 40:
			run.step()
			check.after_tick()
		run.events = [SimEvent.new(kind, 1)]
		rules.append(check.after_tick().get("rule", ""))

	assert_array(rules).is_equal(["", "", "blow after cooldown"])


## Lets go of the weapon that the scene opens with.
func _ready_again(world: World, hero: SimActor) -> void:
	world.send(SimCommand.let_go(1, Vector2.LEFT))
	world.step()
	hero.heavy_ready = 0


## A warrior and one enemy that stands a meter and a half away.
func _run() -> Simulation:
	var run := Simulation.new(0, Rect2(-20, -20, 40, 40))
	run.add_actor(WARRIOR.armed_stats(), Vector2.ZERO)
	run.add_actor(Fight.ENEMY_STATS, Vector2(1.5, 0))
	return run


func _reasons(run: Simulation) -> Array:
	return run.ignored.map(func(each: Dictionary) -> String: return each["reason"])
