class_name LightPool
## A soft pool of light on the floor, such as under magic. It is a picture, not a lamp: all the
## lamps that a floor can have are in use. It only draws.

const STRENGTH := 0.22
const PIXELS := 64

## One for all pools: the middle is white, and the edge is nothing.
static var _fade: GradientTexture2D


## A pool of this color, `radius` meters around.
static func under(color: Color, radius: float) -> MeshInstance3D:
	var quad := PlaneMesh.new()
	quad.size = Vector2.ONE * radius * 2
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	material.albedo_color = Color(color, STRENGTH)
	material.albedo_texture = _texture()
	var pool := MeshInstance3D.new()
	pool.mesh = quad
	pool.material_override = material
	return pool


static func _texture() -> GradientTexture2D:
	if _fade:
		return _fade
	var colors := Gradient.new()
	colors.set_color(0, Color.WHITE)
	colors.set_color(1, Color(1, 1, 1, 0))
	_fade = GradientTexture2D.new()
	_fade.gradient = colors
	_fade.width = PIXELS
	_fade.height = PIXELS
	_fade.fill = GradientTexture2D.FILL_RADIAL
	_fade.fill_from = Vector2(0.5, 0.5)
	_fade.fill_to = Vector2(0.5, 0.0)
	return _fade
