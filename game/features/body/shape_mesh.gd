@tool
class_name ShapeMesh
extends PrimitiveMesh
## Simple shapes joined into one mesh, so that a whole part of a body is one draw call. The scene of
## a body has the shapes, and a material whose texture is the palette of their colors.

@export var shapes: Array[BodyShape]:
	set(value):
		shapes = value
		request_update()


## Each triangle has its own corners, so that every face is flat.
func _create_mesh_array() -> Array:
	var points := PackedVector3Array()
	var colors := PackedVector2Array()
	for shape in shapes:
		var corners := shape.corners()
		points.append_array(corners)
		for corner in corners:
			colors.append(shape.palette_point())
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = _normals(points)
	arrays[Mesh.ARRAY_TEX_UV] = colors
	return arrays


func _normals(points: PackedVector3Array) -> PackedVector3Array:
	var normals := PackedVector3Array()
	for first in range(0, points.size(), 3):
		var across := points[first + 2] - points[first]
		var normal := across.cross(points[first + 1] - points[first]).normalized()
		normals.append_array([normal, normal, normal])
	return normals
