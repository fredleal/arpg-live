extends "res://tests/scenes/hero.gd"
## Enemies arrive together at one spot while the hero is in the room, and each finds room beside it.

const ENEMY_STATS: ActorStats = preload("res://features/enemy/enemy.tres")
const ARRIVALS := 4
## The tick on which they arrive.
const ARRIVAL_TICK := 30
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
	if tick != ARRIVAL_TICK:
		return
	var at := _room.bounds.get_center() + SPOT
	for arrival in ARRIVALS:
		ArrivalRules.arrive(_world.simulation, ENEMY_STATS, at, _hero_id)
