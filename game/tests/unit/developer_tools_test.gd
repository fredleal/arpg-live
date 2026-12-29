extends GdUnitTestSuite

## Which worlds get the developer panel, and may obey developer commands.


func after_test() -> void:
	DeveloperTools.enabled = true


func test_a_world_of_the_first_scene_gets_a_panel() -> void:
	# The first scene enters the tree with the autoloads, before any of them is ready.
	DeveloperTools.enabled = false
	var tools: Node = auto_free(load("res://features/developer/developer_tools.gd").new())
	tools.enabled = true
	var world := World.new()
	var root: Node = auto_free(Node.new())
	root.add_child(tools)
	root.add_child(world)

	add_child(root)
	await get_tree().process_frame

	assert_int(world.find_children("*", "CanvasLayer", false, false).size()).is_equal(1)
	assert_bool(world.allows_developer).is_true()


func test_a_build_without_the_panel_ignores_developer_commands() -> void:
	DeveloperTools.enabled = false
	var world: World = auto_free(World.new())
	add_child(world)
	world.start(Rect2(-10, -10, 20, 20))
	world.simulation.add_actor(load("res://features/hero/hero.tres"), Vector2.ZERO)

	world.send(SimCommand.kill(1))
	world.step()

	assert_bool(world.simulation.actor(1).health.is_dead()).is_false()


func test_a_plain_address_gets_the_game_without_the_panel() -> void:
	for plain: String in ["", "?lang=pt", "?seed=7&class=mage", "?dev=0"]:
		assert_bool(DeveloperTools.is_asked_for(plain)).override_failure_message(plain).is_false()
	for asked: String in ["?scene=marks", "?dev=1", "?seed=7&dev=1"]:
		assert_bool(DeveloperTools.is_asked_for(asked)).override_failure_message(asked).is_true()


func test_a_scene_without_a_3d_camera_offers_no_floor_buttons() -> void:
	var scene := scene_runner("res://tests/scenes/tick.tscn").scene()
	await get_tree().process_frame
	await get_tree().process_frame
	var panel: DeveloperPanel = (
		scene.get_node("World").find_children("*", "CanvasLayer", false, false)[0]
	)

	var situation: Node = panel.get_node("Panel/Rows/Situation")

	assert_bool(situation.get_node("Teleport").disabled).is_true()
	assert_bool(situation.get_node("Enemy").disabled).is_true()
