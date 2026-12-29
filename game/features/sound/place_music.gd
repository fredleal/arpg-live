class_name PlaceMusic
extends Node
## The music of one place: it fades in when the player comes and out when they leave, and plays on
## for a while, so that coming back does not start it again.

## Seconds from silent to full, and back.
const CHANGE_SECONDS := 2.0
## Seconds it goes on unheard after the player left.
const LINGER_SECONDS := 8.0

## Whether the player is in the place.
var there := false
## Whether the player wants sound.
var on := true
var voice := AudioStreamPlayer.new()

## A browser plays nothing before the first press.
var _pressed := false
var _hidden := false
var _level := 0.0
var _away_seconds := 0.0


func _init(piece: AudioStream) -> void:
	# It fades also while a menu pauses the tree.
	process_mode = Node.PROCESS_MODE_ALWAYS
	voice.stream = piece
	voice.volume_linear = 0.0
	add_child(voice)


func _process(delta: float) -> void:
	advance(delta)


func _input(event: InputEvent) -> void:
	if not _pressed and event.is_pressed():
		_pressed = true
		advance(0.0)


func advance(seconds: float) -> void:
	_away_seconds = 0.0 if there else _away_seconds + seconds
	if not (on and _pressed and (there or (voice.playing and _away_seconds < LINGER_SECONDS))):
		voice.stop()
		_level = 0.0
	elif not voice.playing:
		voice.play()
	if voice.playing:
		_level = move_toward(_level, 1.0 if there else 0.0, seconds / CHANGE_SECONDS)
	_set_volume()


## A hidden page draws no frames, so the volume changes at once.
func set_hidden(hidden: bool) -> void:
	_hidden = hidden
	_set_volume()


func _set_volume() -> void:
	voice.volume_linear = _level * (FightMusic.LOWERED if _hidden else 1.0)
