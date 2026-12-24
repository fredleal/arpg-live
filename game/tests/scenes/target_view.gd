class_name TargetView
## The target that stands still in a test scene: its actor, its body and its health.


static func add(world: World, stats: ActorStats, body: Node3D) -> int:
	return world.simulation.add_actor(stats, Vector2(body.position.x, body.position.z))


static func refresh(world: World, actor_id: int, body: Node3D) -> void:
	var actor := world.simulation.actor(actor_id)
	BodyView.show_actor(body, actor)
	var label: Label3D = body.get_node("Health")
	label.text = "%d / %d" % [actor.health.current, actor.health.maximum]
