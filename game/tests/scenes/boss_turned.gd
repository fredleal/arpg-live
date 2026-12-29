extends "res://tests/scenes/boss.gd"
## The boss after its change at half of its health. It opens paused while it prepares the ring: tap
## to go on, and tap the floor near the boss to get inside it.

## Ticks the scene runs before it pauses: the change and most of the preparation of the ring.
const TURNED_OPENING_TICKS := 165


func _opening_ticks() -> int:
	return TURNED_OPENING_TICKS


func _set_up(enemy_id: int) -> void:
	super(enemy_id)
	var boss := _world.simulation.actor(enemy_id)
	boss.health.apply_damage(boss.health.maximum / 2 + 1)
	BossRules.change_at_half(_world.simulation, boss)
