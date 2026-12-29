extends GdUnitTestSuite

## Files that must give empty data and be kept: not JSON, not an object, wrong values.
const SWORD := "res://features/loot/rusty_sword.tres"
const BROKEN := [
	"",
	'{"version": 1, "dungeons_won":',
	"[1, 2]",
	'{"dungeons_won": 3}',
	'{"version": 0}',
	'{"version": 1.5}',
	'{"version": 1, "dungeons_won": -1}',
	'{"version": 1, "last_seed": "seven"}',
	'{"version": 1, "options": []}',
	'{"version": 1, "options": {"sound": [1]}}',
	'{"version": 1, "coins": 5}',
	'{"version": 7, "gold": -1}',
	'{"version": 7, "potion": 1}',
	'{"version": 3, "best_times": []}',
	'{"version": 3, "best_times": {"x": 60}}',
	'{"version": 3, "best_times": {"4": 0}}',
	'{"version": 5, "run_times": []}',
	'{"version": 5, "run_times": {"4": 0}}',
	'{"version": 2, "worn": 3}',
	'{"version": 2, "worn": [{"name": "x", "kind": "hat"}]}',
	'{"version": 2, "worn": [{"name": "a", "kind": "charm"}, {"name": "b", "kind": "charm"}]}',
]

var _path: String


func before_test() -> void:
	_path = create_temp_dir("player_save").path_join("player.json")
	for file in DirAccess.get_files_at(_path.get_base_dir()):
		DirAccess.remove_absolute(_path.get_base_dir().path_join(file))


func test_the_first_visit_starts_empty() -> void:
	var save := PlayerSave.load_file(_path)

	_assert_empty(save)
	assert_str(save.set_aside).is_empty()


func test_saved_data_is_there_on_the_next_load() -> void:
	var save := PlayerSave.new()
	save.options = {"sound": false, "volume": 0.5, "name": "x"}
	save.last_seed = -2147483647
	save.dungeons_won = 3

	assert_int(save.save_file(_path)).is_equal(OK)
	var loaded := PlayerSave.load_file(_path)

	assert_dict(loaded.options).is_equal({"sound": false, "volume": 0.5, "name": "x"})
	assert_int(loaded.last_seed).is_equal(-2147483647)
	assert_int(loaded.dungeons_won).is_equal(3)
	assert_str(loaded.set_aside).is_empty()


func test_the_file_has_the_version_number() -> void:
	PlayerSave.new().save_file(_path)

	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(_path))

	assert_int(int(data["version"])).is_equal(PlayerSave.newest(PlayerSave.steps()))


func test_a_part_that_is_missing_starts_empty_and_the_others_stay() -> void:
	_write('{"version": 1, "dungeons_won": 2}')

	var save := PlayerSave.load_file(_path)

	assert_int(save.dungeons_won).is_equal(2)
	assert_dict(save.options).is_empty()
	assert_str(save.set_aside).is_empty()


func test_a_broken_file_gives_empty_data_and_is_kept() -> void:
	for text: String in BROKEN:
		_write(text)

		var save := PlayerSave.load_file(_path)

		_assert_empty(save)
		_assert_kept(save, text)


func test_a_file_of_a_newer_version_gives_empty_data_and_is_kept() -> void:
	var text := '{"version": 99, "dungeons_won": 7}'
	_write(text)

	var save := PlayerSave.load_file(_path)

	_assert_empty(save)
	_assert_kept(save, text)


func test_a_second_broken_file_does_not_replace_the_first_one() -> void:
	_write("first")
	var first := PlayerSave.load_file(_path).set_aside
	_write("second")
	var second := PlayerSave.load_file(_path).set_aside

	assert_str(FileAccess.get_file_as_string(first)).is_equal("first")
	assert_str(FileAccess.get_file_as_string(second)).is_equal("second")


func test_the_worn_items_are_there_on_the_next_load() -> void:
	var save := PlayerSave.new()
	save.worn = [load(SWORD)]

	save.save_file(_path)
	var loaded := PlayerSave.load_file(_path)

	assert_int(loaded.worn.size()).is_equal(1)
	assert_str(loaded.worn[0].title).is_equal("Rusty sword")
	assert_int(loaded.worn[0].damage).is_equal(4)


func test_a_file_of_version_1_keeps_its_data_and_wears_nothing() -> void:
	var options := '"options": {"sound": false}'
	_write('{"version": 1, %s, "last_seed": 6, "dungeons_won": 5}' % options)

	var save := PlayerSave.load_file(_path)

	assert_str(save.set_aside).is_empty()
	assert_dict(save.options).is_equal({"sound": false})
	assert_int(save.last_seed).is_equal(6)
	assert_int(save.dungeons_won).is_equal(5)
	assert_array(save.worn).is_empty()


func test_an_old_version_goes_up_one_step_at_a_time() -> void:
	var steps: Array[Callable] = [
		func(data: Dictionary) -> Dictionary: return data.merged({"trail": "a"}),
		func(data: Dictionary) -> Dictionary:
			return data.merged({"trail": data["trail"] + "b"}, true),
	]

	var from_first := PlayerSave.upgrade({"version": 1}, steps)
	var from_second := PlayerSave.upgrade({"version": 2, "trail": "z"}, steps)

	assert_dict(from_first).is_equal({"version": 3, "trail": "ab"})
	assert_dict(from_second).is_equal({"version": 3, "trail": "zb"})


func _write(text: String) -> void:
	var file := FileAccess.open(_path, FileAccess.WRITE)
	file.store_string(text)


func _assert_empty(save: PlayerSave) -> void:
	assert_dict(save.options).is_empty()
	assert_int(save.last_seed).is_equal(0)
	assert_int(save.dungeons_won).is_equal(0)


func _assert_kept(save: PlayerSave, text: String) -> void:
	assert_bool(FileAccess.file_exists(_path)).is_false()
	assert_str(save.set_aside.get_base_dir()).is_equal(_path.get_base_dir())
	assert_str(FileAccess.get_file_as_string(save.set_aside)).is_equal(text)


func test_the_bonuses_of_a_worn_item_are_kept() -> void:
	var path := "user://bonus_save_test.json"
	var item: Item = load(SWORD).duplicate()
	item.bonuses = {Item.Stat.ARMOR: 2}
	var save := PlayerSave.new()
	save.worn = [item]

	save.save_file(path)
	var loaded := PlayerSave.load_file(path)
	DirAccess.remove_absolute(path)

	assert_dict(loaded.worn[0].bonuses).is_equal(item.bonuses)


func test_a_save_of_version_3_still_loads() -> void:
	var worn := [{"name": "Rusty sword", "kind": "weapon", "damage": 4}]

	var data := PlayerSave.upgrade({"version": 3, "worn": worn}, PlayerSave.steps())

	assert_int(int(data["version"])).is_equal(PlayerSave.newest(PlayerSave.steps()))
	assert_array(data["worn"]).is_equal(worn)
