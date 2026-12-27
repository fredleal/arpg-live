extends GdUnitTestSuite
## The loot on the screen: the shapes and names on the floor, what the hero wears, and that a
## copied situation keeps both.

const SCENE := "res://tests/scenes/loot.tscn"
const HERO_ID := 1

var _scene: Node3D
var _world: World


func before_test() -> void:
	_scene = auto_free(load(SCENE).instantiate())
	add_child(_scene)
	_world = _scene.get_node("World")


func _markers() -> Array[Node]:
	return _scene.get_node("LootView/Floor").get_children().filter(
		func(marker: Node3D) -> bool: return marker.visible
	)


func _texts(label: String) -> Array:
	return _markers().map(
		func(marker: Node) -> String: return _text_of(marker.get_node("Text/Lines/" + label))
	)


## Without the colors of a comparison.
func _text_of(label: Control) -> String:
	return (label as RichTextLabel).get_parsed_text() if label is RichTextLabel else label.text


func _worn() -> String:
	var lines := _scene.get_node("LootView/Hud/Panel/Worn").get_children()
	return "\n".join(lines.map(func(line: Label) -> String: return line.text))


func _items(simulation: Simulation) -> Array:
	return simulation.floor_items.map(
		func(each: FloorItem) -> Array: return [each.item.title, each.position]
	)


func test_each_kind_lies_on_the_floor_with_its_name_and_shape() -> void:
	var names := ["Rusty sword · Common", "Padded coat · Magic", "Swift charm · Rare"]
	assert_array(_texts("Title")).contains_exactly(names)
	var shapes := ["Weapon", "Armor", "Charm"]
	for index in shapes.size():
		var marker := _markers()[index]
		var shown := shapes.filter(func(kind: String) -> bool: return marker.get_node(kind).visible)
		assert_array(shown).contains_exactly([shapes[index]])


func test_each_says_how_it_compares_before_a_swap() -> void:
	assert_array(_texts("Comparison")).contains_exactly(
		[
			"Worse: -3 damage",
			"Better: +20 health, +2 armor",
			"Better: +0.5 speed, +10% attack speed, +0.2 reach"
		]
	)


func test_the_three_worn_items_are_listed() -> void:
	assert_str(_worn()).is_equal(
		"Weapon: Sharp blade · Common (+7 damage)\nArmor: none\nCharm: none"
	)


func test_a_swap_changes_what_is_shown() -> void:
	_world.send(SimCommand.take(HERO_ID, _world.simulation.floor_items[0].id))
	for tick in 120:
		_world.step()
	var view: LootView = _scene.get_node("LootView")
	view.refresh()

	assert_str(_worn()).starts_with("Weapon: Rusty sword · Common (+4 damage)")
	assert_array(_texts("Title")).contains(["Sharp blade · Common"])
	assert_array(_texts("Comparison")).contains(["Better: +3 damage"])


func test_a_copied_situation_keeps_the_items() -> void:
	var before := _world.simulation
	var text := Situation.write(_world.recording(), before, {})
	var check := DataCheck.new()
	var data: Dictionary = Situation.read(text, check).get("recording", {})

	assert_array(check.errors).is_empty()
	assert_array(_world.open(data)).is_empty()

	assert_array(_items(_world.simulation)).is_equal(_items(before))
	assert_str(StateHash.of(_world.simulation)).is_equal(StateHash.of(before))
	var view: LootView = _scene.get_node("LootView")
	view.refresh()
	assert_str(_worn()).starts_with("Weapon: Sharp blade")


func test_the_loot_is_in_portuguese() -> void:
	var locale := TranslationServer.get_locale()
	TranslationServer.set_locale("pt_BR")
	var view: LootView = _scene.get_node("LootView")
	view.refresh()

	assert_str(_worn()).starts_with("Arma: Sharp blade · Comum (+7 de dano)\nArmadura: nada")
	assert_array(_texts("Title")).contains(["Casaco acolchoado · Mágico"])
	assert_array(_texts("Comparison")).contains(["Pior: -3 de dano"])
	TranslationServer.set_locale(locale)


func test_a_rare_item_shows_its_bonuses_and_color_on_the_floor_and_when_worn() -> void:
	var found := _world.simulation.floor_items[0]
	found.item = found.item.duplicate()
	found.item.bonuses = {Item.Stat.DAMAGE: 4, Item.Stat.REACH: 20}
	var view: LootView = _scene.get_node("LootView")
	view.refresh()

	assert_array(_texts("Adds")).contains(["+8 damage, +0.2 reach"])
	assert_array(_texts("Comparison")).contains(["Better: +1 damage, +0.2 reach"])
	var title: Label = _markers()[0].get_node("Text/Lines/Title")
	assert_that(title.self_modulate).is_equal(ItemText.color(found.item))

	_world.send(SimCommand.take(HERO_ID, found.id))
	for tick in 120:
		_world.step()
	view.refresh()

	assert_str(_worn()).starts_with("Weapon: Rusty sword · Rare (+8 damage, +0.2 reach)")
	var line: Label = view.get_node("Hud/Panel/Worn").get_child(0)
	assert_that(line.self_modulate).is_equal(ItemText.color(found.item))
