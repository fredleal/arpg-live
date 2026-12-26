class_name NodePool
extends RefCounted
## Empties the nodes that a view keeps and reuses, so that a new run does not keep as many as the
## busiest run before it.


## Takes the nodes off their parents at once, and frees them at the end of the frame.
static func free_all(nodes: Array) -> void:
	for node: Node in nodes:
		node.get_parent().remove_child(node)
		node.queue_free()
