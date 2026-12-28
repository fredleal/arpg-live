class_name MarksMusic
extends Node
## The music of the marks test room, 120 beats a minute, placed by the ticks of the run: a drum and
## a bass, and a second layer while enough enemies hunt the hero. It only listens.

const RATE := 11000
const BEAT_SAMPLES := 5500
const BEATS := 8
## Seconds of one loop.
const LENGTH := float(BEATS * BEAT_SAMPLES) / RATE
const HUNTERS := 5
## Seconds off the beat before the music is moved back, and without a tick before it stops.
const DRIFT := 0.08
const STILL := 0.1
const PEAK := 0.11
const SEED := 419

## Whether the player wants sound.
var on := true

var _world: World
var _base := AudioStreamPlayer.new()
var _layer := AudioStreamPlayer.new()
var _tick := 0
var _still := 0.0
## A browser plays nothing before the first press.
var _pressed := false


func _ready() -> void:
	_base.stream = make(false)
	_layer.stream = make(true)
	for player: AudioStreamPlayer in [_base, _layer]:
		add_child(player)


func follow(world: World) -> void:
	_world = world


func _input(event: InputEvent) -> void:
	_pressed = _pressed or event.is_pressed()


func _process(delta: float) -> void:
	if _world == null:
		return
	var tick := _world.simulation.tick_count
	_still = 0.0 if tick != _tick else _still + delta
	_tick = tick
	if not (on and _pressed):
		_base.stop()
		_layer.stop()
		return
	var wanted := place(tick)
	var hunted := is_hunted(_world.simulation)
	_layer.volume_linear = move_toward(_layer.volume_linear, float(hunted), delta * 2.0)
	for player: AudioStreamPlayer in [_base, _layer]:
		_keep(player, wanted)


## Plays `player` at `wanted`, or holds it while no tick goes by.
func _keep(player: AudioStreamPlayer, wanted: float) -> void:
	var held := _still > STILL
	player.stream_paused = held
	if held:
		return
	if not player.playing:
		player.play(wanted)
	elif is_off(player.get_playback_position() + AudioServer.get_time_since_last_mix(), wanted):
		player.seek(wanted)


## Seconds into the loop at which the music belongs on `tick`.
static func place(tick: int) -> float:
	return fmod(float(tick) / Simulation.TICKS_PER_SECOND, LENGTH)


## Whether the music is too far from where it belongs, also across the end of the loop.
static func is_off(at: float, wanted: float) -> bool:
	var apart := fposmod(at - wanted, LENGTH)
	return minf(apart, LENGTH - apart) > DRIFT


static func is_hunted(simulation: Simulation) -> bool:
	var hunters := 0
	for each: SimActor in simulation.near.living:
		hunters += int(each.prey == Outcome.HERO)
	return hunters >= HUNTERS


## A drum on each beat and a low note between two; the second layer is four quick notes a beat.
static func make(second: bool) -> AudioStreamWAV:
	var rng := Rng.new(SEED)
	var data := PackedByteArray()
	for beat in BEATS:
		if second:
			for note in 4:
				var hertz := [440.0, 523.3, 659.3, 523.3][(note + beat) % 4] as float
				data.append_array(_slot([hertz, hertz, 0.08, 0.1], BEAT_SAMPLES / 4, rng))
		else:
			var bass := [110.0, 110.0, 130.8, 98.0][beat / 2] as float
			data.append_array(_slot([120.0, 45.0, 0.15, 0.2], BEAT_SAMPLES / 2, rng))
			data.append_array(_slot([bass, bass, 0.2, 0.0], BEAT_SAMPLES / 2, rng))
	var music := AudioStreamWAV.new()
	music.format = AudioStreamWAV.FORMAT_16_BITS
	music.mix_rate = RATE
	music.data = data
	music.loop_mode = AudioStreamWAV.LOOP_FORWARD
	music.loop_end = data.size() / 2
	return music


## A note and the silence after it, `length` samples long together.
static func _slot(note: Array, length: int, rng: Rng) -> PackedByteArray:
	var data := SoundMaker.note_data(note, PEAK, rng, RATE)
	var silence := PackedByteArray()
	silence.resize(length * 2 - data.size())
	silence.fill(0)
	data.append_array(silence)
	return data
