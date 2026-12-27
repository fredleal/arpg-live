extends GdUnitTestSuite
## The choice of class stays inside the screen and inside its cards (`ClassChoice`).


func after_test() -> void:
	TextSize.apply(get_tree(), false)


# gdlint: disable=unused-argument
func test_one_two_or_three_classes_fit_wide_and_upright(
	count: int, size: Vector2i, test_parameters := _fits()
) -> void:
	var viewport: SubViewport = auto_free(SubViewport.new())
	viewport.size = size
	add_child(viewport)
	var classes: Array[HeroClass] = []
	for index in count:
		var each: HeroClass = HeroClasses.named("warrior").duplicate()
		classes.append(each)
	var choice := ClassChoice.new(classes, "", "NEW_DUNGEON")
	viewport.add_child(choice)
	await get_tree().process_frame
	await get_tree().process_frame

	var needed := choice.get_combined_minimum_size()

	assert_int(choice.cards().size()).is_equal(count)
	assert_float(needed.x).is_less_equal(float(size.x))
	assert_float(needed.y).is_less_equal(float(size.y))
	for card: ClassCard in choice.cards():
		var content: Control = card.get_child(0)
		var room := card.size.y - 2 * ClassCard.PADDING
		assert_float(content.get_combined_minimum_size().y).is_less_equal(room)


# gdlint: enable=unused-argument


func test_large_text_stays_inside_the_card_upright() -> void:
	var viewport: SubViewport = auto_free(SubViewport.new())
	viewport.size = Vector2i(720, 1280)
	add_child(viewport)
	TextSize.apply(get_tree(), true)
	var classes: Array[HeroClass] = [HeroClasses.named("warrior")]
	var choice := ClassChoice.new(classes, "")
	viewport.add_child(choice)
	for frame in 3:
		await get_tree().process_frame

	var card: ClassCard = choice.cards()[0]
	var content: Control = card.get_child(0)

	var room := card.size.y - 2 * ClassCard.PADDING
	assert_float(content.get_combined_minimum_size().y).is_less_equal(room)


func _fits() -> Array:
	var found := []
	for count: int in [1, 2, 3]:
		for size: Vector2i in [
			Vector2i(1280, 720),
			Vector2i(720, 1280),
			Vector2i(960, 720),
			Vector2i(720, 960),
			Vector2i(720, 720),
			Vector2i(900, 720)
		]:
			found.append([count, size])
	return found
