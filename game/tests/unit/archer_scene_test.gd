extends GdUnitTestSuite
## The archer on the screen: its own look, and its arrows in the air.

const SCENE := "res://tests/scenes/archer.tscn"
const STATS: ActorStats = preload("res://features/archer/archer.tres")


func test_the_scene_opens_paused_with_an_arrow_in_the_air() -> void:
	var scene: Node3D = auto_free(load(SCENE).instantiate())
	add_child(scene)
	var world: World = scene.get_node("World")
	await get_tree().process_frame

	assert_bool(world.paused).is_true()
	assert_int(world.simulation.arrows.size()).is_equal(1)
	var view: ArrowsView = scene.find_children("*", "Node3D", true, false).filter(_is_view)[0]
	view.refresh()
	assert_int(view.shown()).is_equal(1)


func test_the_arrow_hits_and_is_drawn_no_more() -> void:
	var scene: Node3D = auto_free(load(SCENE).instantiate())
	add_child(scene)
	var world: World = scene.get_node("World")
	for tick in 30:
		world.step()
	var view: ArrowsView = scene.find_children("*", "Node3D", true, false).filter(_is_view)[0]
	view.refresh()

	assert_int(view.shown()).is_equal(0)
	assert_int(world.simulation.actor(1).health.current).is_equal(100 - STATS.attack.damage)


func test_an_archer_in_a_copied_run_keeps_its_arrows_and_its_distance() -> void:
	var data := ActorData.write(STATS, Vector2.ZERO, 0)
	var check := DataCheck.new()

	var read := ActorData.read_stats(data, "actor", check)

	assert_array(check.errors).is_empty()
	assert_float(read.keep_distance).is_equal(STATS.keep_distance)
	assert_float(read.attack.arrow_speed).is_equal(STATS.attack.arrow_speed)


func _is_view(node: Node) -> bool:
	return node is ArrowsView
