class_name BodyFlash
extends RefCounted
## Turns a body white for a moment when it is hit. It swaps the material of every mesh it finds for
## a white copy, so that a flash adds no draw call: a mass of hit bodies costs what it did before.
## A layer over a mesh draws it once more, so only a part that cannot swap gets one. It only draws.

const TICKS := 6
## Its color is the white of a flash, and its alpha how much of that white covers a part.
const WHITE: StandardMaterial3D = preload("res://features/combat/body_flash.tres")

## The white copy of each material. It is kept: a browser prints errors when a material is freed
## with its body while the renderer still draws it.
static var _white_copies: Dictionary[StandardMaterial3D, StandardMaterial3D] = {}

## What is white now, to take it off again also when the body lost a part meanwhile.
var _lit: Array[MeshInstance3D] = []
## What each swapped part wore before, such as its glow.
var _worn: Dictionary[MeshInstance3D, Material] = {}


## `hit_age` is the number of ticks since the hit, or -1 without one. Call it every frame.
func show_on(body: Node3D, hit_age: int) -> void:
	var flashing := hit_age >= 0 and hit_age < TICKS
	if flashing:
		if _lit.is_empty():
			_lit.assign(body.find_children("*", "MeshInstance3D", true, false))
		# Every frame: a look over a whole mesh can come on during the flash.
		for part in _lit:
			if is_instance_valid(part):
				_whiten(part)
	elif not _lit.is_empty():
		for part in _lit:
			if is_instance_valid(part):
				_restore(part)
		_lit.clear()
		_worn.clear()


func _whiten(part: MeshInstance3D) -> void:
	var own := _swappable(part)
	part.material_overlay = null if own else WHITE
	if own == null:
		return
	var white := _white_copy(own)
	var worn := part.get_surface_override_material(0)
	if worn != white:
		_worn[part] = worn
		part.set_surface_override_material(0, white)


func _restore(part: MeshInstance3D) -> void:
	part.material_overlay = null
	if _worn.has(part):
		part.set_surface_override_material(0, _worn[part])


## The material of the mesh, or null when a swap would not show: a material over the whole mesh
## hides it, and a white copy can only be made of a plain color or a palette.
static func _swappable(part: MeshInstance3D) -> StandardMaterial3D:
	if part.material_override or part.mesh == null or part.mesh.get_surface_count() != 1:
		return null
	var own := part.mesh.surface_get_material(0) as StandardMaterial3D
	if own == null or (own.albedo_texture and not own.albedo_texture is GradientTexture1D):
		return null
	return own


## Without light, so that it is as white in the dark.
static func _white_copy(own: StandardMaterial3D) -> StandardMaterial3D:
	if not _white_copies.has(own):
		var copy: StandardMaterial3D = own.duplicate()
		copy.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		if own.albedo_texture:
			copy.albedo_texture = _white_palette(own.albedo_texture, own.albedo_color)
			copy.albedo_color = Color.WHITE
		else:
			copy.albedo_color = _whitened(own.albedo_color)
		_white_copies[own] = copy
	return _white_copies[own]


static func _white_palette(own: GradientTexture1D, tint: Color) -> GradientTexture1D:
	var palette: GradientTexture1D = own.duplicate()
	palette.gradient = own.gradient.duplicate()
	var colors := Array(own.gradient.colors)
	palette.gradient.colors = PackedColorArray(
		colors.map(func(color: Color) -> Color: return _whitened(color * tint))
	)
	return palette


static func _whitened(color: Color) -> Color:
	var white := WHITE.albedo_color
	return Color(color.lerp(white, white.a), color.a)
