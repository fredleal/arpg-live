extends GdUnitTestSuite
## The scene where each piece of the church can be heard.

const SCENE := "res://tests/scenes/church_music.tscn"


func test_each_button_plays_its_piece_and_stop_ends_it() -> void:
	var scene: Control = auto_free(load(SCENE).instantiate())
	add_child(scene)
	var buttons := scene.get_node("List").get_children()
	var player: AudioStreamPlayer = scene.player

	(buttons[0] as Button).pressed.emit()
	assert_object(player.stream).is_same(ChurchMusic.PIECES[0])
	(buttons[6] as Button).pressed.emit()
	assert_object(player.stream).is_same(ChurchMusic.ENDS[ChurchScore.End.DEATH])

	(buttons[-1] as Button).pressed.emit()
	assert_bool(player.playing).is_false()
