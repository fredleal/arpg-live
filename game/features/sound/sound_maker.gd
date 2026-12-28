class_name SoundMaker
## Makes the sounds of a fight from numbers, so that no sound file enters the project.

enum Kind {
	HIT,
	PREPARE,
	DEATH,
	WIN,
	LOSE,
	HEAL,
	OPEN,
	FREEZE,
	JUMP,
	STEAM,
	STUNNED,
	EXPLODE,
	BURN,
	GROUP,
	CRUSH,
	HEAVY_RAISE,
	HEAVY_READY,
	CHAIN,
	SPIN,
	GUARD,
	PARRY,
	QUAKE,
	VORTEX,
	WAVE,
	BLINK,
	METEOR,
	IMPACT,
	BURNING,
	SNARE,
	VOLLEY,
	LEAP,
	RAIN,
}

## What is heard of each kind of event.
const OF_EVENT: Dictionary[SimEvent.Kind, Kind] = {
	SimEvent.Kind.HIT: Kind.HIT,
	SimEvent.Kind.PREPARE: Kind.PREPARE,
	SimEvent.Kind.DEATH: Kind.DEATH,
	SimEvent.Kind.HEAL: Kind.HEAL,
	SimEvent.Kind.HEAVY_RAISE: Kind.HEAVY_RAISE,
	SimEvent.Kind.HEAVY_READY: Kind.HEAVY_READY,
	SimEvent.Kind.CHAIN: Kind.CHAIN,
	SimEvent.Kind.SPIN: Kind.SPIN,
	SimEvent.Kind.GUARD: Kind.GUARD,
	SimEvent.Kind.PARRY: Kind.PARRY,
	SimEvent.Kind.QUAKE: Kind.QUAKE,
	SimEvent.Kind.SNARE: Kind.SNARE,
	SimEvent.Kind.VOLLEY: Kind.VOLLEY,
	SimEvent.Kind.LEAP: Kind.LEAP,
	SimEvent.Kind.RAIN: Kind.RAIN,
}
## The sounds of the spells, in the order of `SimEvent.Spell`.
const SPELLS: Array = [Kind.VORTEX, Kind.WAVE, Kind.BLINK, Kind.METEOR, Kind.IMPACT, Kind.BURNING]
## The charged attack and the skills of the hero.
const OF_THE_HERO: Array = (
	[Kind.HEAVY_RAISE, Kind.HEAVY_READY, Kind.CHAIN, Kind.SPIN, Kind.GUARD]
	+ [Kind.SNARE, Kind.VOLLEY, Kind.LEAP, Kind.RAIN]
	+ SPELLS
)

## By `Reaction.Effect`.
const OF_REACTION: Array[Kind] = [
	Kind.FREEZE,
	Kind.JUMP,
	Kind.STEAM,
	Kind.STUNNED,
	Kind.EXPLODE,
	Kind.BURN,
]

