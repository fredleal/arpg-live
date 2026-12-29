extends GdUnitTestSuite
## The beat and the music of the marks test room.


func test_the_room_has_a_beat_of_half_a_beat_of_the_music() -> void:
	var simulation := _room()
	assert_int(simulation.beat_ticks).is_equal(15)


func test_warnings_of_the_waves_are_laid_on_a_beat() -> void:
	var simulation := _room()
	var laid: Array[int] = []
	for tick in 120:
		var before := simulation.waves.arenas[0].warnings.size()
		simulation.step()
		if simulation.waves.arenas[0].warnings.size() > before:
			laid.append(simulation.tick_count % 15)
	assert_array(laid).is_equal([0])


func test_the_hunted_layer_needs_five_hunters() -> void:
	var simulation := Simulation.new(1, Rect2(0, 0, 20, 20))
	var hero := simulation.add_actor(MarksRoom.HERO, Vector2(10, 10))
	for index in 5:
		assert_bool(MarksMusic.is_hunted(simulation)).is_false()
		var id := simulation.add_actor(MarksRoom.HERO.duplicate(), Vector2(index * 2, 2))
		simulation.hunt(id, hero)
	assert_bool(MarksMusic.is_hunted(simulation)).is_true()


func test_the_hunted_layer_ends_with_the_run() -> void:
	var simulation := Simulation.new(1, Rect2(0, 0, 20, 20))
	var hero := simulation.add_actor(MarksRoom.HERO, Vector2(10, 10))
	for index in 5:
		var id := simulation.add_actor(MarksRoom.HERO.duplicate(), Vector2(index * 2, 2))
		simulation.hunt(id, hero)
	simulation.actor(hero).health.apply_damage(1000)
	assert_bool(MarksMusic.is_hunted(simulation)).is_false()


func test_a_warning_laid_again_waits_for_the_beat() -> void:
	var simulation := _room()
	simulation.step()
	while simulation.waves.arenas[0].warnings.is_empty():
		simulation.step()
	var warning: Dictionary = simulation.waves.arenas[0].warnings[0]
	warning["due"] = simulation.tick_count + 1
	simulation.actor(Outcome.HERO).position = warning["at"]
	for tick in MarksRoom.BEAT_TICKS:
		simulation.step()
	var again: Dictionary = simulation.waves.arenas[0].warnings[0]
	assert_int((again["due"] - simulation.waves.arenas[0].plan.warning_ticks) % 15).is_equal(0)


func test_the_place_in_the_music_follows_the_ticks() -> void:
	# Eight beats of half a second.
	assert_float(MarksMusic.place(0)).is_equal(0.0)
	assert_float(MarksMusic.place(30)).is_equal_approx(0.5, 0.001)
	assert_float(MarksMusic.place(270)).is_equal_approx(0.5, 0.001)


func test_the_music_is_moved_only_when_it_is_off() -> void:
	assert_bool(MarksMusic.is_off(1.0, 1.05)).is_false()
	assert_bool(MarksMusic.is_off(1.0, 1.2)).is_true()
	# Around the end of the loop.
	assert_bool(MarksMusic.is_off(3.98, 0.02)).is_false()


func test_both_layers_are_of_the_same_length() -> void:
	var calm := MarksMusic.make(false)
	var hunted := MarksMusic.make(true)
	assert_float(calm.get_length()).is_equal_approx(4.0, 0.001)
	assert_float(hunted.get_length()).is_equal_approx(4.0, 0.001)


func test_the_second_layer_starts_silent() -> void:
	var music: MarksMusic = auto_free(MarksMusic.new())
	add_child(music)
	assert_float(music.layer().volume_linear).is_equal(0.0)


func test_a_hidden_page_holds_the_music() -> void:
	var music: MarksMusic = auto_free(MarksMusic.new())
	add_child(music)
	music.set_hidden(true)
	assert_bool(music.is_held()).is_true()


func _room() -> Simulation:
	var simulation := Simulation.new(1, MarksRoom.bounds())
	MarksRoom.set_up(simulation)
	return simulation
