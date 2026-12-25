extends GdUnitTestSuite
## The simple shapes that bodies are made of, and how they become one mesh.


func test_four_sides_make_a_box_of_the_given_size() -> void:
	var box := _shape(4, Vector2(0.5, 0.25), Vector2(0.5, 0.25))

	var corners := box.corners()

	assert_int(corners.size()).is_equal(12 * 3)
	assert_that(_bounds(corners)).is_equal(AABB(Vector3(-0.5, 0, -0.25), Vector3(1, 1, 0.5)))


func test_a_top_without_a_size_makes_a_point() -> void:
	var horn := _shape(4, Vector2.ONE, Vector2.ZERO)

	# Four sides, and two triangles below.
	assert_int(horn.corners().size()).is_equal(6 * 3)


func test_a_pair_has_the_same_shape_on_both_sides() -> void:
	var ear := _shape(4, Vector2(0.1, 0.1), Vector2.ZERO)
	ear.at = Vector3(1, 0, 0)
	ear.pair = true

	var bounds := _bounds(ear.corners())

	assert_float(bounds.position.x).is_equal_approx(-1.1, 0.001)
	assert_float(bounds.end.x).is_equal_approx(1.1, 0.001)


func test_every_face_looks_outwards() -> void:
	var shape := _shape(5, Vector2(0.4, 0.4), Vector2(0.2, 0.2))
	shape.at = Vector3(3, 0, 0)
	shape.pair = true

	var arrays := _mesh([shape]).get_mesh_arrays()

	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	for index in points.size():
		var middle := Vector3(3 * signf(points[index].x), 0.5, 0)
		assert_float(normals[index].dot(points[index] - middle)).is_greater(0.0)


func test_shapes_become_one_surface_with_a_color_each() -> void:
	var skin := _shape(4, Vector2.ONE, Vector2.ONE)
	var horn := _shape(4, Vector2.ONE, Vector2.ZERO)
	horn.color = 2

	var mesh := _mesh([skin, horn])

	assert_int(mesh.get_surface_count()).is_equal(1)
	var colors: PackedVector2Array = mesh.get_mesh_arrays()[Mesh.ARRAY_TEX_UV]
	assert_int(colors.size()).is_equal((12 + 6) * 3)
	# The middle of the first and of the third of eight pixels.
	assert_float(colors[0].x).is_equal_approx(0.5 / 8, 0.001)
	assert_float(colors[-1].x).is_equal_approx(2.5 / 8, 0.001)


func _shape(sides: int, bottom: Vector2, top: Vector2) -> BodyShape:
	var shape := BodyShape.new()
	shape.sides = sides
	shape.bottom = bottom
	shape.top = top
	shape.height = 1.0
	return shape


func _mesh(shapes: Array[BodyShape]) -> ShapeMesh:
	var mesh := ShapeMesh.new()
	mesh.shapes = shapes
	return mesh


func _bounds(corners: PackedVector3Array) -> AABB:
	var bounds := AABB(corners[0], Vector3.ZERO)
	for corner in corners:
		bounds = bounds.expand(corner)
	return bounds
