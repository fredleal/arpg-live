extends GdUnitTestSuite
## The brute on the screen: its own look, and a warning while it prepares.

const SCENE := "res://tests/scenes/brute.tscn"
const BRUTE: ActorStats = preload("res://features/brute/brute.tres")


func test_the_scene_opens_paused_while_the_brute_prepares() -> void:
	var scene: Node3D = auto_free(load(SCENE).instantiate())
	add_child(scene)
	var world: World = scene.get_node("World")
	await get_tree().process_frame

	assert_bool(world.paused).is_true()
	assert_int(world.simulation.actor(2).preparing).is_equal(1)
	var brute: Enemy = scene.find_children("*", "Node3D", false, false).filter(_is_enemy)[0]
	assert_bool(brute.get_node("PrepareWarning").visible).is_true()


func test_the_warning_fills_up_and_goes_away_with_the_hit() -> void:
	var scene: Node3D = auto_free(load(SCENE).instantiate())
	add_child(scene)
	var world: World = scene.get_node("World")
	var brute: Enemy = scene.find_children("*", "Node3D", false, false).filter(_is_enemy)[0]
	var fill: Node3D = brute.get_node("PrepareWarning/Fill")
	var before := fill.scale.x

	world.step()
	brute.refresh()
	assert_float(fill.scale.x).is_greater(before)

	for tick in 30:
		world.step()
	brute.refresh()
	assert_bool(brute.get_node("PrepareWarning").visible).is_false()
	var health := world.simulation.actor(1).health
	assert_int(health.current).is_equal(health.maximum - BRUTE.attack.damage)


func test_a_tap_on_a_button_does_not_go_on_and_a_tap_on_the_floor_does() -> void:
	var runner := scene_runner(SCENE)
	var scene := runner.scene()
	var world: World = scene.get_node("World")
	var button: Button = auto_free(Button.new())
	button.size = Vector2(100, 100)
	scene.add_child(button)
	await get_tree().process_frame

	PointerInput.click(scene.get_viewport(), Vector2(50, 50))
	await get_tree().process_frame
	assert_bool(world.paused).is_true()

	PointerInput.click(scene.get_viewport(), scene.get_viewport().get_visible_rect().get_center())
	await get_tree().process_frame
	assert_bool(world.paused).is_false()


func _is_enemy(node: Node) -> bool:
	return node is Enemy
