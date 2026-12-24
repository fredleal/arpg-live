extends GdUnitTestSuite

## What the developer panel measures, and that measuring changes nothing.

const SCENE := "res://features/prototype/prototype.tscn"


func after_test() -> void:
	DeveloperTools.enabled = true


func test_the_panel_shows_the_time_per_frame_and_per_tick() -> void:
	var scene := scene_runner(SCENE).scene()
	for frame in 5:
		await get_tree().physics_frame
		await get_tree().process_frame
	var panel: DeveloperPanel = (
		scene.get_node("World").find_children("*", "CanvasLayer", false, false)[0]
	)
	var readout: TimeReadout = panel.get_node("Times")

	assert_bool(readout.visible).is_false()
	(panel.get_node("Toggle") as Button).pressed.emit()
	assert_bool(readout.visible).is_true()
	readout.refresh()

	assert_str(readout.text).contains("Frame ms: avg ").contains("p95 ").contains("worst ")
	assert_str(readout.text).contains("Tick ms: avg ").contains("over 1/60 s: 0")


func test_a_build_without_the_panel_does_not_measure() -> void:
	DeveloperTools.enabled = false

	var scene := scene_runner(SCENE).scene()
	await get_tree().process_frame
	await get_tree().process_frame

	assert_array((scene.get_node("World") as World).tick_timed.get_connections()).is_empty()


func test_the_state_is_the_same_with_and_without_measuring() -> void:
	var plain := _run(false)
	var timed := _run(true)

	assert_str(StateHash.of(timed.simulation)).is_equal(StateHash.of(plain.simulation))


func _run(measured: bool) -> World:
	var world: World = auto_free(World.new())
	var times: Array[int] = []
	if measured:
		world.tick_timed.connect(func(usec: int) -> void: times.append(usec))
	world.start(Rect2(-10, -10, 20, 20), 58)
	var hero: ActorStats = load("res://features/hero/hero.tres")
	world.simulation.add_actor(hero, Vector2.ZERO)
	world.send(SimCommand.move(1, Vector2(4, 3)))
	for tick in 100:
		world.step()
	assert_int(times.size()).is_equal(100 if measured else 0)
	return world
