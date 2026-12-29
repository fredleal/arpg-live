class_name EliteDress
extends Object
## Sets the body of an elite apart from its kind: larger, in its own colour and with its name over
## it. It only draws.

## Meters from the health bar to the name, at a size of 1.
const NAME_OVER_BAR := 0.9
const NAME_PIXEL := 0.014
## The share of the tint in each color of the body.
const DYE := 0.8
const NAME_SIZE := 48

## The tinted copies of meshes and of materials, by what they are a copy of and the colour. They are
## kept: a browser prints errors when a material is freed with its body while the renderer still
## draws it. The original is in the key, so that it stays loaded and is not copied once more.
static var _meshes: Dictionary[Array, PrimitiveMesh] = {}
## The parts of a body share a material, and so do their copies.
static var _materials: Dictionary[Array, StandardMaterial3D] = {}


## Changes nothing without a `mark`. The colour goes into the meshes, so that the glow and the hit
## flash of the body start from it.
static func on(body: Enemy, mark: EliteMark) -> void:
	if mark == null:
		return
	var pose: BodyPose = body.get_node("Pose")
	pose.size = mark.size
	# Before the tint too: the ordinary ones of its kind still wear these colors.
	_prepare_flash(pose)
	for part: Node in pose.find_children("*", "MeshInstance3D", true, false):
		_tint(part as MeshInstance3D, mark.tint)
	_prepare_flash(pose)
	var stars := body.get_node_or_null("StunMark") as Node3D
	if stars:
		stars.position *= mark.size
		stars.scale *= mark.size
	var bar: Node3D = body.get_node("HealthBar")
	bar.position.y *= mark.size
	body.add_child(_name(mark, bar.position.y + NAME_OVER_BAR))


## The white copies of a hit are made now and not in the middle of the fight, like the other copies.
static func _prepare_flash(pose: BodyPose) -> void:
	pose.flash.show_on(pose, 0)
	pose.flash.show_on(pose, -1)


static func _tint(part: MeshInstance3D, tint: Color) -> void:
	var shared := part.mesh as PrimitiveMesh
	if shared == null or not shared.material is StandardMaterial3D:
		return
	var key: Array = [shared, tint]
	if not _meshes.has(key):
		var mesh: PrimitiveMesh = shared.duplicate()
		mesh.material = _colored(shared.material, tint)
		_meshes[key] = mesh
	part.mesh = _meshes[key]


## How much of `DYE` of the tint each color takes, so that the body keeps its light and dark parts.
static func _colored(own: StandardMaterial3D, tint: Color) -> StandardMaterial3D:
	var key: Array = [own, tint]
	if not _materials.has(key):
		_materials[key] = _copy(own, tint)
	return _materials[key]


static func _copy(own: StandardMaterial3D, tint: Color) -> StandardMaterial3D:
	var material: StandardMaterial3D = own.duplicate()
	var palette := own.albedo_texture as GradientTexture1D
	if palette == null:
		material.albedo_color = _dyed(own.albedo_color, tint)
		return material
	var colors := Array(palette.gradient.colors)
	var dyed := colors.map(func(color: Color) -> Color: return _dyed(color, tint))
	material.albedo_texture = Palette.recolored(palette, PackedColorArray(dyed))
	return material


static func _dyed(color: Color, tint: Color) -> Color:
	return color.lerp(Color(tint * color.v, color.a), DYE)


static func _name(mark: EliteMark, height: float) -> Label3D:
	var label := Label3D.new()
	label.name = "EliteName"
	# The label translates it itself.
	label.text = mark.title
	label.position.y = height
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.pixel_size = NAME_PIXEL * (TextSize.SCALE if TextSize.is_large() else 1.0)
	label.font_size = NAME_SIZE
	label.outline_size = 16
	label.modulate = mark.tint.lightened(0.4)
	return label
