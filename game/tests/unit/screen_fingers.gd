class_name ScreenFingers
extends RefCounted
## Puts fingers on the screen of a scene, for the tests of the touch controls.


static func touch(scene: Node, index: int, at: Vector2, pressed: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.position = at
	event.pressed = pressed
	scene.get_viewport().push_input(event, true)


static func drag(scene: Node, index: int, to: Vector2) -> void:
	var event := InputEventScreenDrag.new()
	event.index = index
	event.position = to
	scene.get_viewport().push_input(event, true)
