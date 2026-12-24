extends Node3D
## One enemy chases a target that stands still and shows its health.

const ENEMY_STATS: ActorStats = preload("res://features/enemy/enemy.tres")
const ENEMY_START := Vector2(-2, 1.5)

@export var target_stats: ActorStats

var _target_id: int

@onready var _world: World = $World
@onready var _room: Room = $Room
@onready var _enemy: Enemy = $Enemy
@onready var _target: Node3D = $Target


func _ready() -> void:
	_world.start(_room.bounds)
	_target_id = TargetView.add(_world, target_stats, _target)
	_enemy.actor_id = _world.simulation.add_actor(ENEMY_STATS, ENEMY_START)
	_world.simulation.hunt(_enemy.actor_id, _target_id)
	_enemy.refresh()
	refresh()


func _process(_delta: float) -> void:
	refresh()


func refresh() -> void:
	TargetView.refresh(_world, _target_id, _target)
