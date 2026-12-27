extends GdUnitTestSuite
## The test scene of the sounds: one button per sound.

const SCENE := "res://tests/scenes/sound.tscn"


func test_each_button_plays_its_sound() -> void:
	var scene: Control = auto_free(load(SCENE).instantiate())
	var sounds: FightSounds = scene.get_node("FightSounds")
	sounds.choice_path = "user://sound_scene_test.cfg"
	var played: Array[SoundMaker.Kind] = []
	sounds.started.connect(func(kind: SoundMaker.Kind) -> void: played.append(kind))
	add_child(scene)

	for button: Button in scene.get_node("Kinds").get_children():
		button.pressed.emit()

	assert_array(played).contains_exactly(SoundMaker.Kind.values())


## The screen is at least 720 by 720 units, and the sound button takes its top.
func test_the_buttons_fit_on_wide_and_upright_screens() -> void:
	var scene: Control = auto_free(load(SCENE).instantiate())
	add_child(scene)

	var taken := (scene.get_node("Kinds") as Control).get_combined_minimum_size()

	assert_float(taken.x).is_less_equal(720.0)
	assert_float(taken.y).is_less_equal(720.0 - 116.0)
