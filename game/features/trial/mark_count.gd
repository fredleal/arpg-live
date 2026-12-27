class_name MarkCount
extends RefCounted
## For `trial_table.gd`: the marks a run leaves on enemies, and how many of them a reaction used.

var marks := 0
var used := 0

## The actors that had a mark after the last tick.
var _marked: Dictionary[int, bool] = {}


## Call it after each tick.
func count(simulation: Simulation) -> void:
	for event: SimEvent in simulation.events:
		if event.kind != SimEvent.Kind.REACTION:
			continue
		used += 1
		# A mark left and used within one tick was never seen.
		if not _marked.erase(event.target):
			marks += 1
	for actor: SimActor in simulation.near.living:
		if simulation.tick_count >= actor.elements.mark_until:
			_marked.erase(actor.id)
		elif not _marked.has(actor.id):
			_marked[actor.id] = true
			marks += 1
