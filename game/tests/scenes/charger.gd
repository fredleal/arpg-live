extends "res://tests/scenes/brute.gd"
## The hero against the charger. It opens paused while the charger aims: tap to go on, tap the
## floor to step out of its lane, and strike while it is stunned at the wall.

const CHARGER_STATS: ActorStats = preload("res://features/charger/charger.tres")
## Meters from the hero, well within the reach of the charger.
const CHARGER_AWAY := Vector2(2.5, -2.5)


func _stats() -> ActorStats:
	return CHARGER_STATS


func _away() -> Vector2:
	return CHARGER_AWAY


func _opening_ticks() -> int:
	return 30
