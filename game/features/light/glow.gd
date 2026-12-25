class_name Glow
## Lets a body give off some of its own color, so that it stands out from a dark floor also where
## no light reaches it. It only changes how this one body is drawn.

const ENERGY := 0.75


## Unshaded parts, such as the warning of the brute, already look the same without light.
static func on(body: Node) -> void:
	for part: Node in body.find_children("*", "MeshInstance3D", true, false):
		var mesh := part as MeshInstance3D
		var shared := mesh.mesh.surface_get_material(0) as StandardMaterial3D
		if shared == null or shared.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED:
			continue
		var own: StandardMaterial3D = shared.duplicate()
		own.emission_enabled = true
		own.emission = shared.albedo_color
		# A body with a palette glows with each of its colors.
		own.emission_texture = shared.albedo_texture
		# Without one there is only the color: Godot reads a missing texture as black.
		if shared.albedo_texture:
			own.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
		own.emission_energy_multiplier = ENERGY
		# Not the override of the whole mesh: a look such as `EnrageLook` uses that one.
		mesh.set_surface_override_material(0, own)
