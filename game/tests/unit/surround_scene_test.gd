extends GdUnitTestSuite
## The surround scene: it opens with the enemies around the hero.

const SCENE := "res://tests/scenes/surround.tscn"


func test_the_scene_opens_paused_with_five_enemies_apart_around_the_hero() -> void:
	var scene: Node3D = auto_free(load(SCENE).instantiate())
	add_child(scene)
	var world: World = scene.get_node("World")
	await get_tree().process_frame

	assert_bool(world.paused).is_true()
	var actors := world.simulation.actors()
	assert_int(actors.size()).is_equal(6)
	for hunter in actors.slice(1):
		assert_float(hunter.position.distance_to(actors[0].position)).is_less_equal(1.501)
		for other in actors:
			if other != hunter:
				assert_float(hunter.position.distance_to(other.position)).is_greater_equal(0.749)
