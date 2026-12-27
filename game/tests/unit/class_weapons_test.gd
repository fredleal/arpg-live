extends GdUnitTestSuite
## The weapon that drops is of the class that plays (`ClassWeapons`), and one of each class changes
## the basic attack.

const CLASSES: Array[String] = ["warrior", "archer", "mage"]
const SEEDS := 1000
const ENEMY_DROPS: DropTable = preload("res://features/loot/enemy_drops.tres")
const CHEST_DROPS: DropTable = preload("res://features/chest/chest_drops.tres")


func test_each_class_has_two_weapons_of_numbers_and_one_that_changes_the_attack() -> void:
	for id: String in CLASSES:
		var all := ClassWeapons.of(id).all()

		assert_int(all.size()).is_equal(3)
		var changing := all.filter(func(each: Item) -> bool: return each.attack != null)
		assert_int(changing.size()).is_equal(1)
		for weapon: Item in all:
			assert_int(weapon.kind).is_equal(Item.Kind.WEAPON)
			for locale: String in Language.CHOICES:
				var words := TranslationServer.get_translation_object(locale)
				assert_str(words.get_message(weapon.title)).is_not_empty()


func test_what_drops_in_many_runs_is_of_the_class() -> void:
	for id: String in CLASSES:
		var weapons := ClassWeapons.of(id)
		var own := weapons.all().map(func(each: Item) -> String: return each.title)
		var seen := {}
		var rng := Rng.new(1)
		for table: DropTable in [weapons.found_in(ENEMY_DROPS), weapons.chest_in(CHEST_DROPS)]:
			for run in SEEDS:
				var item := table.draw(rng)
				if item != null and item.kind == Item.Kind.WEAPON:
					seen[item.title] = true

		assert_array(seen.keys()).contains_exactly_in_any_order(own)


func test_a_weapon_is_as_likely_as_before() -> void:
	var table := ClassWeapons.of("warrior").found_in(ENEMY_DROPS)

	for kind: Item.Kind in Item.Kind.values():
		assert_float(_share(table, kind)).is_equal_approx(_share(ENEMY_DROPS, kind), 0.001)
	assert_float(float(table.nothing) / table.total_weight()).is_equal_approx(0.2, 0.001)


func test_a_class_without_weapons_gets_none() -> void:
	var table := ClassWeapons.of("../warrior").found_in(ENEMY_DROPS)

	assert_float(_share(table, Item.Kind.WEAPON)).is_equal(0.0)
	assert_int(table.total_weight()).is_equal(ENEMY_DROPS.total_weight())


func test_the_enemies_and_chests_of_a_run_drop_weapons_of_its_class() -> void:
	var play := DungeonPlay.new(3)
	play.limit = 1
	play.play()
	var titles := {}
	for actor: Dictionary in play.recording["actors"]:
		for item: Dictionary in actor.get("drops", {}).get("items", []):
			if item["kind"] == "weapon":
				titles[item["name"]] = true

	assert_array(titles.keys()).contains_exactly_in_any_order(["Rusty sword", "Crescent axe"])


func test_three_armors_and_three_charms_can_drop() -> void:
	for kind: Item.Kind in [Item.Kind.ARMOR, Item.Kind.CHARM]:
		var titles := {}
		for table: DropTable in [ENEMY_DROPS, CHEST_DROPS]:
			for entry: DropEntry in table.entries:
				if entry.item.kind == kind:
					titles[entry.item.title] = true

		assert_int(titles.size()).is_equal(3)


func _share(table: DropTable, kind: Item.Kind) -> float:
	var weight := 0
	for entry: DropEntry in table.entries:
		if entry.item.kind == kind:
			weight += entry.weight
	return float(weight) / table.total_weight()
