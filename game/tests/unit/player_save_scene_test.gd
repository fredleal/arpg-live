extends GdUnitTestSuite

const SCENE := "res://tests/scenes/player_save.tscn"


func before_test() -> void:
	DirAccess.remove_absolute("user://player_save_scene.json")


func test_a_win_is_still_there_when_the_scene_opens_again() -> void:
	var first := scene_runner(SCENE)
	(first.find_child("Win") as Button).pressed.emit()

	var again: Node = auto_free(load(SCENE).instantiate())
	add_child(again)

	assert_str((again.find_child("Values") as Label).text).contains("Dungeons won: 1")
