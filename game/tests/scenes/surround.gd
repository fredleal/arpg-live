extends "res://tests/scenes/hero.gd"
## Five enemies close in on the hero from one side and surround it. It opens paused once they have:
## tap to go on.

const ENEMY_STATS: ActorStats = preload("res://features/enemy/enemy.tres")
const HUNTERS := 5
## Meters from the hero to the first enemy, and between one and the next.
const AWAY := 3.0
const GAP := 0.9
## Meters per second.
const FAST := 4.0
## Ticks the scene runs before it pauses.
const OPENING_TICKS := 150

var _hero_id: int

@onready var _effects: CombatEffects = $CombatEffects
@onready var _hud: FightHud = $Hud


func _ready() -> void:
	super()
	_hero_id = _world.simulation.actors()[0].id
	_effects.follow(_world)
	_effects.track(_hero_id, _hero)
	for index in HUNTERS:
		var start := _room.bounds.get_center() + Vector2(AWAY + index * GAP, -AWAY)
		var id := _world.simulation.add_actor(_at_once(), start)
		_world.simulation.hunt(id, _hero_id)
		_effects.track(id, Enemy.add_to(self, _world, id))
	_hud.restart_requested.connect(func() -> void: get_tree().reload_current_scene())
	_before_opening()
	for tick in OPENING_TICKS:
		_world.step()
	_world.paused = true


## Enemies that hit at once and are fast, so that all keep walking: these scenes show bodies and
## blows, not warnings.
func _at_once() -> ActorStats:
	var stats: ActorStats = ENEMY_STATS.duplicate(true)
	stats.attack.prepare_ticks = 0
	stats.attack.recover_ticks = 0
	stats.speed = FAST
	return stats


## For a scene that adds to the run before its first tick.
func _before_opening() -> void:
	pass


func _unhandled_input(event: InputEvent) -> void:
	if AnyPress.is_new(event):
		_world.paused = false


func _process(_delta: float) -> void:
	_hud.show_result(Outcome.of(_world.simulation, _hero_id))
