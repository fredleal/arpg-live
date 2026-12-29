class_name FlatPart
extends RefCounted
## A mesh in one flat colour without light, for what skills draw over a fight. With an alpha under 1
## the floor shows through.


## `two_sided` also draws the back of it, for a flat sheet that is seen from both sides.
static func of(mesh: Mesh, color: Color, two_sided := false) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = paint(color, two_sided)
	return node


## The material of such a part, also for what draws many meshes at once.
static func paint(color: Color, two_sided := false) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if color.a < 1.0:
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if two_sided:
		material.cull_mode = BaseMaterial3D.CULL_DISABLED
	return material


## Lets the floor show through a part made by `of`. `GeometryInstance3D.transparency` would do
## nothing here: the renderer of the web build does not read it.
static func fade(node: MeshInstance3D, alpha: float) -> void:
	var material := node.material_override as StandardMaterial3D
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color.a = alpha
