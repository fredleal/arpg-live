class_name ChurchMusic
extends Node
## The recorded music of the church in the published game, in place of the generated layers of a
## fight but for the heartbeat. It only listens; `ChurchScore` says what is heard.

const PIECES: Array[AudioStream] = [
	preload("res://features/sound/church_theme.ogg"),
	preload("res://features/sound/church_floor_2.ogg"),
	preload("res://features/sound/church_floor_3.ogg"),
	preload("res://features/sound/church_drums.ogg"),
	preload("res://features/sound/church_boss.ogg"),
]
const ENDS: Dictionary[ChurchScore.End, AudioStream] = {
	ChurchScore.End.WIN: preload("res://features/sound/church_win.ogg"),
	ChurchScore.End.DEATH: preload("res://features/sound/church_death.ogg"),
}
## Of full volume, so that the sounds of a fight stay in front.
const VOLUME := 0.55
## What is left of it while the warning of an attack sounds.
const DUCKED := 0.3
const DUCK_SECONDS := 0.6
## Seconds to silent, short enough to leave a silence before the boss.
const OUT_SECONDS := 1.0

@export var world: World
@export var sounds: FightSounds
@export var title: TitleMusic

var score := ChurchScore.new()

## A browser plays nothing before the first press.
var _pressed := false
var _hidden := false
var _inside := false
var _duck_seconds := 0.0
var _hunting := 0
var _voices: Array[AudioStreamPlayer] = []
var _levels: Array[float] = []
var _end_voice := AudioStreamPlayer.new()
var _ended := ChurchScore.End.NONE


func _ready() -> void:
	# It fades also while a menu pauses the tree.
	process_mode = Node.PROCESS_MODE_ALWAYS
	for piece: AudioStream in PIECES:
		var player := AudioStreamPlayer.new()
		player.stream = piece
		add_child(player)
		_voices.append(player)
		_levels.append(0.0)
	add_child(_end_voice)
	sounds.music().recorded = true
	sounds.music().hidden_changed.connect(_set_hidden)
	world.ticked.connect(hear)


func _process(delta: float) -> void:
	advance(delta)


func _input(event: InputEvent) -> void:
	if event.is_pressed():
		_pressed = true


func voice(part: ChurchScore.Part) -> AudioStreamPlayer:
	return _voices[part]


func advance(seconds: float) -> void:
	_duck_seconds = maxf(_duck_seconds - seconds, 0.0)
	_follow_run(seconds)
	if not (sounds.is_on() and _pressed):
		_stop()
		return
	var inside := not title.music.there
	if inside and not _inside:
		_enter()
	_inside = inside
	for part: int in ChurchScore.Part.values():
		_fade(part, score.volume(part) if inside else 0.0, seconds)
	_play_end()
	_set_volumes()


func hear(events: Array[SimEvent]) -> void:
	if sounds.hero_id() == 0:
		return
	_hunting = ChurchScore.hunters(world.simulation, sounds.hero_id())
	for event: SimEvent in events:
		if event.kind == SimEvent.Kind.PREPARE and event.actor != sounds.hero_id():
			_duck_seconds = DUCK_SECONDS
			_set_volumes()


func _follow_run(seconds: float) -> void:
	var hero := sounds.hero_id()
	if hero == 0:
		return
	var result := Outcome.of(world.simulation, hero)
	score.floor_number = sounds.floor_number
	score.end = ChurchScore.end_of(result, sounds.goes_on)
	var at_boss := BossRules.fighting_guard(world.simulation, hero) != null
	score.advance(_hunting, at_boss, 0.0 if _is_paused() else seconds)


## The floors and the drums start in one frame, so that they share their beat, where the guitar of
## the town is: it is the same piece.
func _enter() -> void:
	var town := title.music.voice
	var from := town.get_playback_position() if town.playing else 0.0
	for part: int in ChurchScore.WITH_THE_FLOOR:
		_voices[part].play(from)


## The piece of the boss begins anew each time.
func _fade(part: int, to: float, seconds: float) -> void:
	if part == ChurchScore.Part.BOSS and to > 0.0 and not _voices[part].playing:
		_voices[part].play()
	var duration := PlaceMusic.CHANGE_SECONDS if to > 0.0 else OUT_SECONDS
	_levels[part] = move_toward(_levels[part], to, seconds / duration)
	if part == ChurchScore.Part.BOSS and to == 0.0 and _levels[part] == 0.0:
		_voices[part].stop()


func _play_end() -> void:
	var end := score.end if _inside else ChurchScore.End.NONE
	if end == ChurchScore.End.NONE:
		_end_voice.stop()
	elif end != _ended:
		_end_voice.stream = ENDS[end]
		_end_voice.play()
	_ended = end


## The pause menu stops the tree, and the run can stop on its own.
func _is_paused() -> bool:
	return get_tree().paused or world.paused


func _set_volumes() -> void:
	var quiet := (
		_hidden or get_tree().paused or (_is_paused() and score.end == ChurchScore.End.NONE)
	)
	var full := VOLUME * (FightMusic.LOWERED if quiet else 1.0)
	full *= DUCKED if _duck_seconds > 0.0 else 1.0
	for part: int in _voices.size():
		_voices[part].volume_linear = _levels[part] * full
	_end_voice.volume_linear = full


func _stop() -> void:
	_inside = false
	_levels.fill(0.0)
	for player: AudioStreamPlayer in _voices:
		player.stop()
	_end_voice.stop()


## A hidden page draws no frames, so the volume changes at once.
func _set_hidden(hidden: bool) -> void:
	_hidden = hidden
	_set_volumes()
