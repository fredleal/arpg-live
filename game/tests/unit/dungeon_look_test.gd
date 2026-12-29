extends GdUnitTestSuite

## Solid marks, such as items and the exit (WCAG contrast for graphics).
const SOLID := 3.0
## The see-through discs of a warning: the one that fills up, and the faint one under it.
const FILL := 2.0
const AREA := 1.4


func test_each_floor_has_its_own_place() -> void:
	assert_int(DungeonLooks.ALL.size()).is_equal(DungeonDescent.FLOORS.count())
	for floor_number in range(1, 4):
		assert_object(DungeonLooks.of(floor_number)).is_same(DungeonLooks.ALL[floor_number - 1])
	var titles := DungeonLooks.ALL.map(func(look: DungeonLook) -> String: return look.title)
	assert_array(titles).contains_exactly(["PLACE_NAVE", "PLACE_CRYPT", "PLACE_CATACOMB"])


func test_walls_floor_light_and_objects_differ_on_every_floor() -> void:
	var seen: Array = []
	for look: DungeonLook in DungeonLooks.ALL:
		assert_int(look.objects.size()).is_greater_equal(3)
		for value: Variant in [look.floor_color, look.wall_color, look.torch_color]:
			assert_bool(value in seen).is_false()
			seen.append(value)
		for object: LookObject in look.objects:
			assert_bool(object in seen).is_false()
			seen.append(object)


func test_the_catacomb_has_few_torches() -> void:
	assert_int(DungeonLooks.ALL[2].torch_percent).is_less(DungeonLooks.ALL[0].torch_percent)


func test_every_name_of_a_place_is_in_both_languages() -> void:
	var before := TranslationServer.get_locale()
	for look: DungeonLook in DungeonLooks.ALL:
		var shown: Array[String] = []
		for locale: String in ["en", "pt_BR"]:
			TranslationServer.set_locale(locale)
			shown.append(tr(look.title))
		assert_array(shown).not_contains([look.title])
		assert_str(shown[0]).is_not_equal(shown[1])
	TranslationServer.set_locale(before)


func test_the_light_is_the_one_of_the_daylight_scene() -> void:
	var day: Node = auto_free(load("res://features/room/daylight.tscn").instantiate())
	var sun: DirectionalLight3D = day.get_node("Light")
	var world: WorldEnvironment = day.get_node("Environment")

	assert_float(sun.light_energy).is_equal_approx(DungeonLook.SUN_ENERGY, 0.001)
	var ambient := world.environment.ambient_light_energy
	assert_float(ambient).is_equal_approx(DungeonLook.AMBIENT_ENERGY, 0.001)


func test_items_and_the_exit_stand_out_in_every_look() -> void:
	var marks: Array[Color] = [
		_color("res://features/loot/item_marker.tscn", "Weapon/Blade"),
		_color("res://features/dungeon/exit_marker.tscn", "Disc"),
		_color("res://features/hero/destination_marker.tscn", ""),
	]
	for look: DungeonLook in DungeonLooks.ALL:
		var floor_seen := look.lit(look.floor_color)
		for mark: Color in marks:
			assert_float(_contrast(mark, floor_seen)).is_greater_equal(SOLID)


func test_warnings_stand_out_in_every_look() -> void:
	for scene: String in ["brute/brute", "boss/boss"]:
		for look: DungeonLook in DungeonLooks.ALL:
			_check_warning("res://features/%s.tscn" % scene, look)


func _check_warning(path: String, look: DungeonLook) -> void:
	var floor_seen := look.lit(look.floor_color)
	var body: Node = auto_free(load(path).instantiate())
	var colors: Array[Color] = []
	for part: Node in body.find_children("*", "MeshInstance3D", true, false):
		var material := (part as MeshInstance3D).mesh.surface_get_material(0) as StandardMaterial3D
		if material.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
			colors.append(material.albedo_color)
	var area := floor_seen.blend(colors[0])
	assert_float(_contrast(area, floor_seen)).is_greater_equal(AREA)
	assert_float(_contrast(area.blend(colors[1]), floor_seen)).is_greater_equal(FILL)


## The color of one mesh of a scene; an empty path takes the first mesh.
func _color(scene: String, path: String) -> Color:
	var root: Node = auto_free(load(scene).instantiate())
	var mesh: MeshInstance3D = root.get_node(path) if path else root
	return (mesh.mesh.surface_get_material(0) as StandardMaterial3D).albedo_color


func _contrast(a: Color, b: Color) -> float:
	var first := a.srgb_to_linear().get_luminance() + 0.05
	var second := b.srgb_to_linear().get_luminance() + 0.05
	return maxf(first, second) / minf(first, second)
