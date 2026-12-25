extends GdUnitTestSuite

const ENEMY_SCENE := "res://tests/scenes/enemy.tscn"


func _scene() -> Node3D:
	var scene: Node3D = auto_free(load(ENEMY_SCENE).instantiate())
	add_child(scene)
	return scene


func test_the_enemy_drawing_copies_the_position_of_its_actor() -> void:
	var scene := _scene()
	var world: World = scene.get_node("World")
	var enemy: Enemy = scene.get_node("Enemy")

	for i in 10:
		world.step()
	enemy.refresh()

	var actor := world.simulation.actor(enemy.actor_id)
	assert_vector(enemy.position).is_equal(Vector3(actor.position.x, 0, actor.position.y))


func test_the_scene_shows_the_health_of_the_target_going_down() -> void:
	var scene := _scene()
	var world: World = scene.get_node("World")
	var label: Label3D = scene.get_node("Target/Health")
	var full := label.text

	for i in 120:
		world.step()
	scene.refresh()

	assert_str(label.text).is_not_equal(full)


func test_developer_commands_work_in_the_scene() -> void:
	var scene := _scene()
	var world: World = scene.get_node("World")

	world.send(SimCommand.teleport(1, Vector2(3, 2)))
	world.step()

	assert_vector(world.simulation.actor(1).position).is_equal(Vector2(3, 2))


func test_a_teleported_or_killed_target_is_drawn_so() -> void:
	var scene := _scene()
	var world: World = scene.get_node("World")
	var target: Node3D = scene.get_node("Target")

	world.send(SimCommand.teleport(1, Vector2(3, 2)))
	world.step()
	scene.refresh()
	assert_vector(target.position).is_equal(Vector3(3, 0, 2))

	world.send(SimCommand.kill(1))
	world.send(SimCommand.kill(2))
	# Long enough to fall.
	for i in 60:
		world.step()
		scene.get_node("Enemy").refresh()
	scene.refresh()
	scene.get_node("Enemy").refresh()
	assert_bool(target.visible).is_false()
	assert_bool(scene.get_node("Enemy").visible).is_false()
