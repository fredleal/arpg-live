class_name HintTaken
extends RefCounted
## The parts of the screen that a hint must keep off: the bodies and the buttons.

## What else a hint keeps off, such as the sign of the church: controls and texts in the world.
const GROUP := "hint_keep_off"
## In meters. Added around a body, for its shape, its health bar and its marks.
const AROUND := 0.6
## In meters. How high a body of no width reaches.
const HEIGHT := 2.2


static func of(camera: Camera3D, actors: Array[SimActor], controls: Array[Control]) -> Array[Rect2]:
	var taken: Array[Rect2] = []
	var view := camera.get_viewport().get_visible_rect()
	var meter := view.size.y / camera.size
	for actor: SimActor in actors:
		if not actor.health.is_dead():
			taken.append(_body(camera, actor, meter))
	for each: Node in camera.get_tree().get_nodes_in_group(GROUP):
		if each is Label3D and (each as Label3D).is_visible_in_tree():
			taken.append(_sign(camera, each))
		elif each is Control:
			controls = controls + ([each] as Array[Control])
	for each: Control in controls:
		if is_instance_valid(each) and each.is_visible_in_tree():
			taken.append(each.get_global_rect())
	return taken


static func _sign(camera: Camera3D, said: Label3D) -> Rect2:
	var box := said.global_transform * said.get_aabb()
	var area := Rect2(camera.unproject_position(box.position), Vector2.ZERO)
	for corner in range(1, 8):
		area = area.expand(camera.unproject_position(box.get_endpoint(corner)))
	return area


static func _body(camera: Camera3D, actor: SimActor, meter: float) -> Rect2:
	var radius := actor.stats.body_radius
	var feet := Vector3(actor.position.x, 0, actor.position.y)
	var head := feet + Vector3.UP * (HEIGHT + radius * 2)
	var area := Rect2(camera.unproject_position(feet), Vector2.ZERO)
	area = area.expand(camera.unproject_position(head))
	return area.grow((radius + AROUND) * meter)
