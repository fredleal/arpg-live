extends GdUnitTestSuite

const FILES := ["zeta.tscn", "start.tscn", "alpha.tscn", "alpha.gd", "alpha.gd.uid", "sub/"]


func test_lists_the_other_scenes_by_name_in_order() -> void:
	var names := SceneCatalog.names_from(PackedStringArray(FILES))

	assert_array(names).contains_exactly(["alpha", "zeta"])


func test_reads_the_scene_folder() -> void:
	assert_array(SceneCatalog.names()).contains(["example"]).not_contains(["start"])


func test_path_of_a_known_name() -> void:
	assert_str(SceneCatalog.path_for("example")).is_equal("res://tests/scenes/example.tscn")


func test_unknown_names_give_the_start_scene() -> void:
	for scene_name: String in ["", "missing", "../scenes/example", "example.tscn"]:
		assert_str(SceneCatalog.path_for(scene_name)).is_equal(SceneCatalog.START_SCENE)


func test_reads_the_scene_name_from_the_address_query() -> void:
	assert_str(SceneCatalog.requested_name("?a=1&scene=example")).is_equal("example")
	assert_str(SceneCatalog.requested_name("?scene=my%20scene")).is_equal("my scene")


func test_a_query_without_a_scene_asks_for_nothing() -> void:
	for query: String in ["", "?", "?scene", "?scenery=example"]:
		assert_str(SceneCatalog.requested_name(query)).is_empty()


func test_an_address_without_a_scene_asks_for_none() -> void:
	assert_str(SceneCatalog.path_from_query("")).is_equal("")


func test_an_address_can_ask_for_the_start_scene() -> void:
	assert_str(SceneCatalog.path_from_query("?scene=start")).is_equal(SceneCatalog.START_SCENE)


func test_an_address_can_ask_for_a_test_scene() -> void:
	assert_str(SceneCatalog.path_from_query("?scene=example")).ends_with("/example.tscn")
