class_name WavePlan
extends Resource
## The waves of one room, as data, so that a room with other waves is a `.tres` file.

@export var waves: Array[Wave] = []
## Ticks from the death of the last enemy of a wave to the next wave.
@export var pause_ticks := 120
## Ticks a warning lies on the floor before the enemy arrives.
@export var warning_ticks := 60
## Meters. No enemy arrives closer than this to the hero.
@export var min_distance := 4.0
## How many enemies of the room may live at once, those that are warned of counted.
@export var max_alive := 4
## Meters from the edge of the room at which the hero is well inside.
@export var margin := 1.5


func enemy_count() -> int:
	return waves.reduce(func(sum: int, wave: Wave) -> int: return sum + wave.enemies.size(), 0)
