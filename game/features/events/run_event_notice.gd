class_name RunEventNotice
extends Node
## Says in one short line that an event of the run happened. It takes no input and pauses nothing.

@export var world: World
@export var notice: SaveNotice


func _ready() -> void:
	world.ticked.connect(_on_tick)


func _on_tick(events: Array[SimEvent]) -> void:
	if not events.any(func(e: SimEvent) -> bool: return e.kind == SimEvent.Kind.RUN_EVENT):
		return
	# The one that happened last is the one of this tick.
	notice.say(world.simulation.run_events.rang[-1].notice_key)
