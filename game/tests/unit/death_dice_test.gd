extends GdUnitTestSuite
## The dice of death: the odds, what each result costs and what a save then holds.

const TABLE: DiceTable = preload("res://features/death_dice/dice.tres")
const SWORD := "res://features/loot/rusty_sword.tres"
const COAT := "res://features/loot/padded_coat.tres"
const DEATHS := 10000


func test_ten_thousand_deaths_find_each_result_within_a_point_of_its_odds() -> void:
	var found := {}
	for death in DEATHS:
		var result := DeathDice.draw(TABLE.odds, DeathDice.stream(7, death))
		found[result] = found.get(result, 0) + 1
	var wanted := {"escaped": 30, "purse": 20, "cracked": 20, "alms": 15, "looted": 10, "pact": 5}

	assert_dict(TABLE.odds).is_equal(wanted)
	for result: String in wanted:
		var percent: float = 100.0 * found.get(result, 0) / DEATHS
		print("%-8s %5.2f%% (odds %d%%)" % [result, percent, wanted[result]])
		assert_float(percent).is_between(wanted[result] - 1.0, wanted[result] + 1.0)


func test_a_torn_purse_takes_a_quarter_of_the_gold_and_keeps_the_forged_weapon() -> void:
	var save := _save(200, [])
	save.purse.forge = 2

	DeathDice.apply("purse", save, Rng.new(1))

	assert_int(save.purse.gold).is_equal(150)
	assert_int(save.purse.forge).is_equal(2)
	assert_dict(save.death.fate).contains_key_value("result", "purse")
	assert_dict(save.death.fate).contains_key_value("amount", 50)


func test_a_drawn_item_cracks_and_works_as_before() -> void:
	var save := _save(0, [SWORD])
	var damage: int = save.worn[0].damage

	DeathDice.apply("cracked", save, Rng.new(1))

	assert_bool(save.worn[0].cracked).is_true()
	assert_int(save.worn[0].damage).is_equal(damage)
	assert_bool((load(SWORD) as Item).cracked).is_false()


func test_a_cracked_item_that_is_drawn_again_is_lost() -> void:
	var save := _save(0, [SWORD])
	DeathDice.apply("cracked", save, Rng.new(1))

	DeathDice.apply("cracked", save, Rng.new(1))

	assert_array(save.worn).is_empty()
	assert_dict(save.death.fate).contains_key_value("result", "broken")


func test_one_death_never_costs_more_than_one_item() -> void:
	var save := _save(0, [SWORD, COAT])

	DeathDice.apply("cracked", save, Rng.new(1))

	assert_int(save.worn.filter(func(item: Item) -> bool: return item.cracked).size()).is_equal(1)
	assert_int(save.worn.size()).is_equal(2)


func test_alms_give_a_little_gold() -> void:
	var save := _save(10, [])

	DeathDice.apply("alms", save, Rng.new(1))

	assert_int(save.purse.gold).is_between(10 + TABLE.alms_min, 10 + TABLE.alms_max)


func test_what_is_not_possible_is_an_escape() -> void:
	# Nothing to tear and nothing to crack: the starting weapon is not a worn item. The thief and
	# the pact are not built yet.
	for result: String in ["purse", "cracked", "looted", "pact"]:
		var save := _save(0, [])
		DeathDice.apply(result, save, Rng.new(1))
		assert_dict(save.death.fate).contains_key_value("result", "escaped")


func test_the_first_three_deaths_cost_nothing_and_say_so() -> void:
	var save := _save(1000, [SWORD, COAT])

	for death in 3:
		DeathDice.die(save, death + 1)
		assert_bool(save.death.fate["free"]).is_true()
		assert_array(["escaped", "alms"]).contains([save.death.fate["result"]])

	assert_int(save.purse.gold).is_greater_equal(1000)
	assert_int(save.worn.size()).is_equal(2)
	assert_int(save.death.deaths).is_equal(3)
	DeathDice.die(save, 4)
	assert_bool(save.death.fate["free"]).is_false()


func test_the_result_and_the_crack_are_kept_and_an_older_save_still_opens() -> void:
	var path := create_temp_dir("dice").path_join("player.json")
	FileAccess.open(path, FileAccess.WRITE).store_string(
		'{"version": 7, "gold": 40, "forge": 1, "potion": false}'
	)
	var save := PlayerSave.load_file(path)
	assert_int(save.purse.gold).is_equal(40)
	assert_int(save.death.deaths).is_equal(0)
	save.worn = _save(0, [SWORD]).worn
	DeathDice.apply("cracked", save, Rng.new(1))

	save.save_file(path)
	var again := PlayerSave.load_file(path)

	assert_bool(again.worn[0].cracked).is_true()
	assert_str(again.death.fate["result"]).is_equal("cracked")
	assert_str(again.death.fate["item"]).is_equal(again.worn[0].title)


func test_a_cracked_item_is_named_so() -> void:
	var item: Item = (load(SWORD) as Item).duplicate()
	var whole := ItemText.new().title(item)

	item.cracked = true

	assert_str(ItemText.new().title(item)).is_not_equal(whole).contains(tr("CRACKED"))


func _save(gold: int, items: Array) -> PlayerSave:
	var save := PlayerSave.new()
	save.purse.gold = gold
	for path: String in items:
		save.worn.append(load(path) as Item)
	return save


func test_a_crack_stays_on_the_item_in_a_kept_run() -> void:
	var run := Simulation.new(1, Rect2(0, 0, 8, 8))
	var id := run.add_actor(load("res://features/hero/hero.tres") as ActorStats, Vector2(2, 2))
	var item: Item = (load(SWORD) as Item).duplicate()
	item.cracked = true
	Loot.give(run.actor(id), item)

	var restored := Snapshot.restore(Snapshot.take(run))

	assert_bool(restored.actor(id).worn_items()[0].cracked).is_true()


func test_a_shut_room_between_two_waves_is_a_hunt() -> void:
	var run := Simulation.new(1, Rect2(0, 0, 8, 8))
	run.add_actor(load("res://features/hero/hero.tres") as ActorStats, Vector2(2, 2))
	var arena := Arena.new(Rect2i(1, 1, 4, 4), null)
	arena.stage = Arena.Stage.SHUT
	run.waves.arenas.append(arena)

	assert_bool(DeathDice.is_hunted(run)).is_true()
