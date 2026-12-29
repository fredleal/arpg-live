extends GdUnitTestSuite
## The places are quiet and dark, and every warning still stands out from their floors.

## The warning of an attack, item, door or enemy against the floor (WCAG contrast for graphics).
const SEEN := 3.0
## The scenes of the enemies and of the arrivals that warn, and the node of each disc or lane.
const WARNINGS: Dictionary[String, Array] = {
	"res://features/enemy/enemy.tscn": ["PrepareWarning/Area"],
	"res://features/runt/runt.tscn": ["PrepareWarning/Area"],
	"res://features/brute/brute.tscn": ["PrepareWarning/Area"],
	"res://features/boss/boss.tscn": ["PrepareWarning/Area"],
	"res://features/waves/spawn_warning.tscn": ["Area"],
	"res://features/charger/charger.tscn": ["ChargeLane/Area"],
	"res://features/healer/healer.tscn": ["HealBeam/Area"],
}
## A part of each mark that has to be seen: items, and the exit when open and when shut.
const MARKS: Dictionary[String, Array] = {
	"res://features/loot/item_marker.tscn":
	["Weapon/Blade", "Armor/Chest", "Charm/Gem", "Potion/Flask"],
	"res://features/dungeon/exit_marker.tscn": ["Disc", "Bars/First"],
	"res://features/combat/arrow.tscn": ["Tip"],
}
## The common enemies, whose skins are bone and bruised flesh.
const SKINS: Array[String] = ["enemy/enemy", "runt/runt", "archer/archer", "charger/charger"]


func after_test() -> void:
	Brightness.high = false


func test_the_places_are_grey_brown_or_dark_blue() -> void:
	for look: DungeonLook in DungeonLooks.ALL:
		var places: Array[Color] = [look.floor_color, look.wall_color, look.background]
		# Coloured windows, flames and bones are meant to be seen.
		for object: LookObject in look.objects.filter(_is_of_the_place):
			var material := (object.mesh as ShapeMesh).material as StandardMaterial3D
			places.append_array((material.albedo_texture as GradientTexture1D).gradient.colors)
		for color: Color in places:
			assert_bool(_is_quiet(color)).override_failure_message(str(color)).is_true()


func test_every_warning_has_an_edge_that_stands_out_from_the_floor() -> void:
	for scene: String in WARNINGS:
		var body: Node = auto_free(load(scene).instantiate())
		add_child(body)
		for path: String in WARNINGS[scene]:
			var edges := _edges(body.get_node(path))
			assert_array(edges).override_failure_message(scene).is_not_empty()
			for edge: MeshInstance3D in edges:
				_check_in_every_look(_albedo(edge), scene)


func test_the_lanes_of_arrows_have_edges_that_stand_out() -> void:
	# The boss fills its lanes with another color than the archer.
	for scene: String in ["archer/archer", "boss/boss"]:
		var body: Node = auto_free(load("res://features/%s.tscn" % scene).instantiate())
		add_child(body)
		var warning: VolleyWarning = body.find_child("VolleyWarning")

		var edges := _edges(warning)
		assert_array(edges).override_failure_message(scene).has_size(1)
		_check_in_every_look(_albedo(edges[0]), scene)


func test_items_doors_and_arrows_stand_out_from_the_floor() -> void:
	for scene: String in MARKS:
		var mark: Node = auto_free(load(scene).instantiate())
		for path: String in MARKS[scene]:
			var mesh: MeshInstance3D = mark.get_node(path)
			var material: StandardMaterial3D = mesh.mesh.surface_get_material(0)
			# No light: the dark cannot hide it.
			assert_int(material.shading_mode).is_equal(BaseMaterial3D.SHADING_MODE_UNSHADED)
			_check_in_every_look(material.albedo_color, scene + ":" + path)


