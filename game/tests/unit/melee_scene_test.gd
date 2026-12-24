extends GdUnitTestSuite

const SCENE := "res://tests/scenes/melee.tscn"
const STATS: ActorStats = preload("res://features/hero/hero.tres")


func test_the_hero_can_attack() -> void:
	assert_int(STATS.attack.damage).is_greater(0)
	assert_float(STATS.attack.reach).is_greater(0.0)
	assert_int(STATS.attack.cooldown_ticks).is_greater(0)


func test_a_tap_on_the_target_walks_to_it_and_destroys_it() -> void:
	var runner := scene_runner(SCENE)
	var scene := runner.scene()
	var camera: IsoCamera = scene.get_node("IsoCamera")
	var target: Node3D = scene.get_node("Target")
	var health: Label3D = scene.get_node("Target/Health")
	await get_tree().process_frame
	assert_str(health.text).is_equal("50 / 50")

	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = camera.unproject_position(target.position + Vector3.UP * 0.5)
	event.pressed = true
	camera.get_viewport().push_input(event, true)
	event = event.duplicate()
	event.pressed = false
	camera.get_viewport().push_input(event, true)
	for i in 240:
		await get_tree().physics_frame
	await get_tree().process_frame

	assert_str(health.text).is_equal("0 / 50")
	assert_bool(target.visible).is_false()


func test_a_teleported_target_is_drawn_at_its_new_place() -> void:
	var scene: Node3D = auto_free(load("res://tests/scenes/melee.tscn").instantiate())
	add_child(scene)
	var world: World = scene.get_node("World")

	world.send(SimCommand.teleport(2, Vector2(-3, 2)))
	world.step()
	await get_tree().process_frame
	await get_tree().process_frame

	assert_vector(scene.get_node("Target").position).is_equal(Vector3(-3, 0, 2))


func test_a_killed_hero_is_not_drawn() -> void:
	var scene: Node3D = auto_free(load("res://tests/scenes/hero.tscn").instantiate())
	add_child(scene)
	var world: World = scene.get_node("World")

	world.send(SimCommand.kill(1))
	world.step()
	await get_tree().process_frame
	await get_tree().process_frame

	assert_bool(scene.get_node("Hero").visible).is_false()
