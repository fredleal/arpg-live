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
