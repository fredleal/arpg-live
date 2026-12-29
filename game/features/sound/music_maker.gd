class_name MusicMaker
## Makes the layers of the music from numbers, like `SoundMaker`. All have the same length and
## tempo, so that they stay on the same beat while each fades in and out.

enum Layer { CALM, FIGHT, LOW }

## Samples per second: half of the sounds', which halves the time to make it.
const RATE := 11025
const BEATS_PER_MINUTE := 100
## Beats of a layer until it repeats.
const BEATS := 16
const PEAKS: Dictionary[Layer, float] = {Layer.CALM: 0.05, Layer.FIGHT: 0.12, Layer.LOW: 0.13}
## Its own seed, so that the music takes no draws from the simulation.
const SEED := 191
## Hertz of the notes of the calm melody, a minor scale of five notes without the fourth.
const SCALE: Array[float] = [220.0, 261.6, 329.6, 392.0]
const CALM_BEATS_PER_NOTE := 2


static func beat_samples() -> int:
	return RATE * 60 / BEATS_PER_MINUTE


static func make(layer: Layer) -> AudioStreamWAV:
	var rng := Rng.new(SEED)
	var data := PackedByteArray()
	match layer:
		Layer.CALM:
			data = _melody(rng)
		Layer.FIGHT:
			# A drum on the beat and a short hiss between two.
			var half := beat_samples() / 2
			var beat := slot([110.0, 45.0, 0.15, 0.2], half, PEAKS[layer], rng)
			var hiss := [440.0, 440.0, 0.05, 1.0]
			beat.append_array(slot(hiss, beat_samples() - half, PEAKS[layer], rng))
			data = _repeated(beat, BEATS)
		Layer.LOW:
			# A heartbeat: two thuds and a rest.
			var half := beat_samples() / 2
			var heart := slot([90.0, 50.0, 0.18, 0.0], half, PEAKS[layer], rng)
			var rest := 2 * beat_samples() - half
			heart.append_array(slot([80.0, 45.0, 0.18, 0.0], rest, PEAKS[layer], rng))
			data = _repeated(heart, BEATS / 2)
	return looping(data)


static func _melody(rng: Rng) -> PackedByteArray:
	# Each pitch is made once and copied: copies cost almost nothing.
	var notes: Dictionary[float, PackedByteArray] = {}
	var data := PackedByteArray()
	for at in BEATS / CALM_BEATS_PER_NOTE:
		var hertz := SCALE[rng.range_int(0, SCALE.size() - 1)]
		if not notes.has(hertz):
			var seconds := CALM_BEATS_PER_NOTE * 60.0 / BEATS_PER_MINUTE
			var note := [hertz, hertz, seconds, 0.0]
			var length := CALM_BEATS_PER_NOTE * beat_samples()
			notes[hertz] = slot(note, length, PEAKS[Layer.CALM], rng)
		data.append_array(notes[hertz])
	return data


## A note and the silence after it, `length` samples long together.
static func slot(note: Array, length: int, peak: float, rng: Rng, rate := RATE) -> PackedByteArray:
	var data := SoundMaker.note_data(note, peak, rng, rate)
	# New bytes are not zeroed by `resize`, so the silence is filled on its own.
	var silence := PackedByteArray()
	silence.resize(length * 2 - data.size())
	silence.fill(0)
	data.append_array(silence)
	return data


static func _repeated(part: PackedByteArray, times: int) -> PackedByteArray:
	var data := PackedByteArray()
	for time in times:
		data.append_array(part)
	return data


static func looping(data: PackedByteArray, rate := RATE) -> AudioStreamWAV:
	var music := AudioStreamWAV.new()
	music.format = AudioStreamWAV.FORMAT_16_BITS
	music.mix_rate = rate
	music.data = data
	music.loop_mode = AudioStreamWAV.LOOP_FORWARD
	music.loop_end = data.size() / 2
	return music
