class_name BodyView
extends RefCounted
## Draws a body that only stands: where its actor is, and only while the actor lives.


static func show_actor(body: Node3D, actor: SimActor) -> void:
	body.position = Vector3(actor.position.x, 0, actor.position.y)
	body.visible = not actor.health.is_dead()
