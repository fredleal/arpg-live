extends "res://tests/scenes/surround.gd"
## The parry and the earthquake of the warrior against five enemies. It opens paused right after
## both, with the guard up and the ground broken: tap to go on.

## Defeats that fill the earthquake.
const FULL := 25
## Ticks from the two commands to the picture.
const SHOWN_AFTER := 8
## Health of every other one, so that the earthquake leaves it standing and stunned.
const HEAVY_HEALTH := 200

var _made := 0


func _ready() -> void:
	super()
	_world.send(SimCommand.use(_hero_id, "parry"))
	_world.send(SimCommand.use(_hero_id, "earthquake"))
	_world.paused = false
	for tick in SHOWN_AFTER:
		_world.step()
	_world.paused = true


## The five would have it down before the pause.
func _before_opening() -> void:
	var hero := _world.simulation.actor(_hero_id)
	hero.invincible = true
	hero.filled = FULL


func _at_once() -> ActorStats:
	var stats := super()
	_made += 1
	if _made % 2 == 0:
		stats.max_health = HEAVY_HEALTH
	return stats
