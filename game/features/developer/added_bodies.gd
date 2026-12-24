class_name AddedBodies
extends Node3D
## Draws the actors that developer commands added, as enemies. A scene draws only its own.

const BODY: PackedScene = preload("res://features/enemy/enemy.tscn")

var world: World

var _bodies: Dictionary[SimActor, Enemy] = {}


func _process(_delta: float) -> void:
	refresh()


func refresh() -> void:
	var actors := world.simulation.actors()
	for each: SimActor in actors:
		if each.added and not _bodies.has(each):
			_bodies[each] = _new_body(each.id)
	for each: SimActor in _bodies.keys():
		# A new run has its own actors.
		if actors.has(each):
			_bodies[each].visible = not each.health.is_dead()
		else:
			_bodies[each].queue_free()
			_bodies.erase(each)


func _new_body(actor_id: int) -> Enemy:
	var body: Enemy = BODY.instantiate()
	body.world = world
	body.actor_id = actor_id
	add_child(body)
	body.refresh()
	return body
