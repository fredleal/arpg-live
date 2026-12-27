extends GdUnitTestSuite

## A copied situation holds every part of its recording: a run of the companion prototype
## (`?scene=companion`) opens again as it was, and goes on the same.

const FAIRY: CompanionStats = preload("res://features/companion/fairy.tres")
const RUN: PackedScene = preload("res://features/trial/trial_run.tscn")
const OLD_COPY := "res://tests/recordings/copied_situation"
## Ticks that the copied run and the opened one go on with the same commands.
const GOES_ON := 300
## When the one card of this test is offered: the deck of the prototype offers none.
const OFFER_TICK := 60
const LIMIT := 3000


func test_every_part_a_recording_can_have_is_in_the_text() -> void:
	var recording := {}
	for key: String in Recording.KEYS + RunData.OPTIONAL_KEYS:
		recording[key] = []

	var text := Situation.write(recording, Simulation.new(0, Rect2()), {})

	var written: Array = (JSON.parse_string(text) as Dictionary).keys()
	assert_array(written).contains(recording.keys())


func test_waves_marks_a_power_up_and_each_weapon_open_again_and_go_on_the_same() -> void:
	for weapon: Weapon in Weapons.all():
		var robot := TrialRobot.new(1)
		var world := _trial(weapon, 1)
		_jump_into_the_shut_room(world)
		while not _has_everything(world.simulation) and world.simulation.tick_count < LIMIT:
			_play([world], robot)
		assert_bool(_has_everything(world.simulation)).is_true()
		var opened: World = auto_free(World.new())
		opened.allows_developer = true

		assert_array(Array(opened.open(_copied(world)))).is_empty()

		var then := _assert_same(opened, world, weapon.title + " when copied")
		for tick in GOES_ON:
			_play([world, opened], robot)
		var later := _assert_same(opened, world, weapon.title + " 300 ticks later")
		prints(weapon.title, "tick", world.simulation.tick_count - GOES_ON, then, "later", later)


func test_a_companion_run_draws_the_enemies_of_a_situation_from_another_run() -> void:
	var copied := _run(3)
	var other := _run(1)
	var world: World = copied.get_node("World")
	var into: World = other.get_node("World")
	world.step()
	# The frames below must not move the run on.
	world.paused = true

	assert_array(Array(into.open(_copied(world)))).is_empty()
	await get_tree().process_frame
	await get_tree().process_frame

	assert_str(StateHash.of(into.simulation)).is_equal(StateHash.of(world.simulation))
	var bodies: Node = other.get_node("Bodies")
	var drawn := bodies.get_children().filter(
		func(each: Node) -> bool: return not each.is_queued_for_deletion()
	)
	assert_int(drawn.size()).is_equal(into.simulation.actors().size() - 1)


func test_a_situation_without_an_exit_takes_the_exit_marker_away() -> void:
	var run := _run(1)
	var world: World = run.get_node("World")
	var without: World = auto_free(World.new())
	without.allows_developer = true
	without.start(Trial.bounds())
	without.simulation.add_actor(Trial.HERO, Vector2.ONE)
	CompanionRules.join(without.simulation, FAIRY, Vector2.ONE)
	without.record()

	assert_array(Array(world.open(_copied(without)))).is_empty()
	await get_tree().process_frame
	await get_tree().process_frame

	assert_bool((run.get_node("ExitMarker") as Node3D).visible).is_false()


func test_a_situation_copied_before_still_opens() -> void:
	var check := DataCheck.new()
	var situation := Situation.read(FileAccess.get_file_as_string(OLD_COPY + ".json"), check)
	var world: World = auto_free(World.new())

	assert_array(Array(check.errors)).is_empty()
	assert_array(Array(world.open(situation["recording"]))).is_empty()

	var expected := FileAccess.get_file_as_string(OLD_COPY + ".hash").strip_edges()
	assert_str(StateHash.of(world.simulation)).is_equal(expected)


## With developer commands, which are recorded as any other, so that the test need not walk there.
func _jump_into_the_shut_room(world: World) -> void:
	var middle := Rect2(world.simulation.waves.arenas[0].area).get_center()
	world.send(SimCommand.invincible(Outcome.HERO, true))
	world.send(SimCommand.teleport(Outcome.HERO, middle))


## A recorded run of the prototype, without a scene.
func _trial(weapon: Weapon, seed_value: int) -> World:
	var world: World = auto_free(World.new())
	world.allows_developer = true
	world.start(Trial.bounds(), seed_value)
	Trial.set_up(world.simulation, FAIRY, ElementState.Element.WATER, weapon)
	world.simulation.power_ups.deck.offer_ticks = PackedInt32Array([OFFER_TICK])
	world.record()
	return world


func _run(seed_value: int) -> TrialRun:
	var run: TrialRun = auto_free(RUN.instantiate())
	add_child(run)
	run.begin(FAIRY, ElementState.Element.WATER, Trial.SWORD, seed_value)
	return run


## One tick of every world, with the commands that the robot gives the first.
func _play(worlds: Array, robot: TrialRobot) -> void:
	var commands := robot.commands((worlds[0] as World).simulation)
	for world: World in worlds:
		for command: SimCommand in commands:
			world.send(command)
		world.step()


func _has_everything(simulation: Simulation) -> bool:
	var marked := func(each: SimActor) -> bool: return each.elements.mark != 0
	var shut := func(each: Arena) -> bool: return each.stage == Arena.Stage.SHUT
	var chosen := not simulation.power_ups.taken.is_empty()
	return chosen and simulation.waves.arenas.any(shut) and simulation.actors().any(marked)


func _copied(world: World) -> Dictionary:
	var text := Situation.write(world.recording(), world.simulation, {"scene": "companion"})
	var check := DataCheck.new()
	var situation := Situation.read(text, check)
	assert_array(Array(check.errors)).is_empty()
	return situation.get("recording", {})


func _assert_same(one: World, other: World, when: String) -> String:
	var expected := StateHash.of(other.simulation)
	assert_str(StateHash.of(one.simulation)).override_failure_message(when).is_equal(expected)
	return expected
