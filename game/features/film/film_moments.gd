class_name FilmMoments
extends RefCounted
## Watches a run tick by tick and notes the moments a film can show: the largest group around the
## hero, the first item found, the death of the boss and the last tick.

const HERO := DungeonRobot.HERO

## The floor and the tick of each moment that was seen.
var found := {}
## Enemies in the largest group.
var group := 0

var _reach: float


func _init(reach: float) -> void:
	_reach = reach


## Call it after every tick.
func watch(simulation: Simulation, floor_number: int) -> void:
	var now := Vector2i(floor_number, simulation.tick_count)
	found["exit"] = now
	var near := _near_hero(simulation)
	if near > group:
		group = near
		found["group"] = now
	for event: SimEvent in simulation.events:
		if event.kind == SimEvent.Kind.FIND and event.actor == HERO and not found.has("item"):
			found["item"] = now
		var died := event.kind == SimEvent.Kind.DEATH
		if died and event.actor == simulation.exit_guard:
			found["boss"] = now


func _near_hero(simulation: Simulation) -> int:
	var hero := simulation.actor(HERO)
	var near := 0
	for each: SimActor in simulation.targets_of(HERO):
		if hero.position.distance_to(each.position) <= _reach:
			near += int(simulation.sees(hero.position, each.position))
	return near
