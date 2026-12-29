extends "res://features/dungeon/dungeon_game.gd"
## The stairs of the first floor with a wounded hero beside them: the sign says what comes back.

const SEED := 1
## Meters from the exit: close, but not down the stairs yet.
const HERO_FROM_EXIT := Vector2(-2, 0)
const PERCENT_LOST := 60


func _ready() -> void:
	super()
	_world.allows_developer = true
	start(SEED)
	var hero := _world.simulation.actor(_hero_id)
	hero.health.apply_damage(hero.health.maximum * PERCENT_LOST / 100)
	_world.send(SimCommand.invincible(_hero_id, true))
	_world.send(SimCommand.teleport(_hero_id, _world.simulation.exit_point + HERO_FROM_EXIT))
	_world.step()
	_world.paused = true
