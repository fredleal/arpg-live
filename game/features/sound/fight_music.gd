class_name FightMusic
extends Node
## The music under a fight: layers that loop together and fade in and out. It only listens.

signal hidden_changed(hidden: bool)

## Ticks without a hit or a prepared attack until a fight is over.
const FIGHT_TICKS := 180
## The hero's health is low at this part of the maximum, or less.
const LOW_PART := 3
## What is left of the volume while the game is paused or hidden.
const LOWERED := 0.3
const FADE_SECONDS := 1.2

## The published game has recorded music in place of the calm and the fight layers.
var recorded := false

var _world: World
var _hero_id: int
var _fight_ticks := 0
## Both are found once per tick, so that a frame only compares.
var _fighting := false
var _low := false
var _on := true
## A browser plays nothing before the first press.
var _pressed := false
var _hidden := false
## The player is in another place, which has its own music.
var _away := false
var _voices: Dictionary[MusicMaker.Layer, AudioStreamPlayer] = {}
var _levels: Dictionary[MusicMaker.Layer, float] = {}
var _fades: Dictionary[MusicMaker.Layer, Tween] = {}
## Kept, because the browser drops a callback that nothing references.
var _page_call: JavaScriptObject


func _ready() -> void:
	for layer: MusicMaker.Layer in MusicMaker.Layer.values():
		var player := AudioStreamPlayer.new()
		player.stream = MusicMaker.make(layer)
		player.volume_linear = 0.0
		add_child(player)
		_voices[layer] = player
		_levels[layer] = 0.0
	update()
	if OS.has_feature("web"):
		_listen_to_the_page()


func _process(_delta: float) -> void:
	update()


func _input(event: InputEvent) -> void:
	if not _pressed and event.is_pressed():
		_pressed = true
		_start()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		set_hidden(true)
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN:
		set_hidden(false)


## Call it again for each new fight.
func follow(world: World, hero_id: int) -> void:
	_world = world
	_hero_id = hero_id
	_fight_ticks = 0
	_fighting = false
	_low = false
	if not _world.ticked.is_connected(_hear):
		_world.ticked.connect(_hear)


func set_on(on: bool) -> void:
	_on = on
	_start()


## A hidden page draws no frames, so the volume changes at once, without a fade.
func set_hidden(hidden: bool) -> void:
	_hidden = hidden
	update(0.0)
	hidden_changed.emit(hidden)


## Fades all layers out while the player is elsewhere, also under a menu that pauses the tree.
func set_away(away: bool) -> void:
	if away == _away:
		return
	_away = away
	# A paused tree was silent already: the fight must not be heard again to fade it out.
	update(0.0 if away and get_tree().paused else PlaceMusic.CHANGE_SECONDS)
	process_mode = Node.PROCESS_MODE_ALWAYS if away else Node.PROCESS_MODE_INHERIT


func voice(layer: MusicMaker.Layer) -> AudioStreamPlayer:
	return _voices[layer]


## The part of its full volume that a layer has, or is fading to.
func level(layer: MusicMaker.Layer) -> float:
	return _levels[layer]


## Fades each layer to what the game asks for now.
func update(seconds: float = FADE_SECONDS) -> void:
	var paused := _world != null and _world.paused
	var full := LOWERED if paused or _hidden else 1.0
	if _away:
		full = 0.0
	_fade(MusicMaker.Layer.CALM, 0.0 if recorded else full, seconds)
	_fade(MusicMaker.Layer.FIGHT, full if _fighting and not recorded else 0.0, seconds)
	_fade(MusicMaker.Layer.LOW, full if _low else 0.0, seconds)


func _is_running() -> bool:
	return Outcome.of(_world.simulation, _hero_id) == Outcome.Result.ONGOING


func _is_low() -> bool:
	var health := _world.simulation.actor(_hero_id).health
	return health.current * LOW_PART <= health.maximum


func _hear(events: Array[SimEvent]) -> void:
	_fight_ticks = maxi(_fight_ticks - 1, 0)
	for event: SimEvent in events:
		if event.kind == SimEvent.Kind.HIT or event.kind == SimEvent.Kind.PREPARE:
			_fight_ticks = FIGHT_TICKS
	var running := _is_running()
	_fighting = running and _fight_ticks > 0
	_low = running and _is_low()


func _fade(layer: MusicMaker.Layer, to: float, seconds: float) -> void:
	# At once also ends a fade that is on the way to the same level.
	if is_equal_approx(_levels[layer], to) and seconds > 0.0:
		return
	_levels[layer] = to
	if _fades.has(layer):
		_fades[layer].kill()
	if seconds > 0.0:
		_fades[layer] = create_tween()
		_fades[layer].tween_property(_voices[layer], "volume_linear", to, seconds)
	else:
		_voices[layer].volume_linear = to


## Starts all layers in one frame, so that they share their beat, or stops all.
func _start() -> void:
	for player: AudioStreamPlayer in _voices.values():
		if not _on:
			player.stop()
		elif _pressed and not player.playing:
			player.play()


func _listen_to_the_page() -> void:
	var page := JavaScriptBridge.get_interface("document")
	_page_call = JavaScriptBridge.create_callback(
		func(_args: Array) -> void: set_hidden(bool(page.hidden))
	)
	page.addEventListener("visibilitychange", _page_call)
