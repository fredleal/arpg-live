class_name TitleBackdrop
extends SubViewportContainer
## The dark scene behind the title: the door of a church and a light that moves before it.

## The nodes that `task screens` and `task golden` stop, so that their pictures can be compared.
const MOVING := &"moves_while_paused"
const STONE := Color(0.3, 0.29, 0.31)
const DARK := Color(0.015, 0.015, 0.02)
const FLAME := Color(1.0, 0.62, 0.25)
## Each block of the wall and the door: its middle and its size.
const BLOCKS: Array[Array] = [
	[Vector3(-3.6, 2.5, -1.2), Vector3(4.6, 5.4, 0.6)],
	[Vector3(3.6, 2.5, -1.2), Vector3(4.6, 5.4, 0.6)],
	[Vector3(0, 4.6, -1.2), Vector3(2.8, 1.4, 0.6)],
	[Vector3(-1.45, 1.8, -0.8), Vector3(0.45, 3.6, 0.6)],
	[Vector3(1.45, 1.8, -0.8), Vector3(0.45, 3.6, 0.6)],
	[Vector3(-0.75, 3.75, -0.8), Vector3(1.7, 0.35, 0.6)],
	[Vector3(0.75, 3.75, -0.8), Vector3(1.7, 0.35, 0.6)],
	[Vector3(0, 0.1, -0.2), Vector3(4.4, 0.2, 1.4)],
	[Vector3(0, -0.15, 1.0), Vector3(20, 0.3, 8)],
]

var _light := OmniLight3D.new()
var _seconds := 0.0


func _init() -> void:
	name = "Backdrop"
	stretch = true
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_preset(PRESET_FULL_RECT)
	add_to_group(MOVING)
	var view := SubViewport.new()
	view.own_world_3d = true
	add_child(view)
	_build(view)
	advance(0.0)


## Keeps one under the rows of `shade` while it is `wanted`, and none otherwise.
static func behind(shade: Control, wanted: bool) -> void:
	var there := shade.get_node_or_null(^"Backdrop")
	if wanted and there == null:
		var backdrop := TitleBackdrop.new()
		shade.add_child(backdrop)
		shade.move_child(backdrop, 0)
	elif not wanted and there != null:
		shade.remove_child(there)
		there.queue_free()


func _process(delta: float) -> void:
	advance(delta)


## Moves the light on by `seconds`.
func advance(seconds: float) -> void:
	_seconds += seconds
	_light.position = Vector3(sin(_seconds * 0.5) * 2.2, 1.9 + sin(_seconds * 1.3) * 0.25, 0.6)
	_light.light_energy = 2.2 + sin(_seconds * 9.0) * 0.15 + sin(_seconds * 23.0) * 0.1


func light_at() -> Vector3:
	return _light.position


func _build(view: SubViewport) -> void:
	view.add_child(_joined(BLOCKS, STONE))
	view.add_child(_joined([[Vector3(0, 1.8, -1.6), Vector3(2.8, 3.8, 0.2)]], DARK))
	var camera := Camera3D.new()
	camera.fov = 55.0
	camera.position = Vector3(0, 2.0, 6.0)
	var air := Environment.new()
	air.background_mode = Environment.BG_COLOR
	air.background_color = DARK
	air.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	air.ambient_light_color = Color(0.12, 0.14, 0.24)
	camera.environment = air
	view.add_child(camera)
	_light.light_color = FLAME
	_light.omni_range = 7.0
	view.add_child(_light)


## The blocks of one colour as one mesh, which is drawn at once.
static func _joined(blocks: Array, color: Color) -> MeshInstance3D:
	var tool := SurfaceTool.new()
	var box := BoxMesh.new()
	for block: Array in blocks:
		box.size = block[1]
		tool.append_from(box, 0, Transform3D(Basis.IDENTITY, block[0]))
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	tool.set_material(material)
	var mesh := MeshInstance3D.new()
	mesh.mesh = tool.commit()
	return mesh
