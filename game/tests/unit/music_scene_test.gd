extends GdUnitTestSuite
## The test scene of the music: each tap on Hit is one hit on the hero.

const SCENE := "res://tests/scenes/music.tscn"


func test_one_tap_on_hit_takes_one_health() -> void:
	var scene: Control = auto_free(load(SCENE).instantiate())
	(scene.get_node("FightSounds") as FightSounds).choice_path = "user://music_scene_test.cfg"
	add_child(scene)
	var world: World = scene.get_node("World")
	var hit := _button(scene, "Hit")

	for tap in 2:
		hit.pressed.emit()
		for tick in 30:
			world.step()

	# The hero is the first actor of the scene, with 10 health.
	assert_int(world.simulation.actor(Outcome.HERO).health.current).is_equal(8)


func _button(scene: Control, text: String) -> Button:
	for button: Button in scene.find_children("*", "Button", true, false):
		if button.text == text:
			return button
	return null
