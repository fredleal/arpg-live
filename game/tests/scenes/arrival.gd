extends "res://tests/scenes/hero.gd"
## Enemies arrive one after another while the hero is in the room, each at the same spot.

const ENEMY_STATS: ActorStats = preload("res://features/enemy/enemy.tres")
const ARRIVALS := 4
## Ticks from one arrival to the next.
const EVERY := 30
## Meters from the middle of the room to where they arrive.
const SPOT := Vector2(4, -4)

var _hero_id: int

@onready var _bodies: DungeonBodies = $Bodies


func _ready() -> void:
	super()
	_hero_id = _world.simulation.actors()[0].id
	_bodies.show_run(_world, _hero_id)
	_world.ticked.connect(_on_ticked)


func _on_ticked(_events: Array[SimEvent]) -> void:
	var tick := _world.simulation.tick_count
	if tick % EVERY == 0 and tick <= ARRIVALS * EVERY:
		var at := _room.bounds.get_center() + SPOT
		ArrivalRules.arrive(_world.simulation, ENEMY_STATS, at, _hero_id)
