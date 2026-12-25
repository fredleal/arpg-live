extends GdUnitTestSuite

const DRAWS := 10000
const DROPS := "res://features/loot/enemy_drops.tres"


func test_the_draws_match_the_weights() -> void:
	var table: DropTable = load(DROPS)
	var rng := Rng.new(1)
	var counts: Dictionary[String, int] = {}

	for draw in DRAWS:
		var item := table.draw(rng)
		# By name: a magic or rare item is a copy of the one in the table.
		var title := "" if item == null else item.title
		counts[title] = counts.get(title, 0) + 1

	var total := float(table.total_weight())
	_assert_share(counts.get("", 0), table.nothing / total)
	for entry: DropEntry in table.entries:
		_assert_share(counts.get(entry.item.title, 0), entry.weight / total)


func test_the_same_seed_drops_the_same() -> void:
	var table: DropTable = load(DROPS)
	var first := Rng.new(7)
	var second := Rng.new(7)

	for draw in 100:
		assert_str(_described(table.draw(first))).is_equal(_described(table.draw(second)))


func _described(item: Item) -> String:
	return "" if item == null else "%s %s" % [item.title, item.bonuses]


func test_there_is_one_example_item_of_each_kind() -> void:
	var table: DropTable = load(DROPS)

	var kinds := table.entries.map(func(entry: DropEntry) -> int: return entry.item.kind)

	assert_array(kinds).contains_exactly([Item.Kind.WEAPON, Item.Kind.ARMOR, Item.Kind.CHARM])


func test_a_change_of_maximum_health_keeps_the_damage_taken() -> void:
	var health := Health.new(100)
	health.apply_damage(90)

	health.set_maximum(120)
	assert_int(health.current).is_equal(30)
	health.set_maximum(80)
	assert_int(health.current).is_equal(1)
	health.set_maximum(120)
	assert_int(health.current).is_equal(30)


func test_the_hash_has_the_items_of_a_run_that_has_them() -> void:
	var simulation := Simulation.new(0, Rect2(-8, -8, 16, 16))
	var stats := ActorStats.new()
	stats.max_health = 10
	stats.picks_up = true
	simulation.add_actor(stats, Vector2.ZERO)
	var sword: Item = load("res://features/loot/rusty_sword.tres")
	simulation.floor_items.append(FloorItem.new(1, sword, Vector2.ZERO))
	simulation.floor_items.append(FloorItem.new(2, sword, Vector2(2, 0)))

	simulation.step()

	var expected := "tick 1\nactor 1 0 0 10\nworn 1 weapon Rusty sword\n"
	expected += "item 2000 0 weapon Rusty sword\n"
	assert_str(StateHash.text(simulation)).is_equal(expected)


func test_a_recording_of_a_run_with_loot_replays_to_the_same_hash() -> void:
	var path := "res://tests/scenarios/loot_swap.json"
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	for key: String in ["name", "expect"]:
		data.erase(key)
	var check := DataCheck.new()
	var played := Recording.replay(data, check)
	var written := Recording.of_start(Recording.read(data, check).simulation)
	written["commands"] = data["commands"]
	written["ticks"] = data["ticks"]

	var replayed := Recording.replay(written, check)

	assert_array(check.errors).is_empty()
	assert_str(StateHash.text(replayed)).is_equal(StateHash.text(played))


func test_a_recording_holds_what_is_worn_at_the_start() -> void:
	var simulation := Simulation.new(0, Rect2(-8, -8, 16, 16))
	var hero_id := simulation.add_actor(DungeonRun.HERO_STATS, Vector2.ZERO)
	var coat: Item = load("res://features/loot/padded_coat.tres")
	simulation.actor(hero_id).wear(coat)
	var data := Recording.of_start(simulation)
	data["ticks"] = 0
	var check := DataCheck.new()

	var replayed := Recording.replay(data, check)

	assert_array(check.errors).is_empty()
	assert_str(StateHash.text(replayed)).is_equal(StateHash.text(simulation))
	var health := replayed.actor(hero_id).health
	assert_int(health.current).is_equal(DungeonRun.HERO_STATS.max_health + coat.max_health)


func _assert_share(count: int, expected: float) -> void:
	assert_float(count / float(DRAWS)).is_equal_approx(expected, 0.015)
