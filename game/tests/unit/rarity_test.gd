extends GdUnitTestSuite
## Rarities and bonuses of dropped items: drawn from the seed, with chances and ranges as data.

const DRAWS := 10000
const DROPS := "res://features/loot/enemy_drops.tres"


func _draw(seed_value: int, count: int) -> Array[Item]:
	var table: DropTable = load(DROPS)
	var rng := Rng.new(seed_value)
	var items: Array[Item] = []
	while items.size() < count:
		var item := table.draw(rng)
		# Gear only: a potion has no rarity.
		if item != null and item.kind != Item.Kind.POTION:
			items.append(item)
	return items


func test_the_rarities_of_many_draws_match_the_chances() -> void:
	var rules: RarityRules = load(DROPS).rarity
	var counts := [0, 0, 0]
	var total := 0.0
	for weight in rules.weights:
		total += weight

	for item in _draw(1, DRAWS):
		counts[item.bonuses.size()] += 1

	for rarity in counts.size():
		var share: float = counts[rarity] / float(DRAWS)
		print("rarity %d: chance %.3f, drawn %.3f" % [rarity, rules.weights[rarity] / total, share])
		assert_float(share).is_equal_approx(rules.weights[rarity] / total, 0.02)


func test_every_kind_of_bonus_comes_out_evenly_and_within_its_range() -> void:
	var rules: RarityRules = load(DROPS).rarity
	var counts: Dictionary[Item.Stat, int] = {}
	var all := 0

	for item in _draw(2, DRAWS):
		for stat: Item.Stat in item.bonuses:
			counts[stat] = counts.get(stat, 0) + 1
			all += 1
			assert_int(item.bonuses[stat]).is_between(rules.ranges[stat].x, rules.ranges[stat].y)

	assert_int(counts.size()).is_equal(Item.Stat.size())
	for stat: Item.Stat in counts:
		assert_float(counts[stat] / float(all)).is_equal_approx(1.0 / Item.Stat.size(), 0.02)


func test_the_same_seed_gives_the_same_items() -> void:
	var first := _draw(7, 200)
	var second := _draw(7, 200)

	for index in first.size():
		assert_str(first[index].title).is_equal(second[index].title)
		assert_dict(first[index].bonuses).is_equal(second[index].bonuses)


func test_a_draw_does_not_change_the_item_of_the_table() -> void:
	_draw(3, 200)

	for entry: DropEntry in load(DROPS).entries:
		assert_dict(entry.item.bonuses).is_empty()


func test_the_hash_has_the_bonuses_after_their_item() -> void:
	var simulation := Simulation.new(0, Rect2(-8, -8, 16, 16))
	var stats := ActorStats.new()
	stats.max_health = 10
	simulation.add_actor(stats, Vector2.ZERO)
	var sword := Item.new()
	sword.title = "Sword"
	sword.bonuses = {Item.Stat.REACH: 20, Item.Stat.DAMAGE: 2}
	simulation.actor(1).wear(sword)

	var expected := "tick 0\nactor 1 0 0 10\nworn 1 weapon Sword\nbonus damage 2\nbonus reach 20\n"
	assert_str(StateHash.text(simulation)).is_equal(expected)


func test_rules_and_bonuses_are_written_as_they_are_read() -> void:
	var table := {
		"nothing": 1,
		"items": [{"weight": 1, "name": "Sword", "kind": "weapon", "bonuses": {"armor": 2}}],
		"rarity": {"weights": [6, 3, 1], "bonuses": {"damage": [1, 4], "reach": [10, 40]}},
	}
	var check := DataCheck.new()

	var written := LootData.write_drops(LootData.read_drops(table, "drops", check))

	assert_array(check.errors).is_empty()
	assert_dict(written).is_equal(table)


func test_impossible_rules_and_bonuses_are_refused() -> void:
	var good := {"weights": [6, 3, 1], "bonuses": {"damage": [1, 4], "reach": [10, 40]}}
	var broken: Array = [
		{"weights": [0, 0, 0]},
		{"weights": [1, -1, 1]},
		{"weights": [1, 0.5, 1]},
		{"weights": [1, 1]},
		{"weights": [2000000000, 2000000000, 1]},
		{"bonuses": {}},
		{"bonuses": {"damage": [1, 4]}},
		{"bonuses": {"luck": [1, 4], "reach": [1, 2]}},
		{"bonuses": {"damage": [4, 1], "reach": [1, 2]}},
		{"bonuses": {"damage": [0, 1], "reach": [1, 2]}},
		{"bonuses": {"damage": [1, 1e12], "reach": [1, 2]}},
		{"bonuses": "damage"},
	]
	for part: Dictionary in broken:
		var check := DataCheck.new()
		var table := {"nothing": 0, "items": [], "rarity": good.merged(part, true)}

		LootData.read_drops(table, "drops", check)

		assert_array(check.errors).override_failure_message(str(part)).is_not_empty()


func test_an_item_has_at_most_two_bonuses() -> void:
	var item := {"name": "Sword", "kind": "weapon"}
	for bonuses: Dictionary in [{"damage": 1, "armor": 1, "reach": 1}, {"damage": 0}]:
		var check := DataCheck.new()

		LootData.read_worn([item.merged({"bonuses": bonuses})], "wears", check)

		assert_array(check.errors).override_failure_message(str(bonuses)).is_not_empty()
