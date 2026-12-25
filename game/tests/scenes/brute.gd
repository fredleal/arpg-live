extends "res://tests/scenes/hero.gd"
## The hero against the brute. It opens paused while the brute prepares: tap to go on, and tap the
## floor to step out of the warning.

const BRUTE_STATS: ActorStats = preload("res://features/brute/brute.tres")
## Meters from the hero, within the reach of the brute.
const BRUTE_AWAY := Vector2(1.4, -1.4)
## Ticks the scene runs before it pauses: most of the preparation.
const OPENING_TICKS := 32

var _hero_id: int
var _brute_id: int

@onready var _effects: CombatEffects = $CombatEffects
@onready var _hud: FightHud = $Hud


func _ready() -> void:
	super()
	_hero_id = _world.simulation.actors()[0].id
	var start := _room.bounds.get_center() + BRUTE_AWAY
	_brute_id = _world.simulation.add_actor(BRUTE_STATS, start)
	_world.simulation.hunt(_brute_id, _hero_id)
	($FightSounds as FightSounds).follow(_world, _hero_id)
	_effects.follow(_world)
	_effects.track(_hero_id, _hero)
	_effects.track(_brute_id, Enemy.add_to(self, _world, _brute_id))
	_hud.restart_requested.connect(func() -> void: get_tree().reload_current_scene())
	for tick in OPENING_TICKS:
		_world.step()
	_world.paused = true


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.is_pressed():
		_world.paused = false


func _process(_delta: float) -> void:
	var hero := _world.simulation.actor(_hero_id).health
	var brute := _world.simulation.actor(_brute_id).health
	_hud.show_health(hero, brute)
	_hud.show_result(Outcome.of(_world.simulation, _hero_id))
