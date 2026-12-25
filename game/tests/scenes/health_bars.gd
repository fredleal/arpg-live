extends Node3D
## Four enemies at different healths, one of them a brute: only the hurt ones have a bar.

const ENEMY: ActorStats = preload("res://features/enemy/enemy.tres")
const BRUTE: ActorStats = preload("res://features/brute/brute.tres")
## Each is [stats, health lost].
const CAST: Array = [[ENEMY, 0], [ENEMY, 8], [BRUTE, 48], [ENEMY, 27]]
## Meters from one enemy to the next, from left to right on the screen.
const STEP := Vector2(2.5, -2.5)

@onready var _world: World = $World
@onready var _room: Room = $Room


func _ready() -> void:
	_world.start(_room.bounds)
	var at := _room.bounds.get_center() - STEP * 1.5
	for each: Array in CAST:
		var id := _world.simulation.add_actor(each[0], at)
		_world.simulation.actor(id).health.apply_damage(each[1])
		Enemy.add_to(self, _world, id).name = "Enemy%d" % id
		at += STEP
