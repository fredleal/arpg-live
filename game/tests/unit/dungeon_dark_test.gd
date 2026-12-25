extends GdUnitTestSuite

const GAME := "res://features/dungeon/dungeon_game.tscn"


func test_the_dungeon_is_dark_with_torches_and_a_light_on_the_hero() -> void:
	var game := scene_runner(GAME)
	await game.simulate_frames(2)

	assert_object(game.find_child("Daylight", false, false)).is_null()
	var light: DungeonLight = game.find_child("DungeonLight", false, false)
	var hero: Hero = game.find_child("Hero", false, false)
	assert_object(light.hero).is_same(hero)
	assert_bool(light.lights()[0].shadow_enabled).is_true()
	var torches: TorchView = game.find_child("Torches", false, false)
	assert_int(torches.flame_count()).is_greater(0)


func test_enemies_and_the_hero_glow() -> void:
	var game := scene_runner(GAME)
	await game.simulate_frames(2)

	for name: String in ["Hero", "Bodies"]:
		var meshes := game.find_child(name, false, false).find_children(
			"*", "MeshInstance3D", true, false
		)
		var glowing := meshes.filter(
			func(mesh: MeshInstance3D) -> bool: return mesh.get_surface_override_material(0) != null
		)
		assert_array(glowing).is_not_empty()


func test_the_address_chooses_the_low_setting() -> void:
	assert_bool(LightSetting.has_shadows("")).is_true()
	assert_bool(LightSetting.has_shadows("?seed=4")).is_true()
	assert_bool(LightSetting.has_shadows("?seed=4&light=low")).is_false()
