extends "res://tests/scenes/brute.gd"
## The hero against the boss. It opens paused while the boss prepares its arrows: tap to go on, and
## tap the floor to get out of their lanes.

const BOSS_STATS: ActorStats = preload("res://features/boss/boss.tres")
## Meters from the hero: out of reach of the slam, so that the boss begins with arrows.
const BOSS_AWAY := Vector2(3.2, -3.2)
## Ticks the scene runs before it pauses: most of the preparation.
const BOSS_OPENING_TICKS := 36


func _stats() -> ActorStats:
	return BOSS_STATS


func _away() -> Vector2:
	return BOSS_AWAY


func _opening_ticks() -> int:
	return BOSS_OPENING_TICKS


func _enemy_text() -> String:
	return "BOSS_HEALTH"


func _set_up(enemy_id: int) -> void:
	_world.simulation.keep_in(enemy_id, _room.bounds)
