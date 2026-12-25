extends GdUnitTestSuite

const SCENE := "res://tests/scenes/light.tscn"


func test_opens_dark_and_paused_with_a_brute_preparing() -> void:
	var scene := scene_runner(SCENE)
	await scene.simulate_frames(2)

	var world: World = scene.find_child("World")
	var preparing := world.simulation.actors().filter(
		func(actor: SimActor) -> bool: return actor.preparing != 0
	)
	assert_bool(world.paused).is_true()
	assert_int(preparing.size()).is_equal(1)
	var light: DungeonLight = scene.find_child("DungeonLight", false, false)
	assert_int(light.lights().size()).is_equal(3)
	assert_object(scene.find_child("Daylight", false, false)).is_null()


func test_the_other_scene_opens_the_same_moment_in_daylight() -> void:
	var scene := scene_runner("res://tests/scenes/light_off.tscn")
	await scene.simulate_frames(2)

	var world: World = scene.find_child("World")
	assert_int(world.simulation.tick_count).is_equal(32)
	assert_object(scene.find_child("Daylight", false, false)).is_not_null()
	assert_object(scene.find_child("DungeonLight", false, false)).is_null()


func test_the_button_turns_the_lights_off_and_on_at_the_same_moment() -> void:
	var scene := scene_runner(SCENE)
	await scene.simulate_frames(2)
	var world: World = scene.find_child("World")
	var tick := world.simulation.tick_count
	var button: Button = scene.find_child("Lights")

	button.pressed.emit()
	await scene.simulate_frames(2)

	assert_object(scene.find_child("DungeonLight", false, false)).is_null()
	assert_object(scene.find_child("Daylight", false, false)).is_not_null()

	button.pressed.emit()
	await scene.simulate_frames(2)

	assert_object(scene.find_child("DungeonLight", false, false)).is_not_null()
	assert_int(world.simulation.tick_count).is_equal(tick)
