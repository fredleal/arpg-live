extends GdUnitTestSuite
## The music made in code: layers of one length that repeat without a click, the same every time.


func test_every_layer_loops_over_the_same_beats() -> void:
	var length := MusicMaker.BEATS * MusicMaker.beat_samples()

	for layer: MusicMaker.Layer in MusicMaker.Layer.values():
		var music := MusicMaker.make(layer)

		assert_int(music.data.size()).is_equal(length * 2)
		assert_int(music.loop_mode).is_equal(AudioStreamWAV.LOOP_FORWARD)
		assert_int(music.loop_begin).is_equal(0)
		assert_int(music.loop_end).is_equal(length)


func test_the_seam_has_no_click() -> void:
	for layer: MusicMaker.Layer in MusicMaker.Layer.values():
		var data := MusicMaker.make(layer).data

		var jump := absi(data.decode_s16(0) - data.decode_s16(data.size() - 2))

		# A thousandth of full volume.
		assert_int(jump).is_less_equal(33)


func test_every_layer_is_heard_and_stays_quiet() -> void:
	for layer: MusicMaker.Layer in MusicMaker.Layer.values():
		var data := MusicMaker.make(layer).data
		var loudest := 0
		for at in range(0, data.size(), 2):
			loudest = maxi(loudest, absi(data.decode_s16(at)))

		assert_int(loudest).is_greater(0)
		assert_int(loudest).is_less_equal(int(MusicMaker.PEAKS[layer] * 32767))


func test_the_same_layer_is_the_same_every_time() -> void:
	for layer: MusicMaker.Layer in MusicMaker.Layer.values():
		assert_array(MusicMaker.make(layer).data).is_equal(MusicMaker.make(layer).data)


func test_the_music_and_the_sounds_of_a_fight_stay_under_full_volume() -> void:
	var loudest := 0.0
	for layer: MusicMaker.Layer in MusicMaker.Layer.values():
		loudest += MusicMaker.PEAKS[layer]
	for kind: SoundMaker.Kind in SoundMaker.Kind.values():
		if kind == SoundMaker.Kind.WIN or kind == SoundMaker.Kind.LOSE:
			# Then the run is over and only the calm layer is left.
			continue
		# The exit opens instead of a death (`FightSounds`), and is not louder than one.
		if kind == SoundMaker.Kind.OPEN:
			continue
		# A reaction or group hit is heard instead of the hits, no louder than them (`FightSounds`).
		if kind in FightSounds.ON_THE_HIT_VOICE:
			continue
		# The charged attack shares the player of the warning, no louder than it.
		if kind in FightSounds.ON_THE_PREPARE_VOICE:
			continue
		loudest += SoundMaker.PEAKS[kind]

	assert_float(loudest).is_less_equal(1.0 + 0.0001)
