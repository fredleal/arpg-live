class_name AddedBodies
extends Node3D
## Draws the actors that developer commands added, as enemies. A scene draws only its own.

var world: World

var _bodies: Dictionary[SimActor, Enemy] = {}


func _process(_delta: float) -> void:
	refresh()


func refresh() -> void:
	var actors := world.simulation.actors()
	for each: SimActor in actors:
		if each.added and not _bodies.has(each):
			_bodies[each] = Enemy.add_to(self, world, each.id)
	for each: SimActor in _bodies.keys():
		# A new run has its own actors.
		if not actors.has(each):
			_bodies[each].queue_free()
			_bodies.erase(each)
