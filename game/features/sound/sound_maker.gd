class_name SoundMaker
## Makes the sounds of a fight from numbers, so that no sound file enters the project.

enum Kind { HIT, PREPARE, DEATH, WIN, LOSE, HEAL, OPEN }

## The loudest a sample of each kind gets, of full volume. A fight plays at most one of each, and
## it is won or lost, and the exit opens instead of a death. So together they never pass full
## volume.
const PEAKS: Dictionary[Kind, float] = {
	Kind.HIT: 0.25,
	Kind.PREPARE: 0.15,
	Kind.DEATH: 0.2,
	Kind.WIN: 0.3,
	Kind.LOSE: 0.3,
	Kind.HEAL: 0.09,
	Kind.OPEN: 0.2,
}
## Samples per second.
const RATE := 22050
## Seconds a note takes to reach its volume, so that it does not click.
const ATTACK := 0.005
const NOISE_SEED := 1
## The notes of each kind, one after another: from hertz, to hertz, seconds, share of noise.
const NOTES: Dictionary[Kind, Array] = {
	Kind.HIT: [[190.0, 70.0, 0.09, 0.6]],
	Kind.PREPARE: [[220.0, 660.0, 0.3, 0.0]],
	Kind.DEATH: [[300.0, 55.0, 0.4, 0.25]],
	Kind.OPEN: [[196.0, 196.0, 0.15, 0.3], [262.0, 262.0, 0.15, 0.0], [392.0, 392.0, 0.5, 0.0]],
	Kind.HEAL: [[660.0, 660.0, 0.08, 0.0], [880.0, 990.0, 0.22, 0.0]],
	Kind.WIN: [[523.0, 523.0, 0.12, 0.0], [659.0, 659.0, 0.12, 0.0], [784.0, 784.0, 0.35, 0.0]],
	Kind.LOSE: [[392.0, 392.0, 0.18, 0.0], [311.0, 311.0, 0.18, 0.0], [196.0, 185.0, 0.45, 0.0]],
}


static func make(kind: Kind) -> AudioStreamWAV:
	# Its own generator: a sound must not take draws from the simulation.
	var noise := Rng.new(NOISE_SEED)
	var data := PackedByteArray()
	for note: Array in NOTES[kind]:
		data.append_array(note_data(note, PEAKS[kind], noise, RATE))
	var sound := AudioStreamWAV.new()
	sound.format = AudioStreamWAV.FORMAT_16_BITS
	sound.mix_rate = RATE
	sound.data = data
	return sound


## One note that fades out, as 16-bit samples, `rate` of them per second. `note` is as in `NOTES`.
static func note_data(note: Array, peak: float, noise: Rng, rate: int) -> PackedByteArray:
	var count := int(note[2] * rate)
	var data := PackedByteArray()
	data.resize(count * 2)
	var turns := 0.0
	for at in count:
		var done := float(at) / count
		turns += lerpf(note[0], note[1], done) / rate
		var wave := lerpf(sin(TAU * turns), noise.range_float(-1.0, 1.0), note[3])
		var volume := minf(1.0, at / (ATTACK * rate)) * (1.0 - done) * peak
		data.encode_s16(at * 2, int(wave * volume * 32767))
	return data
