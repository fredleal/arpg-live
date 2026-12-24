extends GdUnitTestSuite

const TICK_SCENE := "res://tests/scenes/tick.tscn"


func test_tick_scene_shows_the_tick_count() -> void:
	var scene: Control = auto_free(load(TICK_SCENE).instantiate())
	add_child(scene)
	var world: World = scene.get_node("World")

	world.step()
	scene.refresh()

	var label: Label = scene.get_node("Lines/Ticks")
	assert_str(label.text).is_equal("Tick %d" % world.simulation.tick_count)


func test_tick_scene_shows_the_numbers_of_its_fixed_seed() -> void:
	var scene: Control = auto_free(load(TICK_SCENE).instantiate())
	add_child(scene)
	var shown: String = scene.get_node("Lines/Numbers").text

	var rng := Rng.new(scene.SEED)
	var expected := PackedStringArray()
	for i in scene.DRAWS:
		expected.append(str(rng.range_int(1, 100)))

	assert_str(shown).is_equal("Seed %d: %s" % [scene.SEED, ", ".join(expected)])
