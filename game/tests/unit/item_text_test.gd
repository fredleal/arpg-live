extends GdUnitTestSuite
## What an item adds, in words, and how one on the floor compares with the worn one.

var _words := ItemText.new()


func _item(damage: int, health: int = 0, speed: float = 0.0) -> Item:
	var item := Item.new()
	item.damage = damage
	item.max_health = health
	item.speed = speed
	return item


func test_says_what_an_item_adds() -> void:
	assert_str(_words.adds(_item(4))).is_equal("+4 damage")
	assert_str(_words.adds(_item(-1, 20, 0.5))).is_equal("-1 damage, +20 health, +0.5 speed")
	assert_str(_words.adds(_item(0))).is_equal("no bonus")


func test_more_and_nothing_less_is_better() -> void:
	assert_int(ItemText.verdict(_item(7), _item(4))).is_equal(ItemText.Verdict.BETTER)
	assert_int(ItemText.verdict(_item(4), null)).is_equal(ItemText.Verdict.BETTER)


func test_less_and_nothing_more_is_worse() -> void:
	assert_int(ItemText.verdict(_item(1), _item(4))).is_equal(ItemText.Verdict.WORSE)
	assert_int(ItemText.verdict(_item(-2), null)).is_equal(ItemText.Verdict.WORSE)


func test_more_of_one_and_less_of_another_is_mixed() -> void:
	assert_int(ItemText.verdict(_item(7), _item(4, 10))).is_equal(ItemText.Verdict.MIXED)


func test_equal_numbers_are_the_same() -> void:
	assert_int(ItemText.verdict(_item(4), _item(4))).is_equal(ItemText.Verdict.SAME)


func test_the_comparison_names_the_difference() -> void:
	var text := _words.comparison(_item(7), _item(4, 10))

	assert_str(_plain(text)).is_equal("Mixed: +3 damage, -10 health")
	assert_str(_plain(_words.comparison(_item(4), _item(4)))).is_equal("Same")


func test_says_every_kind_of_bonus_with_the_own_numbers() -> void:
	var item := _item(4)
	item.bonuses = {Item.Stat.DAMAGE: 3, Item.Stat.ATTACK_SPEED: 8}

	assert_str(_words.adds(item)).is_equal("+7 damage, +8% attack speed")
	item.bonuses = {Item.Stat.REACH: 20, Item.Stat.ARMOR: 2}
	assert_str(_words.adds(item)).is_equal("+4 damage, +0.2 reach, +2 armor")


func test_the_comparison_counts_the_bonuses() -> void:
	var found := _item(4)
	found.bonuses = {Item.Stat.ARMOR: 1}

	assert_str(_plain(_words.comparison(found, _item(4)))).is_equal("Better: +1 armor")


func test_the_name_says_the_rarity_and_has_its_color() -> void:
	var item := _item(4)
	item.title = "Rusty sword"
	var names := ["Rusty sword · Common", "Rusty sword · Magic", "Rusty sword · Rare"]
	var bonuses := [{}, {Item.Stat.ARMOR: 1}, {Item.Stat.ARMOR: 1, Item.Stat.REACH: 1}]
	var colors: Array[Color] = []

	for rarity in names.size():
		item.bonuses.assign(bonuses[rarity])
		assert_str(_words.title(item)).is_equal(names[rarity])
		colors.append(ItemText.color(item))

	assert_bool(colors[0] != colors[1] and colors[1] != colors[2]).is_true()


func test_rarity_and_bonuses_are_in_portuguese() -> void:
	var locale := TranslationServer.get_locale()
	TranslationServer.set_locale("pt_BR")
	var item := _item(0)
	item.title = "Rusty sword"
	item.bonuses = {Item.Stat.ATTACK_SPEED: 8, Item.Stat.REACH: 20}

	assert_str(_words.title(item)).is_equal("Espada enferrujada · Raro")
	assert_str(_words.adds(item)).is_equal("+8% de velocidade de ataque, +0.2 de alcance")
	TranslationServer.set_locale(locale)


## Without the colors.
func _plain(text: String) -> String:
	return RegEx.create_from_string("\\[[^\\]]*\\]").sub(text, "", true)
