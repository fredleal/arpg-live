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
@onready var _health: Label3D = $Target/Health


func _ready() -> void:
	_world.start(_room.bounds)
	var spot := Vector2(_target.position.x, _target.position.z)
	_target_id = _world.simulation.add_actor(target_stats, spot)
	_enemy.actor_id = _world.simulation.add_actor(ENEMY_STATS, ENEMY_START)
	_world.simulation.hunt(_enemy.actor_id, _target_id)
	_enemy.refresh()
	refresh()


func _process(_delta: float) -> void:
	refresh()


func refresh() -> void:
	var actor := _world.simulation.actor(_target_id)
	BodyView.show_actor(_target, actor)
	var health := actor.health
	_health.text = "%d / %d" % [health.current, health.maximum]
