extends GdUnitTestSuite
## Who decides whether the camera shakes: the player, and until then the browser or the system.

var _path: String


func before_test() -> void:
	_path = create_temp_dir("shake_choice").path_join("player.json")
	DirAccess.remove_absolute(_path)


func test_reduced_motion_turns_it_off_until_the_player_chooses() -> void:
	assert_bool(ShakeChoice.decide({}, false)).is_true()
	assert_bool(ShakeChoice.decide({}, true)).is_false()
	assert_bool(ShakeChoice.decide({"camera_shake": true}, true)).is_true()
	assert_bool(ShakeChoice.decide({"camera_shake": false}, false)).is_false()


func test_a_value_of_another_kind_does_not_count_as_a_choice() -> void:
	assert_bool(ShakeChoice.decide({"camera_shake": "no"}, false)).is_true()


func test_the_choice_is_kept_and_leaves_the_rest_of_the_save_alone() -> void:
	var save := PlayerSave.new()
	save.options = {"volume": 0.5}
	save.dungeons_won = 3
	save.save_file(_path)

	ShakeChoice.keep(false, _path)

	assert_bool(ShakeChoice.is_on(_path)).is_false()
	var kept := PlayerSave.load_file(_path)
	assert_float(kept.options["volume"]).is_equal(0.5)
	assert_int(kept.dungeons_won).is_equal(3)


func test_the_toggle_shows_the_choice_and_keeps_a_new_one() -> void:
	ShakeChoice.keep(false, _path)
	var toggle: ShakeToggle = auto_free(ShakeToggle.new())
	toggle.choice_path = _path
	add_child(toggle)
	assert_bool(toggle.button_pressed).is_false()

	toggle.button_pressed = true

	assert_bool(ShakeChoice.is_on(_path)).is_true()
