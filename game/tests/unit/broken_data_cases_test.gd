extends GdUnitTestSuite

## The cases of `broken_data_test` stay the same when a file is added.


func test_an_added_file_changes_no_case_of_another() -> void:
	var before := BrokenDataCases.of(PackedStringArray(["b.json", "d.json"]), 3)

	var after := BrokenDataCases.of(PackedStringArray(["a.json", "b.json", "c.json", "d.json"]), 3)

	assert_array(after).contains(before)


func test_each_file_has_its_own_seeds() -> void:
	var seeds := {}
	for case: Array in BrokenDataCases.of(PackedStringArray(["a.json", "b.json"]), 3):
		seeds[case[1]] = true

	assert_int(seeds.size()).is_equal(6)
