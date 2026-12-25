extends GdUnitTestSuite
## A drop table from broken data with huge weights is refused: their sum would not fit the draw.


func test_a_weight_too_large_to_draw_from_is_refused() -> void:
	for key: String in ["nothing", "weight"]:
		var drops := {"nothing": 1, "items": [{"weight": 1, "name": "Sword", "kind": "weapon"}]}
		if key == "nothing":
			drops["nothing"] = 4294967298
		else:
			drops["items"][0]["weight"] = 4294967298
		var check := DataCheck.new()

		LootData.read_drops(drops, "drops", check)

		assert_array(check.errors).is_not_empty()


func test_many_weights_whose_sum_is_too_large_are_refused() -> void:
	var items := []
	for index in 20000:
		items.append({"weight": 100000, "name": "Sword", "kind": "weapon"})
	var check := DataCheck.new()

	LootData.read_drops({"nothing": 0, "items": items}, "drops", check)

	assert_array(check.errors).is_not_empty()
