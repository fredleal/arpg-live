class_name WarningEdge
## A solid, bright edge around the see-through disc or lane of a warning, so that the dark never
## hides where an enemy is about to hit. Without light, it looks the same far from every lamp.

## How far the color goes toward white: a strong color is not light enough on its own.
const TOWARD_WHITE := 0.25
## The inner radius of the edge of a disc with a radius of 1.
const INNER := 0.93
## Meters across one edge of a lane, and its height, a little above the lane itself.
const WIDTH := 0.07
const HEIGHT := 0.025


## Around a disc of radius 1. It grows with the disc.
static func around(disc: MeshInstance3D, color: Color) -> void:
	var ring := TorusMesh.new()
	ring.inner_radius = INNER
	ring.outer_radius = 1.0
	ring.rings = 32
	ring.ring_segments = 4
	_add(disc, ring, _paint(color), 0.0)


## Along both long sides of a lane whose mesh is a box. It grows with the lane.
static func along(lane: MeshInstance3D, color: Color) -> void:
	var side := lane.mesh.get_aabb().size.x / 2.0
	var strip := BoxMesh.new()
	strip.size = Vector3(WIDTH, HEIGHT, 1)
	var material := _paint(color)
	for way: int in [-1, 1]:
		_add(lane, strip, material, way * side)


## The sides of many lanes in one mesh: one draw, however many lanes there are. `lay` places them.
static func of_many(color: Color) -> MultiMeshInstance3D:
	var strip := BoxMesh.new()
	strip.size = Vector3(WIDTH, HEIGHT, 1)
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = strip
	var edges := MultiMeshInstance3D.new()
	edges.name = "Edge"
	edges.multimesh = many
	edges.material_override = _paint(color)
	return edges


## Along both long sides of the shown lanes, `across` meters wide. They share a parent with `edges`.
static func lay(edges: MultiMeshInstance3D, lanes: Array[MeshInstance3D], across: float) -> void:
	var places: Array[Transform3D] = []
	for lane: MeshInstance3D in lanes:
		if lane.visible:
			for way: int in [-1, 1]:
				places.append(lane.transform.translated_local(Vector3(way * across / 2, 0, 0)))
	edges.multimesh.instance_count = places.size()
	for index in places.size():
		edges.multimesh.set_instance_transform(index, places[index])


## The color of the mesh of a warning.
static func color_of(warning: MeshInstance3D) -> Color:
	return (warning.mesh.surface_get_material(0) as StandardMaterial3D).albedo_color


static func _add(parent: Node3D, mesh: Mesh, material: Material, aside: float) -> void:
	var edge := MeshInstance3D.new()
	edge.name = "Edge"
	edge.mesh = mesh
	edge.material_override = material
	edge.position.x = aside
	parent.add_child(edge, true)


static func _paint(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(color.lightened(TOWARD_WHITE), 1.0)
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return material
