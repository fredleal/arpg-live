extends "res://features/dungeon/dungeon_game.gd"
## The room of the boss in the game, paused while the boss warns of its arrows: the shut exit, the
## health of the boss and lanes that end at the walls.

const SEED := 25
## Meters from the exit: far enough from the boss that it shoots instead of slamming.
const HERO_FROM_EXIT := Vector2(3, 2)
## It stops a run in which the boss no longer prepares its arrows.
const MAX_TICKS := 600
## Ticks of the warning that are shown.
const WARNED := 30


func _ready() -> void:
	super()
	_world.allows_developer = true
	start(SEED, DungeonDescent.FLOORS.count())
	var exit := _world.simulation.exit_point
	_world.send(SimCommand.invincible(_hero_id, true))
	_world.send(SimCommand.teleport(_hero_id, exit + HERO_FROM_EXIT))
	var boss := _world.simulation.actor(_world.simulation.exit_guard)
	for tick in MAX_TICKS:
		_world.step()
		var warns := boss.preparing != 0 and boss.attack == boss.stats.volley
		var left := boss.strike_tick - _world.simulation.tick_count
		if warns and left <= boss.attack.prepare_ticks - WARNED:
			break
	_world.paused = true
