class_name FightSounds
extends Node
## Lets a fight be heard, with its music, and shows the button that turns both off. It only listens.

## A sound began. Nothing begins while the sound is off.
signal started(kind: SoundMaker.Kind)

const KIND_OF: Dictionary[SimEvent.Kind, SoundMaker.Kind] = {
	SimEvent.Kind.HIT: SoundMaker.Kind.HIT,
	SimEvent.Kind.PREPARE: SoundMaker.Kind.PREPARE,
	SimEvent.Kind.DEATH: SoundMaker.Kind.DEATH,
	SimEvent.Kind.HEAL: SoundMaker.Kind.HEAL,
}
## By `Reaction.Effect`, and last the burst of light.
const KIND_OF_REACTION: Array[SoundMaker.Kind] = [
	SoundMaker.Kind.FREEZE,
	SoundMaker.Kind.JUMP,
	SoundMaker.Kind.STEAM,
	SoundMaker.Kind.STUNNED,
	SoundMaker.Kind.EXPLODE,
	SoundMaker.Kind.BURN,
	SoundMaker.Kind.LIGHT,
]

## Tests use another file, so that they keep the choice of the player.
var choice_path := SoundChoice.PATH
## Whether winning this fight ends nothing, as on a floor with another one below: no sound of a win.
var goes_on := false

var _world: World
var _hero_id: int
var _over := false
var _shut := false
var _on := true
## One player per kind, so that a sound that comes again starts over instead of adding up. The
## reactions use the player of the hit: they last longer than a tick and must not add up with it.
var _voices: Dictionary[SoundMaker.Kind, AudioStreamPlayer] = {}
var _streams: Dictionary[SoundMaker.Kind, AudioStreamWAV] = {}

@onready var _button: Button = $Buttons/Sound
@onready var _music: FightMusic = $Music


func _ready() -> void:
	_make_voices()
	_on = SoundChoice.is_on(choice_path)
	_music.set_on(_on)
	_button.pressed.connect(_toggle)
	_show_choice()


## The options can change the language while this runs.
func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_show_choice()


## Call it again for each new fight.
func follow(world: World, hero_id: int) -> void:
	_world = world
	_hero_id = hero_id
	_over = false
	_shut = Outcome.is_shut(world.simulation)
	_music.follow(world, hero_id)
	if not _world.ticked.is_connected(_hear):
		_world.ticked.connect(_hear)


func voice(kind: SoundMaker.Kind) -> AudioStreamPlayer:
	return _voices[kind]


func play(kind: SoundMaker.Kind) -> void:
	if not _on or not _page_may_play() or _would_cut_a_reaction(kind):
		return
	# `stop` first: `max_polyphony` alone may leave the old sound of a browser playing.
	_voices[kind].stop()
	_voices[kind].stream = _streams[kind]
	_voices[kind].play()
	started.emit(kind)


## `KIND_OF_REACTION` comes after the hit in `SoundMaker.Kind`, so its player is there.
func _make_voices() -> void:
	for kind: SoundMaker.Kind in SoundMaker.Kind.values():
		_streams[kind] = SoundMaker.make(kind)
		if kind in KIND_OF_REACTION:
			_voices[kind] = _voices[SoundMaker.Kind.HIT]
			continue
		var player := AudioStreamPlayer.new()
		player.stream = _streams[kind]
		add_child(player)
		_voices[kind] = player


func _would_cut_a_reaction(kind: SoundMaker.Kind) -> bool:
	var voice := _voices[kind]
	return kind == SoundMaker.Kind.HIT and voice.playing and voice.stream != _streams[kind]


## What the events of one tick sound like, as a set: many of one kind are one sound. One reaction
## is heard instead of the hits of its tick, so that all together stay under full volume.
static func kinds_of(events: Array[SimEvent]) -> Dictionary[SoundMaker.Kind, bool]:
	var kinds: Dictionary[SoundMaker.Kind, bool] = {}
	var reaction: Reaction = null
	for event: SimEvent in events:
		if KIND_OF.has(event.kind):
			kinds[KIND_OF[event.kind]] = true
		elif event.kind == SimEvent.Kind.REACTION and reaction == null:
			reaction = event.reaction
	if reaction != null:
		kinds.erase(SoundMaker.Kind.HIT)
		kinds[KIND_OF_REACTION[reaction.effect]] = true
	if events.any(func(each: SimEvent) -> bool: return each.kind == SimEvent.Kind.LIGHT):
		_hear_light(kinds)
	return kinds


## It is heard instead of all that it does, and of a reaction of the same tick.
static func _hear_light(kinds: Dictionary[SoundMaker.Kind, bool]) -> void:
	for kind: SoundMaker.Kind in KIND_OF_REACTION + [SoundMaker.Kind.HIT, SoundMaker.Kind.HEAL]:
		kinds.erase(kind)
	kinds[SoundMaker.Kind.LIGHT] = true


func _hear(events: Array[SimEvent]) -> void:
	var kinds := kinds_of(events)
	var result := Outcome.of(_world.simulation, _hero_id)
	if not _over and result != Outcome.Result.ONGOING:
		if result == Outcome.Result.LOST:
			kinds[SoundMaker.Kind.LOSE] = true
		elif not goes_on:
			kinds[SoundMaker.Kind.WIN] = true
	_over = result != Outcome.Result.ONGOING
	_hear_exit(kinds)
	for kind in kinds:
		play(kind)


## The exit that opens is heard instead of the death that opened it.
func _hear_exit(kinds: Dictionary[SoundMaker.Kind, bool]) -> void:
	var shut := Outcome.is_shut(_world.simulation)
	if _shut and not shut:
		kinds.erase(SoundMaker.Kind.DEATH)
		kinds[SoundMaker.Kind.OPEN] = true
	_shut = shut


func _toggle() -> void:
	_on = not _on
	SoundChoice.keep(choice_path, _on)
	_music.set_on(_on)
	if not _on:
		for player: AudioStreamPlayer in _voices.values():
			player.stop()
	_show_choice()


func _show_choice() -> void:
	_button.text = tr("SOUND_ON") if _on else tr("SOUND_OFF")


## A browser plays nothing before the first tap or key, and would play late what it was given
## until then.
func _page_may_play() -> bool:
	if not OS.has_feature("web"):
		return true
	var script := "navigator.userActivation ? navigator.userActivation.hasBeenActive : true"
	return bool(JavaScriptBridge.eval(script, true))
