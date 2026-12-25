extends "res://tests/scenes/hero.gd"
## The hero against the boss. It opens paused while the boss prepares its arrows: tap to go on, and
## tap the floor to get out of their lanes.

const BOSS_STATS: ActorStats = preload("res://features/boss/boss.tres")
## Meters from the hero: out of reach of the slam, so that the boss begins with arrows.
const BOSS_AWAY := Vector2(3.2, -3.2)
## Ticks the scene runs before it pauses: most of the preparation.
const OPENING_TICKS := 36

var _hero_id: int
var _boss_id: int

@onready var _effects: CombatEffects = $CombatEffects
@onready var _hud: FightHud = $Hud


func _ready() -> void:
	super()
	_hero_id = _world.simulation.actors()[0].id
	var start := _room.bounds.get_center() + BOSS_AWAY
	_boss_id = _world.simulation.add_actor(BOSS_STATS, start)
	_world.simulation.hunt(_boss_id, _hero_id)
	_world.simulation.keep_in(_boss_id, _room.bounds)
	($FightSounds as FightSounds).follow(_world, _hero_id)
	_effects.follow(_world)
	Enemy.add_to(self, _world, _boss_id)
	_hud.restart_requested.connect(func() -> void: get_tree().reload_current_scene())
	for tick in OPENING_TICKS:
		_world.step()
	_world.paused = true


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.is_pressed():
		_world.paused = false


func _process(_delta: float) -> void:
	var hero := _world.simulation.actor(_hero_id).health
	var boss := _world.simulation.actor(_boss_id).health
	_hud.show_health(hero, boss)
	_hud.show_result(Outcome.of(_world.simulation, _hero_id))
