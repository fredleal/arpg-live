extends GdUnitTestSuite
## The sounds are made by code: short, different from each other, the same every time, and no
## louder than their peak.


func test_every_kind_is_a_short_mono_sound_up_to_its_peak() -> void:
	for kind: SoundMaker.Kind in SoundMaker.Kind.values():
		var sound := SoundMaker.make(kind)
		var loudest := 0
		for at in range(0, sound.data.size(), 2):
			loudest = maxi(loudest, absi(sound.data.decode_s16(at)))

		assert_int(sound.format).is_equal(AudioStreamWAV.FORMAT_16_BITS)
		assert_bool(sound.stereo).is_false()
		assert_float(sound.get_length()).is_between(0.05, 1.0)
		var peak := int(SoundMaker.PEAKS[kind] * 32767)
		assert_int(loudest).is_between(int(peak * 0.5), peak)


func test_a_kind_sounds_the_same_every_time() -> void:
	for kind: SoundMaker.Kind in SoundMaker.Kind.values():
		assert_array(SoundMaker.make(kind).data).is_equal(SoundMaker.make(kind).data)


func test_the_kinds_sound_different() -> void:
	var seen: Array[PackedByteArray] = []
	for kind: SoundMaker.Kind in SoundMaker.Kind.values():
		var data := SoundMaker.make(kind).data
		assert_bool(data in seen).is_false()
		seen.append(data)
