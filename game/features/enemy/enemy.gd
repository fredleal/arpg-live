class_name Enemy
extends Node3D
## Draws one enemy: it copies the position of its actor and decides nothing.

@export var world: World

## Set by the scene that adds the actor to the simulation.
var actor_id: int


## Adds to `parent` the body of one actor of `of_world`, already where its actor is.
static func add_to(parent: Node, of_world: World, id: int) -> Enemy:
	# Not `preload`: the scene uses this script.
	var body: Enemy = load("res://features/enemy/enemy.tscn").instantiate()
	body.world = of_world
	body.actor_id = id
	parent.add_child(body)
	body.refresh()
	return body


func _process(_delta: float) -> void:
	refresh()


func refresh() -> void:
	var actor := world.simulation.actor(actor_id)
	if actor:
		BodyView.show_actor(self, actor)
