extends "res://tests/scenes/hero.gd"
## The hero against the archer. It opens paused with an arrow in the air: tap to go on, and tap the
## floor to step out of its way.

const ARCHER_STATS: ActorStats = preload("res://features/archer/archer.tres")
## Meters from the hero: farther than the archer keeps, and within its reach.
const ARCHER_AWAY := Vector2(3.5, -3.5)
## Ticks the scene runs before it pauses: the arrow is about half way.
const OPENING_TICKS := 16

var _hero_id: int
var _archer_id: int

@onready var _effects: CombatEffects = $CombatEffects
@onready var _hud: FightHud = $Hud


func _ready() -> void:
	super()
	_hero_id = _world.simulation.actors()[0].id
	var start := _room.bounds.get_center() + ARCHER_AWAY
	_archer_id = _world.simulation.add_actor(ARCHER_STATS, start)
	_world.simulation.hunt(_archer_id, _hero_id)
	_effects.follow(_world)
	_effects.track(_hero_id, _hero)
	_effects.track(_archer_id, Enemy.add_to(self, _world, _archer_id))
	_hud.restart_requested.connect(func() -> void: get_tree().reload_current_scene())
	for tick in OPENING_TICKS:
		_world.step()
	_world.paused = true


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.is_pressed():
		_world.paused = false


func _process(_delta: float) -> void:
	var hero := _world.simulation.actor(_hero_id).health
	var archer := _world.simulation.actor(_archer_id).health
	_hud.show_health(hero, archer)
	_hud.show_result(Outcome.of(_world.simulation, _hero_id))
