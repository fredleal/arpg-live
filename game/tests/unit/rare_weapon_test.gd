extends GdUnitTestSuite
## The rare weapon of each class changes one of its skills, by data alone.

const CLASSES: Dictionary[String, String] = {
	"warrior": "jailer_cleaver", "archer": "starling_bow", "mage": "drowned_staff"
}
const SEEDS := 50
## What a rare skill adds or changes. The attack is compared number by number.
const CHANGED: Array[String] = ["attack", "stun", "turns", "burst"]
const RARITY: RarityRules = preload("res://features/loot/rarity.tres")

var _words := ItemText.new()


func test_each_class_finds_its_rare_one_only_in_chests() -> void:
	for id: String in CLASSES:
		var rare := _rare(id)

		assert_int(rare.bonuses.size()).is_equal(Item.MAX_BONUSES)
		assert_array(ClassLoot.of(id).chest).contains([rare])
		assert_array(ClassLoot.of(id).found).not_contains([rare])


func test_a_draw_adds_nothing_to_a_rare_one() -> void:
	var rare := _rare("warrior")
	var rng := Rng.new(1)

	for draw in SEEDS:
		assert_object(RARITY.roll(rare, rng)).is_same(rare)


func test_the_skill_of_the_worn_weapon_takes_the_place_of_the_own_one() -> void:
	for id: String in CLASSES:
		var hero := _hero(id)
		var rare := _rare(id)
		var own := hero.stats.command(rare.skill.command_name())

		assert_object(Item.skill_of(hero, own)).is_same(own)
		hero.wear(rare)
		assert_object(Item.skill_of(hero, own)).is_same(rare.skill)


func test_the_skill_is_in_the_hash_the_recording_the_snapshot_and_the_save() -> void:
	var simulation := Simulation.new(1, Rect2(0, 0, 4, 4))
	var id := simulation.add_actor(HeroClasses.named("mage").armed_stats(), Vector2.ONE)
	var rare := _rare("mage")
	Loot.give(simulation.actor(id), rare)
	var data := Recording.of_start(simulation)
	data["ticks"] = 0

	var replayed := Recording.replay(data, DataCheck.new())
	var restored := Snapshot.restore(Snapshot.take(simulation))
	var saved := LootData.read_worn(LootData.write_worn([rare]), "worn", DataCheck.new())

	assert_str(StateHash.text(simulation)).contains("skill drowned_vortex")
	assert_str(StateHash.of(replayed)).is_equal(StateHash.of(simulation))
	assert_str(StateHash.of(restored)).is_equal(StateHash.of(simulation))
	assert_object(saved[0].skill).is_same(rare.skill)


func test_a_build_without_weapon_skills_sees_a_newer_save() -> void:
	# Version 6 is the last one whose items had no `skill`.
	assert_int(PlayerSave.newest(PlayerSave.steps())).is_greater(6)


func test_data_cannot_name_a_skill_that_is_not_one() -> void:
	var check := DataCheck.new()

	LootData.read_worn([{"name": "x", "kind": "weapon", "skill": "../x"}], "worn", check)

	assert_array(check.errors).is_not_empty()


func test_the_comparison_says_what_the_weapon_changes_and_what_is_lost() -> void:
	var rare := _rare("archer")
	var plain: Item = load("res://features/loot/weapons/ash_bow.tres")
	var line := tr("CHANGES_STARLING_FAN")

	assert_str(_words.adds(rare)).contains(line)
	assert_str(_words.comparison(rare, plain)).contains(_green("+ " + line))
	assert_str(_words.comparison(plain, rare)).contains(_red("- " + line))
	assert_int(ItemText.verdict(plain, rare)).is_not_equal(ItemText.Verdict.BETTER)


func test_a_rare_skill_keeps_every_number_of_its_own_one_but_what_it_changes() -> void:
	for id: String in CLASSES:
		var variant := _rare(id).skill
		var own := AbilityBook.find(variant.command_name())

		for property: String in _numbers(own):
			if property not in CHANGED:
				assert_that(variant.get(property)).is_equal(own.get(property))
		var attack: AttackStats = variant.get("attack")
		for property: String in _numbers(own.get("attack")):
			assert_that(attack.get(property)).is_equal(own.get("attack").get(property))


func test_the_words_are_in_both_languages() -> void:
	for id: String in CLASSES:
		var rare := _rare(id)
		for locale: String in Language.CHOICES:
			var words := TranslationServer.get_translation_object(locale)
			var change: String = "CHANGES_" + rare.skill_name().to_upper()
			assert_str(words.get_message(rare.title)).is_not_empty()
			assert_str(words.get_message(change)).is_not_empty()


func _rare(id: String) -> Item:
	return load("res://features/loot/weapons/%s.tres" % CLASSES[id])


func _hero(id: String) -> SimActor:
	var simulation := Simulation.new(1, Rect2(0, 0, 4, 4))
	var stats := HeroClasses.named(id).armed_stats()
	return simulation.actor(simulation.add_actor(stats, Vector2.ONE))


## The names of the values that a file of `data` holds.
func _numbers(data: Resource) -> Array:
	var stored := data.get_property_list().filter(
		func(each: Dictionary) -> bool:
			var own: bool = each["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE
			return own and each["usage"] & PROPERTY_USAGE_STORAGE
	)
	return stored.map(func(each: Dictionary) -> String: return each["name"])


func _green(text: String) -> String:
	return ItemText.colored(text, ItemText.BETTER_COLOR)


func _red(text: String) -> String:
	return ItemText.colored(text, ItemText.WORSE_COLOR)
