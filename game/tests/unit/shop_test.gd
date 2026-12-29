extends GdUnitTestSuite
## What the town sells for gold, and how a run's gold and purchases live in the save.

const TABLE: GoldTable = preload("res://features/gold/gold.tres")

var _path: String


func before_test() -> void:
	_path = create_temp_dir("shop").path_join("player.json")
	DirAccess.remove_absolute(_path)


func test_the_blacksmith_takes_more_for_each_level_and_stops_at_three() -> void:
	_give(1000)

	for level in 3:
		assert_bool(Shop.buy(Shop.SMITH, _path)).is_true()
	assert_bool(Shop.buy(Shop.SMITH, _path)).is_false()

	var save := PlayerSave.load_file(_path)
	assert_int(save.purse.forge).is_equal(3)
	assert_int(save.purse.gold).is_equal(1000 - TABLE.forge_prices.reduce(func(a, b): return a + b))
	assert_int(TABLE.forge_prices[1]).is_greater(TABLE.forge_prices[0])
	assert_int(TABLE.forge_prices[2]).is_greater(TABLE.forge_prices[1])


func test_an_offer_that_is_too_expensive_takes_nothing() -> void:
	_give(TABLE.potion_price - 1)

	assert_bool(Shop.buy(Shop.HEALER, _path)).is_false()

	assert_int(PlayerSave.load_file(_path).purse.gold).is_equal(TABLE.potion_price - 1)


func test_the_healer_sells_one_potion_at_a_time_for_the_next_run() -> void:
	_give(TABLE.potion_price * 3)

	assert_bool(Shop.buy(Shop.HEALER, _path)).is_true()
	assert_bool(Shop.buy(Shop.HEALER, _path)).is_false()

	var progress := DungeonProgress.open("", _path)
	assert_int(progress.brought().size()).is_equal(1)
	progress.keep_worn(_hero(), 0)
	assert_array(progress.brought()).is_empty()
	assert_bool(Shop.buy(Shop.HEALER, _path)).is_true()


func test_the_gold_of_a_run_is_saved_when_it_is_over_and_the_weapon_place_stays() -> void:
	_give(TABLE.forge_prices[0])
	Shop.buy(Shop.SMITH, _path)
	var progress := DungeonProgress.open("", _path)

	progress.keep_worn(_hero(), 5)
	progress.win(_hero(), 7)

	assert_int(PlayerSave.load_file(_path).purse.gold).is_equal(12)
	assert_int(progress.forge()).is_equal(1)


func test_a_chosen_seed_neither_uses_nor_keeps_anything() -> void:
	_give(500)
	Shop.buy(Shop.SMITH, _path)
	Shop.buy(Shop.HEALER, _path)
	var saved := FileAccess.get_file_as_string(_path)
	var progress := DungeonProgress.open("?seed=4", _path)

	progress.win(_hero(), 9)

	assert_int(progress.forge()).is_equal(0)
	assert_array(progress.brought()).is_empty()
	assert_str(FileAccess.get_file_as_string(_path)).is_equal(saved)


func test_a_save_from_before_gold_has_none() -> void:
	var file := FileAccess.open(_path, FileAccess.WRITE)
	file.store_string('{"version": 6, "last_seed": 3, "dungeons_won": 1}')
	file.close()

	var save := PlayerSave.load_file(_path)

	assert_str(save.set_aside).is_empty()
	assert_dict(save.purse.written()).is_equal(SaveGold.new().written())
	assert_int(save.last_seed).is_equal(3)


func _give(gold: int) -> void:
	var save := PlayerSave.load_file(_path)
	save.purse.gold = gold
	save.save_file(_path)


func _hero() -> SimActor:
	return SimActor.new(1, DungeonRun.HERO_STATS, Vector2.ZERO)
