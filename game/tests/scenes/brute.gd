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
	var start := _room.bounds.get_center() + _away()
	_brute_id = _world.simulation.add_actor(_stats(), start)
	_world.simulation.hunt(_brute_id, _hero_id)
	($FightSounds as FightSounds).follow(_world, _hero_id)
	_effects.follow(_world)
	_set_up(_brute_id)
	Enemy.add_to(self, _world, _brute_id)
	_hud.restart_requested.connect(func() -> void: get_tree().reload_current_scene())
	for tick in _opening_ticks():
		_world.step()
	_world.paused = true


## What a scene with another enemy changes: its kind, where it starts and how long it runs before
## the pause.
func _stats() -> ActorStats:
	return BRUTE_STATS


func _away() -> Vector2:
	return BRUTE_AWAY


func _opening_ticks() -> int:
	return OPENING_TICKS


## Who the HUD says the enemy is.
func _enemy_text() -> String:
	return "ENEMY_HEALTH"


## Before the first tick.
func _set_up(_enemy_id: int) -> void:
	pass


func _unhandled_input(event: InputEvent) -> void:
	if AnyPress.is_new(event):
		_world.paused = false


func _process(_delta: float) -> void:
	var hero := _world.simulation.actor(_hero_id).health
	var brute := _world.simulation.actor(_brute_id).health
	_hud.show_health(hero, brute, _enemy_text())
	_hud.show_result(Outcome.of(_world.simulation, _hero_id))
