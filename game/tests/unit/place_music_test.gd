extends GdUnitTestSuite
## The music of a place: when it starts, fades, goes on and stops.

var _music: PlaceMusic


func before_test() -> void:
	_music = auto_free(PlaceMusic.new(load("res://features/sound/town_theme.ogg")))
	add_child(_music)
	# The test counts the time itself.
	_music.set_process(false)


func test_nothing_plays_before_the_first_press() -> void:
	_music.there = true
	_music.advance(1.0)
	assert_bool(_music.voice.playing).is_false()

	_press()
	_music.advance(1.0)

	assert_bool(_music.voice.playing).is_true()


func test_it_fades_in_and_out_in_two_seconds() -> void:
	_come()
	_music.advance(1.0)
	assert_float(_music.voice.volume_linear).is_equal_approx(0.5, 0.001)
	_music.advance(1.0)
	assert_float(_music.voice.volume_linear).is_equal_approx(1.0, 0.001)

	_music.there = false
	_music.advance(1.0)
	assert_float(_music.voice.volume_linear).is_equal_approx(0.5, 0.001)


func test_it_plays_on_for_a_few_seconds_after_the_player_left() -> void:
	_come()
	_music.there = false

	_music.advance(PlaceMusic.LINGER_SECONDS - 0.1)
	assert_bool(_music.voice.playing).is_true()

	_music.advance(0.2)
	assert_bool(_music.voice.playing).is_false()


func test_the_sound_button_stops_it() -> void:
	_come()

	_music.on = false
	_music.advance(0.1)

	assert_bool(_music.voice.playing).is_false()


func test_a_hidden_page_lowers_it_at_once() -> void:
	_come()
	_music.advance(PlaceMusic.CHANGE_SECONDS)

	_music.set_hidden(true)

	assert_float(_music.voice.volume_linear).is_equal_approx(FightMusic.LOWERED, 0.001)


func _come() -> void:
	_press()
	_music.there = true
	_music.advance(0.0)


func _press() -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = true
	_music._input(event)
