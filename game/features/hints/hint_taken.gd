class_name HintTaken
extends RefCounted
## The parts of the screen that a hint must keep off: the bodies and the buttons.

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
	for each: Control in controls:
		if is_instance_valid(each) and each.is_visible_in_tree():
			taken.append(each.get_global_rect())
	return taken


static func _body(camera: Camera3D, actor: SimActor, meter: float) -> Rect2:
	var radius := actor.stats.body_radius
	var feet := Vector3(actor.position.x, 0, actor.position.y)
	var head := feet + Vector3.UP * (HEIGHT + radius * 2)
	var area := Rect2(camera.unproject_position(feet), Vector2.ZERO)
	area = area.expand(camera.unproject_position(head))
	return area.grow((radius + AROUND) * meter)
