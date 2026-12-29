extends GdUnitTestSuite
## The test scene that measures the game on a phone (`?scene=phone_test`).

const SCENE := "res://tests/scenes/phone_test.tscn"


func test_it_waits_on_floor_3_with_30_enemies_around_the_hero() -> void:
	var scene := scene_runner(SCENE)
	await scene.simulate_frames(3)
	var world: World = scene.find_child("World")
	var hero := world.simulation.actor(1)

	assert_bool(world.paused).is_true()
	assert_str((scene.scene().get_node("Hud/Floor") as Label).text).is_equal(tr("FLOOR") % [3, 3])
	assert_int(_near(world, hero.position)).is_greater_equal(30)


func test_one_press_starts_the_walk_and_nobody_dies() -> void:
	var scene := scene_runner(SCENE)
	await scene.simulate_frames(3)
	var world: World = scene.find_child("World")
	var hero := world.simulation.actor(1)
	var from := hero.position
	var enemies := world.simulation.targets_of(1).size()

	(scene.find_child("Start") as Button).pressed.emit()
	var walked := 0.0
	var at := from
	for tick in 600:
		world.step()
		walked += hero.position.distance_to(at)
		at = hero.position

	assert_bool(world.paused).is_false()
	assert_float(walked).is_greater(10.0)
	assert_bool(hero.health.is_dead()).is_false()
	assert_int(world.simulation.targets_of(1).size()).is_equal(enemies)


func test_the_copied_result_is_also_shown_for_a_browser_that_refuses_the_copy() -> void:
	var scene := scene_runner(SCENE)
	await scene.simulate_frames(3)
	scene.scene()._report = "Phone test: smooth"

	scene.scene()._show_copied()

	var rows: MenuRows = scene.scene().get_node("Phone/Shade/Center/Rows")
	assert_str((rows.get_child(0) as Label).text).is_equal("Phone test: smooth")


func _near(world: World, at: Vector2) -> int:
	var found := world.simulation.targets_of(1).filter(
		func(each: SimActor) -> bool: return each.position.distance_to(at) < 8.0
	)
	return found.size()