## The loudest a sample of each kind gets, of full volume. A fight plays at most one of each, and
## it is won or lost, the exit opens instead of a death, and the reactions and hits on a group
## share the player of the hit, so that one of them is heard instead of it. The charged attack and
## the skills of the hero share the player of the heal. So together they never pass full volume.
const PEAKS: Dictionary[Kind, float] = {
	Kind.HIT: 0.25,
	Kind.PREPARE: 0.15,
	Kind.DEATH: 0.2,
	Kind.WIN: 0.3,
	Kind.LOSE: 0.3,
	Kind.HEAL: 0.09,
	Kind.OPEN: 0.2,
	Kind.FREEZE: 0.2,
	Kind.JUMP: 0.2,
	Kind.STEAM: 0.2,
	Kind.STUNNED: 0.2,
	Kind.EXPLODE: 0.25,
	Kind.BURN: 0.2,
	Kind.GROUP: 0.25,
	Kind.CRUSH: 0.25,
	Kind.HEAVY_RAISE: 0.08,
	Kind.HEAVY_READY: 0.09,
	Kind.CHAIN: 0.09,
	Kind.SPIN: 0.09,
	Kind.GUARD: 0.09,
	Kind.PARRY: 0.25,
	Kind.QUAKE: 0.25,
	Kind.VORTEX: 0.09,
	Kind.WAVE: 0.09,
	Kind.BLINK: 0.09,
	Kind.METEOR: 0.09,
	Kind.IMPACT: 0.09,
	Kind.BURNING: 0.05,
	Kind.SNARE: 0.09,
	Kind.VOLLEY: 0.09,
	Kind.LEAP: 0.08,
	Kind.RAIN: 0.09,
}
## Samples per second.
const RATE := 22050
## Seconds a note takes to reach its volume, so that it does not click.
const ATTACK := 0.005
const NOISE_SEED := 1
## The notes of each kind, one after another: from hertz, to hertz, seconds, share of noise.
const NOTES: Dictionary[Kind, Array] = {
	Kind.HIT: [[190.0, 70.0, 0.09, 0.6]],
	# A swirl, a cold rush, a pop, a long whistle down, a thud and a crackle.
	Kind.VORTEX: [[220.0, 440.0, 0.2, 0.3], [440.0, 180.0, 0.3, 0.3]],
	Kind.WAVE: [[2000.0, 700.0, 0.3, 0.8]],
	Kind.BLINK: [[400.0, 1600.0, 0.1, 0.1], [1600.0, 800.0, 0.08, 0.1]],
	Kind.METEOR: [[1200.0, 200.0, 0.75, 0.2]],
	Kind.IMPACT: [[90.0, 30.0, 0.5, 0.8]],
	Kind.BURNING: [[300.0, 150.0, 0.12, 0.9]],
	# A low tone that rises for as long as it is held up, and two bright notes when it is ready.
	Kind.HEAVY_RAISE: [[110.0, 330.0, 0.6, 0.15]],
	# A snap that shuts, three strings, a rush of air and a long hiss.
	Kind.SNARE: [[600.0, 90.0, 0.12, 0.4], [90.0, 60.0, 0.15, 0.1]],
	Kind.VOLLEY: [[520.0, 260.0, 0.05, 0.2], [620.0, 310.0, 0.05, 0.2], [720.0, 360.0, 0.08, 0.2]],
	Kind.LEAP: [[150.0, 600.0, 0.18, 0.7]],
	Kind.RAIN: [[900.0, 200.0, 0.5, 0.8]],
	Kind.HEAVY_READY: [[988.0, 988.0, 0.07, 0.0], [1319.0, 1319.0, 0.2, 0.0]],
	# Links that clink as they fly out and are pulled back, and a whoosh for each hit of the spin.
	Kind.CHAIN: [[900.0, 500.0, 0.05, 0.5], [700.0, 1100.0, 0.05, 0.5], [500.0, 200.0, 0.14, 0.6]],
	Kind.SPIN: [[200.0, 480.0, 0.16, 0.75]],
	Kind.GROUP: [[130.0, 45.0, 0.16, 0.5]],
	Kind.CRUSH: [[95.0, 30.0, 0.26, 0.5]],
	Kind.PREPARE: [[220.0, 660.0, 0.3, 0.0]],
	Kind.DEATH: [[300.0, 55.0, 0.4, 0.25]],
	Kind.OPEN: [[196.0, 196.0, 0.15, 0.3], [262.0, 262.0, 0.15, 0.0], [392.0, 392.0, 0.5, 0.0]],
	Kind.HEAL: [[660.0, 660.0, 0.08, 0.0], [880.0, 990.0, 0.22, 0.0]],
	Kind.WIN: [[523.0, 523.0, 0.12, 0.0], [659.0, 659.0, 0.12, 0.0], [784.0, 784.0, 0.35, 0.0]],
	Kind.LOSE: [[392.0, 392.0, 0.18, 0.0], [311.0, 311.0, 0.18, 0.0], [196.0, 185.0, 0.45, 0.0]],
	# Glass, a zap, a hiss, a wobble, a boom and a crackle.
	Kind.FREEZE: [[1760.0, 1568.0, 0.07, 0.1], [2349.0, 2093.0, 0.25, 0.05]],
	Kind.JUMP: [[300.0, 1800.0, 0.07, 0.3], [1500.0, 500.0, 0.05, 0.3], [700.0, 2200.0, 0.09, 0.3]],
	Kind.STEAM: [[900.0, 400.0, 0.5, 0.95]],
	Kind.STUNNED: [[440.0, 330.0, 0.1, 0.0], [440.0, 330.0, 0.1, 0.0], [440.0, 220.0, 0.2, 0.0]],
	Kind.EXPLODE: [[140.0, 35.0, 0.5, 0.7]],
	# A short swish of the blade, a ring of steel and a long rumble.
	Kind.GUARD: [[500.0, 900.0, 0.12, 0.35]],
	Kind.PARRY: [[1960.0, 1960.0, 0.04, 0.4], [1480.0, 1400.0, 0.35, 0.05]],
	Kind.QUAKE: [[70.0, 40.0, 0.2, 0.8], [55.0, 25.0, 0.6, 0.6]],
	Kind.BURN: [[120.0, 240.0, 0.1, 0.8], [200.0, 90.0, 0.08, 0.6], [150.0, 320.0, 0.25, 0.8]],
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
