class_name ClassPicture
extends Control
## The picture of a class: its body in a small 3D world of its own, or, until it has one, its colour
## and its weapon.

const SIZE := Vector2(180, 190)
## Over the words, where the screen has no height to spare.
const SHORT := Vector2(180, 130)
## Turned a little, so that the weapon is seen. The front of a body is -Z.
const TURN := 160.0


func _init(hero_class: HeroClass) -> void:
	custom_minimum_size = SIZE
	size_flags_horizontal = SIZE_SHRINK_CENTER
	size_flags_vertical = SIZE_SHRINK_CENTER
	if hero_class.body:
		_show_body(hero_class)
	else:
		_show_colour(hero_class)


func _show_colour(hero_class: HeroClass) -> void:
	var square := ColorRect.new()
	square.color = hero_class.color
	square.set_anchors_preset(PRESET_FULL_RECT)
	add_child(square)
	var weapon := Label.new()
	weapon.text = hero_class.weapon.title
	weapon.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	weapon.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	weapon.set_anchors_preset(PRESET_FULL_RECT)
	weapon.add_theme_font_size_override("font_size", 32)
	add_child(weapon)


func _show_body(hero_class: HeroClass) -> void:
	var frame := SubViewportContainer.new()
	frame.set_anchors_preset(PRESET_FULL_RECT)
	frame.stretch = true
	add_child(frame)
	var view := SubViewport.new()
	view.own_world_3d = true
	view.transparent_bg = true
	frame.add_child(view)
	var body: Node3D = hero_class.body.instantiate()
	if body is Hero and hero_class.holds_blade:
		(body.get_node("Pose/ArmRight") as MeshInstance3D).mesh = (body as Hero).sword_arm
	body.rotation_degrees.y = TURN
	view.add_child(body)
	_look_at_body(view)


static func _look_at_body(view: SubViewport) -> void:
	var camera := Camera3D.new()
	camera.fov = 35.0
	camera.position = Vector3(0, 1.3, 3.6)
	camera.rotation_degrees.x = -8.0
	view.add_child(camera)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, 30, 0)
	view.add_child(sun)
