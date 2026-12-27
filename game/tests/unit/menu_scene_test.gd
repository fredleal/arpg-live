extends GdUnitTestSuite
## The test scenes of the menu show their screen.


func after_test() -> void:
	get_tree().paused = false


func test_each_scene_opens_its_screen() -> void:
	var screens := {
		"title": GameMenu.Screen.TITLE,
		"pause": GameMenu.Screen.PAUSE,
		"options": GameMenu.Screen.OPTIONS,
		"seed": GameMenu.Screen.SEED,
		"link": GameMenu.Screen.LINK,
		"about": GameMenu.Screen.ABOUT,
		"classes": GameMenu.Screen.CHOICE,
	}
	for name: String in screens:
		var scene := scene_runner("res://tests/scenes/menu_%s.tscn" % name)
		await scene.simulate_frames(2)

		assert_int((scene.scene().get_node("Menu") as GameMenu).screen).is_equal(screens[name])
