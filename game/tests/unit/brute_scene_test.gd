extends GdUnitTestSuite
## The brute on the screen: its own look, and a warning while it prepares.

const SCENE := "res://tests/scenes/brute.tscn"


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
	assert_int(world.simulation.actor(1).health.current).is_equal(65)


func _is_enemy(node: Node) -> bool:
	return node is Enemy
