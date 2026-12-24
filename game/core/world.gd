class_name World
extends Node
## Owns the simulation tick: one tick per physics frame, 60 per second.
##
## Simulated nodes are descendants in the group `simulated` with a `tick()` method. They move their
## state forward one tick per call and never read the frame delta.

const SIMULATED_GROUP := &"simulated"

var tick_count: int = 0


func _physics_process(_delta: float) -> void:
	step()


## Advances the simulation by one tick. Tests call it directly to run without waiting.
func step() -> void:
	tick_count += 1
	# The list is taken before ticking, so a node added during a tick starts on the next one.
	for node: Node in find_children("*", "", true, false):
		# An earlier node may have freed or removed this one during the same tick.
		if is_instance_valid(node) and is_ancestor_of(node) and node.is_in_group(SIMULATED_GROUP):
			node.call(&"tick")
