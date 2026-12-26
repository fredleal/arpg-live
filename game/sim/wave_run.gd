class_name WaveRun
extends RefCounted
## The rooms with waves of one run, and what wins it.

## The rooms, in the order they were added.
var arenas: Array[Arena] = []
## Whether living through all waves wins the run, instead of the exit or being the last alive.
var wins := false


func add(area: Rect2i, plan: WavePlan) -> void:
	arenas.append(Arena.new(area, plan))


## True also without rooms with waves.
func all_cleared() -> bool:
	return arenas.all(func(arena: Arena) -> bool: return arena.stage == Arena.Stage.CLEARED)
