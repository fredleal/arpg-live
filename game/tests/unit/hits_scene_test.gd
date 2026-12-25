extends GdUnitTestSuite
## The hits scene: it opens with fifty hits in one tick, and a strong one on the hero.

const SCENE := "res://tests/scenes/hits.tscn"


func test_the_scene_opens_paused_with_a_number_over_each_one() -> void:
	var scene: Node3D = auto_free(load(SCENE).instantiate())
	add_child(scene)
	var world: World = scene.get_node("World")
	var effects: CombatEffects = scene.get_node("CombatEffects")
	await get_tree().process_frame

	assert_bool(world.paused).is_true()
	assert_int(world.simulation.actors().size()).is_equal(52)
	var numbers := effects.numbers.shown()
	assert_int(numbers.size()).is_equal(51)
	assert_bool(numbers[-1].on_hero and numbers[-1].strong).is_true()
