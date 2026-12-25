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
	assert_str(_words.comparison(_item(7), _item(4, 10))).is_equal("Mixed: +3 damage, -10 health")
	assert_str(_words.comparison(_item(4), _item(4))).is_equal("Same")
