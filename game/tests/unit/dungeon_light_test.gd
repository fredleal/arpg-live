extends GdUnitTestSuite

const LIGHT: PackedScene = preload("res://features/light/dungeon_light.tscn")
const BRUTE: PackedScene = preload("res://features/brute/brute.tscn")


func test_the_renderer_draws_as_many_lights_as_the_limit() -> void:
	var setting := "rendering/limits/opengl/max_lights_per_object"

	assert_int(ProjectSettings.get_setting(setting)).is_equal(DungeonLight.MAX_LIGHTS)


func test_a_light_stands_at_each_place() -> void:
	var light := _light()

	light.show_places([Vector2(2, 3), Vector2(8, 1)])

	var lights := light.lights()
	assert_int(lights.size()).is_equal(3)
	assert_float(lights[1].position.x).is_equal(2.0)
	assert_float(lights[1].position.z).is_equal(3.0)
	assert_float(lights[2].position.x).is_equal(8.0)


func test_places_beyond_the_limit_get_no_light() -> void:
	var light := _light()
	var places: Array[Vector2] = []
	places.resize(DungeonLight.MAX_LIGHTS + 2)

	light.show_places(places)

	assert_int(light.lights().size()).is_equal(DungeonLight.MAX_LIGHTS)


func test_one_light_follows_the_hero() -> void:
	var light := _light()
	var hero: Node3D = auto_free(Node3D.new())
	add_child(hero)
	light.hero = hero

	hero.position = Vector3(4, 0, 5)
	await await_idle_frame()

	var lamp := light.lights()[0]
	assert_vector(Vector2(lamp.position.x, lamp.position.z)).is_equal(Vector2(4, 5))


func test_a_glowing_body_keeps_its_color_without_light() -> void:
	var body: Node3D = auto_free(BRUTE.instantiate())
	var torso: MeshInstance3D = body.get_node("Pose/Body")
	var shared: StandardMaterial3D = torso.mesh.surface_get_material(0)

	Glow.on(body)

	var own: StandardMaterial3D = torso.get_surface_override_material(0)
	assert_bool(own.emission_enabled).is_true()
	assert_that(own.emission).is_equal(shared.albedo_color)
	assert_object(own.emission_texture).is_same(shared.albedo_texture)
	# Other scenes use the same resource.
	assert_bool(shared.emission_enabled).is_false()


## Without a palette there is nothing to multiply by: Godot reads a missing texture as black.
func test_a_body_without_a_palette_glows_with_its_color() -> void:
	var body: Node3D = auto_free(Node3D.new())
	var part := MeshInstance3D.new()
	part.mesh = BoxMesh.new()
	var shared := StandardMaterial3D.new()
	shared.albedo_color = Color.RED
	part.mesh.surface_set_material(0, shared)
	body.add_child(part)
	part.owner = body

	Glow.on(body)

	var own: StandardMaterial3D = part.get_surface_override_material(0)
	assert_that(own.emission).is_equal(Color.RED)
	assert_int(own.emission_operator).is_equal(BaseMaterial3D.EMISSION_OP_ADD)


func test_the_warning_of_the_brute_needs_no_light() -> void:
	var body: Node3D = auto_free(BRUTE.instantiate())

	Glow.on(body)

	for part: String in ["PrepareWarning/Area", "PrepareWarning/Fill"]:
		var mesh: MeshInstance3D = body.get_node(part)
		var material: StandardMaterial3D = mesh.mesh.surface_get_material(0)
		assert_int(material.shading_mode).is_equal(BaseMaterial3D.SHADING_MODE_UNSHADED)
		assert_object(mesh.get_surface_override_material(0)).is_null()
	assert_bool((body.get_node("PrepareWarning/Mark") as Label3D).shaded).is_false()


## A material that is freed with its body, while the renderer still draws it, prints errors in a
## browser. So one glow is made for each material, and kept.
func test_bodies_of_one_kind_share_their_glow() -> void:
	var one: Node = auto_free(BRUTE.instantiate())
	var other: Node = auto_free(BRUTE.instantiate())

	Glow.on(one)
	Glow.on(other)

	var glows := func(body: Node) -> Array:
		var parts := body.find_children("*", "MeshInstance3D", true, false)
		return parts.map(
			func(part: MeshInstance3D) -> Material: return part.get_surface_override_material(0)
		)
	assert_bool(glows.call(one) == glows.call(other)).is_true()


func _light() -> DungeonLight:
	var light: DungeonLight = auto_free(LIGHT.instantiate())
	add_child(light)
	return light
