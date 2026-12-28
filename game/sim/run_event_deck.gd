class_name RunEventDeck
extends Resource
## The events a run can draw from. The draw has its own stream of `Rng`, so that the dungeon and
## the loot of a seed stay as they were.

## Keeps the stream of the draw away from the seeds of the floors.
const SALT := 7000000021

@export var events: Array[RunEvent] = []
## How many a run draws, both included. No more than there are.
@export var draw_min: int
@export var draw_max: int


## The floor of each drawn event, in the order drawn, for a run of `floor_count` floors. No event
## happens on the last one: the floor below is what an event changes.
func draw(run_seed: int, floor_count: int) -> Dictionary[RunEvent, int]:
	var rng := Rng.new(run_seed + SALT)
	var left := events.duplicate()
	var plan: Dictionary[RunEvent, int] = {}
	var count := rng.range_int(draw_min, draw_max)
	while plan.size() < count and not left.is_empty():
		var event: RunEvent = left.pop_at(rng.range_int(0, left.size() - 1))
		var floors := event.floors.filter(func(each: int) -> bool: return each < floor_count)
		if not floors.is_empty():
			plan[event] = floors[rng.range_int(0, floors.size() - 1)]
	return plan


## Returns null when no event has this id.
func named(id: String) -> RunEvent:
	for event in events:
		if event.id == id:
			return event
	return null
