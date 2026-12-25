extends GdUnitTestSuite

## Solid marks, such as items and the exit (WCAG contrast for graphics).
const SOLID := 3.0
## The see-through discs of a warning: the one that fills up, and the faint one under it.
const FILL := 2.0
const AREA := 1.4


func test_there_are_four_looks() -> void:
	assert_int(DungeonLooks.ALL.size()).is_greater_equal(4)


func test_the_seed_chooses_the_look() -> void:
	var seen: Dictionary[DungeonLook, bool] = {}
	for seed_value in 100:
		assert_object(DungeonLooks.of(seed_value)).is_same(DungeonLooks.of(seed_value))
		seen[DungeonLooks.of(seed_value)] = true

	assert_int(seen.size()).is_equal(DungeonLooks.ALL.size())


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
