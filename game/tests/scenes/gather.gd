extends "res://tests/scenes/hero.gd"
## The warrior throws its chain at six weak enemies and spins (ADR 0062). It opens paused at the
## second hit of the spin: tap to go on.

const ENEMY_STATS: ActorStats = preload("res://features/enemy/enemy.tres")
## Meters from the hero to the middle of the group, and from there to each enemy.
const AWAY := 5.0
const GROUP: Array[Vector2] = [
	Vector2(-1, 0), Vector2(0, 0), Vector2(1, 0), Vector2(0, 1), Vector2(0, -1), Vector2(1, 1)
]
## Ticks until the chain is thrown, and from there to the spin and to the pause.
const BEFORE := 30
const BETWEEN := 12
const PAUSE_AT := 26

## Ticks run before the pause: a recording sets 0 and makes them itself.
var opening_ticks := BEFORE + BETWEEN + PAUSE_AT

var _hero_id: int
var _ticks := 0

@onready var _effects: CombatEffects = $CombatEffects


func _ready() -> void:
	super()
	_hero_id = _world.simulation.actors()[0].id
	_effects.follow(_world)
	_effects.track(_hero_id, _hero)
	var middle := _room.bounds.get_center() + Vector2(AWAY, -AWAY) / sqrt(2.0)
	for offset: Vector2 in GROUP:
		var id := _world.simulation.add_actor(ENEMY_STATS, middle + offset)
		_effects.track(id, Enemy.add_to(self, _world, id))
	_world.ticked.connect(_go_on)
	for tick in opening_ticks:
		_world.step()
	_world.paused = true


func _go_on(_events: Array[SimEvent]) -> void:
	_ticks += 1
	if _ticks == BEFORE:
		_world.send(SimCommand.use(_hero_id, "chain"))
	elif _ticks == BEFORE + BETWEEN:
		_world.send(SimCommand.use(_hero_id, "spin"))


func _unhandled_input(event: InputEvent) -> void:
	if AnyPress.is_new(event):
		_world.paused = false
