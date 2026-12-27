extends "res://tests/scenes/hero.gd"
## The charged attack against a line of enemies. It opens paused while the hero holds it ready:
## tap to go on, and let Space, the gamepad button or a press on an enemy go to strike.

const WARRIOR: HeroClass = preload("res://features/classes/warrior.tres")
const ENEMY_STATS: ActorStats = preload("res://features/enemy/enemy.tres")
## Meters from the hero to each enemy, along the floor.
const ALONG: Array[float] = [1.8, 3.2, 4.6]
## Ticks of holding before the scene pauses: the weapon is ready by then.
const HELD_TICKS := 45

var _hero_id: int

@onready var _effects: CombatEffects = $CombatEffects
@onready var _hud: FightHud = $Hud


func _ready() -> void:
	super()
	_hero_id = _world.simulation.actors()[0].id
	_effects.follow(_world)
	_effects.track(_hero_id, _hero)
	var standing: ActorStats = ENEMY_STATS.duplicate()
	standing.speed = 0.0
	for meters: float in ALONG:
		var at := _world.simulation.actor(_hero_id).position + Vector2(meters, 0)
		var id := _world.simulation.add_actor(standing, at)
		_effects.track(id, Enemy.add_to(self, _world, id))
	_hud.restart_requested.connect(func() -> void: get_tree().reload_current_scene())
	_world.send(SimCommand.heavy(_hero_id))
	for tick in HELD_TICKS:
		_world.step()
	_world.paused = true


func _hero_stats() -> ActorStats:
	return WARRIOR.armed_stats()


func _unhandled_input(event: InputEvent) -> void:
	if AnyPress.is_new(event):
		_world.paused = false


func _process(_delta: float) -> void:
	_hud.show_result(Outcome.of(_world.simulation, _hero_id))