func test_common_enemies_are_bone_and_bruised_flesh_and_stand_out() -> void:
	for scene: String in SKINS:
		var body: Node = auto_free(load("res://features/%s.tscn" % scene).instantiate())
		var mesh: PrimitiveMesh = body.get_node("Pose/Body").mesh
		var skin := (mesh.material as StandardMaterial3D).albedo_texture as GradientTexture1D
		var main := skin.gradient.colors[0]
		# Pale, or toward violet: never a plain red or an orange.
		var bruised := main.h >= 0.7 and main.h <= 0.95
		assert_bool(main.s <= 0.25 or bruised).override_failure_message(scene).is_true()
		for look: DungeonLook in DungeonLooks.ALL:
			_check_contrast(look.lit(main, Brightness.HIGH_AMBIENT), look, scene)


func test_the_dungeon_is_darker_and_the_option_lifts_its_shadows() -> void:
	var light: DungeonLight = auto_free(
		load("res://features/light/dungeon_light.tscn").instantiate()
	)
	add_child(light)
	var world: WorldEnvironment = light.get_node("Environment")
	await await_idle_frame()
	assert_float(world.environment.ambient_light_energy).is_equal_approx(Brightness.AMBIENT, 0.001)

	Brightness.high = true
	await await_idle_frame()

	assert_float(world.environment.ambient_light_energy).is_greater(Brightness.AMBIENT * 3)


func _is_of_the_place(object: LookObject) -> bool:
	var file := object.resource_path.get_file().get_basename()
	return file in ["column", "broken_bench", "tomb", "low_vault", "earth"]


## A grey, or a brown or blue that is not strong. By how far its channels are apart, because the
## saturation of a very dark color says little.
func _is_quiet(color: Color) -> bool:
	var apart := color.s * color.v
	if apart <= 0.04:
		return true
	var brown := color.h <= 0.12
	var blue := color.h >= 0.55 and color.h <= 0.68
	return (brown or blue) and apart <= 0.2 and color.v <= 0.55


## Against the floor where it is brightest, with the shadows lifted as far as the option goes.
func _check_in_every_look(mark: Color, what: String) -> void:
	for look: DungeonLook in DungeonLooks.ALL:
		_check_contrast(mark, look, what)


func _check_contrast(mark: Color, look: DungeonLook, what: String) -> void:
	var floor_seen := look.lit(look.floor_color, Brightness.HIGH_AMBIENT)
	var first := mark.srgb_to_linear().get_luminance() + 0.05
	var second := floor_seen.srgb_to_linear().get_luminance() + 0.05
	var contrast := maxf(first, second) / minf(first, second)
	assert_float(contrast).override_failure_message("%s %.2f" % [what, contrast]).is_greater_equal(
		SEEN
	)


func _edges(area: Node) -> Array[Node]:
	return area.get_children().filter(
		func(child: Node) -> bool: return child.name.begins_with("Edge")
	)


func _albedo(mesh: GeometryInstance3D) -> Color:
	var material := mesh.material_override as StandardMaterial3D
	assert_int(material.shading_mode).is_equal(BaseMaterial3D.SHADING_MODE_UNSHADED)
	assert_int(material.transparency).is_equal(BaseMaterial3D.TRANSPARENCY_DISABLED)
	return material.albedo_color


func test_magic_lights_the_floor_without_another_lamp() -> void:
	var pool: MeshInstance3D = auto_free(LightPool.under(MagicView.BOLT_COLOR, 1.2))
	var material := pool.material_override as StandardMaterial3D

	assert_int(material.shading_mode).is_equal(BaseMaterial3D.SHADING_MODE_UNSHADED)
	assert_int(material.blend_mode).is_equal(BaseMaterial3D.BLEND_MODE_ADD)
	# Faint, so that a warning under it keeps its contrast.
	assert_float(material.albedo_color.a).is_less_equal(0.25)


## The hero's own blow shares the discs of a warning, and must not look like a danger.
func test_the_blow_of_the_hero_has_no_edge() -> void:
	var blow: Node = auto_free(load("res://features/blow/blow.tscn").instantiate())
	add_child(blow)

	assert_array(_edges(blow.get_node("Area/Area"))).is_empty()
