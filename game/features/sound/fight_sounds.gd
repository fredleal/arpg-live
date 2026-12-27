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
	SimEvent.Kind.HEAVY_RAISE: SoundMaker.Kind.HEAVY_RAISE,
	SimEvent.Kind.HEAVY_READY: SoundMaker.Kind.HEAVY_READY,
	SimEvent.Kind.GUARD: SoundMaker.Kind.GUARD,
	SimEvent.Kind.PARRY: SoundMaker.Kind.PARRY,
	SimEvent.Kind.QUAKE: SoundMaker.Kind.QUAKE,
}
const HELD_KINDS: Array = [SoundMaker.Kind.HEAVY_RAISE, SoundMaker.Kind.HEAVY_READY]
## These use the player of the heal, so that they never add up with it nor cut off a warning.
const ON_THE_HEAL_VOICE: Array = HELD_KINDS + [SoundMaker.Kind.GUARD]
## By `Reaction.Effect`.
const KIND_OF_REACTION: Array[SoundMaker.Kind] = [
	SoundMaker.Kind.FREEZE,
	SoundMaker.Kind.JUMP,
	SoundMaker.Kind.STEAM,
	SoundMaker.Kind.STUNNED,
	SoundMaker.Kind.EXPLODE,
	SoundMaker.Kind.BURN
]
## The hit on a group and two skills use that voice too, and are heard instead of the hits.
const ON_THE_HIT_VOICE: Array = (
	KIND_OF_REACTION
	+ [SoundMaker.Kind.GROUP, SoundMaker.Kind.CRUSH, SoundMaker.Kind.PARRY, SoundMaker.Kind.QUAKE]
)
## Many equal sounds of one tick are one: one of them this many decibels under full, and each more
## this many louder, up to full.
const ALONE_DB := -3.0
const PER_MORE_DB := 1.0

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
## reactions and hits on a group use the player of the hit: they last longer than a tick and must
## not add up with it.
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


## `count` is how many of this kind happened in one tick.
func play(kind: SoundMaker.Kind, count := 0) -> void:
	if not _on or not _page_may_play() or _would_cut_a_reaction(kind):
		return
	# `stop` first: `max_polyphony` alone may leave the old sound of a browser playing.
	_voices[kind].stop()
	_voices[kind].stream = _streams[kind]
	_voices[kind].volume_db = loudness(count) if count else 0.0
	_voices[kind].play()
	started.emit(kind)


## Decibels under full for `count` equal sounds.
static func loudness(count: int) -> float:
	return minf(0.0, ALONE_DB + PER_MORE_DB * (count - 1))


## The shared ones come after the owner of their player in `SoundMaker.Kind`, so it is there.
func _make_voices() -> void:
	for kind: SoundMaker.Kind in SoundMaker.Kind.values():
		_streams[kind] = SoundMaker.make(kind)
		if kind in ON_THE_HIT_VOICE or kind in ON_THE_HEAL_VOICE:
			var on_hit := kind in ON_THE_HIT_VOICE
			_voices[kind] = _voices[SoundMaker.Kind.HIT if on_hit else SoundMaker.Kind.HEAL]
			continue
		var player := AudioStreamPlayer.new()
		player.stream = _streams[kind]
		add_child(player)
		_voices[kind] = player


func _would_cut_a_reaction(kind: SoundMaker.Kind) -> bool:
	var voice := _voices[kind]
	return kind == SoundMaker.Kind.HIT and voice.playing and voice.stream != _streams[kind]


## What the events of one tick sound like, and how many of each: many of one kind are one sound. One
## reaction is heard instead of the hits of its tick, so that all together stay under full volume.
static func kinds_of(events: Array[SimEvent]) -> Dictionary[SoundMaker.Kind, int]:
	var kinds: Dictionary[SoundMaker.Kind, int] = {}
	var reaction: Reaction = null
	for event: SimEvent in events:
		if KIND_OF.has(event.kind):
			kinds[KIND_OF[event.kind]] = kinds.get(KIND_OF[event.kind], 0) + 1
		elif event.kind == SimEvent.Kind.REACTION and reaction == null:
			reaction = event.reaction
	# An earthquake is heard instead of its hits.
	if kinds.has(SoundMaker.Kind.QUAKE):
		kinds.erase(SoundMaker.Kind.HIT)
	if reaction != null:
		kinds.erase(SoundMaker.Kind.HIT)
		kinds[KIND_OF_REACTION[reaction.effect]] = 0
	return kinds


func _hear(events: Array[SimEvent]) -> void:
	var kinds := kinds_of(events)
	var result := Outcome.of(_world.simulation, _hero_id)
	if not _over and result != Outcome.Result.ONGOING:
		if result == Outcome.Result.LOST:
			kinds[SoundMaker.Kind.LOSE] = 0
		elif not goes_on:
			kinds[SoundMaker.Kind.WIN] = 0
	_over = result != Outcome.Result.ONGOING
	_hear_exit(kinds)
	_hear_group(kinds, events)
	for kind in kinds:
		play(kind, kinds[kind])


## A hit on a group is heard instead of its hits, deeper. A reaction of this tick already took
## their place, and one that is still heard is not cut off.
func _hear_group(kinds: Dictionary[SoundMaker.Kind, int], events: Array[SimEvent]) -> void:
	var group := GroupHit.data_for(events, _hero_id)
	var reacting := _would_cut_a_reaction(SoundMaker.Kind.HIT)
	if group == null or reacting or not kinds.has(SoundMaker.Kind.HIT):
		return
	kinds.erase(SoundMaker.Kind.HIT)
	kinds[SoundMaker.Kind.CRUSH if group == GroupHit.CRUSH else SoundMaker.Kind.GROUP] = 0


## The exit that opens is heard instead of the death that opened it.
func _hear_exit(kinds: Dictionary[SoundMaker.Kind, int]) -> void:
	var shut := Outcome.is_shut(_world.simulation)
	if _shut and not shut:
		kinds.erase(SoundMaker.Kind.DEATH)
		kinds[SoundMaker.Kind.OPEN] = 0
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
