extends "res://tests/scenes/boss.gd"
## The boss after its change at half of its health. It opens paused while it prepares the ring: tap
## to go on, and tap the floor near the boss to get inside it.

## Ticks the scene runs before it pauses: the change and part of the preparation of the ring, with
## enough of it left to walk in.
const TURNED_OPENING_TICKS := 150


func _opening_ticks() -> int:
	return TURNED_OPENING_TICKS


func _set_up(enemy_id: int) -> void:
	super(enemy_id)
	var boss := _world.simulation.actor(enemy_id)
	boss.health.apply_damage(boss.health.maximum / 2 + 1)
	BossRules.change_at_half(_world.simulation, boss)
