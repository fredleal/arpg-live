class_name Fight
extends RefCounted
## One hero against one enemy that hunts it: sets both up in a new simulation and tells who won.

enum Result { ONGOING, WON, LOST }

const HERO_STATS: ActorStats = preload("res://features/hero/hero.tres")
const ENEMY_STATS: ActorStats = preload("res://features/enemy/enemy.tres")
const HERO_START := Vector2(-2, 2)
## Close enough for the enemy to notice the hero at once.
const ENEMY_START := Vector2(3, -3)

var hero_id: int
var enemy_id: int

var _simulation: Simulation


## `simulation` is new and has no actors yet.
func _init(simulation: Simulation) -> void:
	_simulation = simulation
	hero_id = simulation.add_actor(HERO_STATS, HERO_START)
	enemy_id = simulation.add_actor(ENEMY_STATS, ENEMY_START)
	simulation.hunt(enemy_id, hero_id)


func result() -> Result:
	if _simulation.actor(hero_id).health.is_dead():
		return Result.LOST
	if _simulation.actor(enemy_id).health.is_dead():
		return Result.WON
	return Result.ONGOING
