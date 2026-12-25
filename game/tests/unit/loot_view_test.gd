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
		func(marker: Node) -> String: return marker.get_node("Text/Lines/" + label).text
	)


func _worn() -> String:
	return _scene.get_node("LootView/Hud/Worn").text


func _items(simulation: Simulation) -> Array:
	return simulation.floor_items.map(
		func(each: FloorItem) -> Array: return [each.item.title, each.position]
	)


func test_each_kind_lies_on_the_floor_with_its_name_and_shape() -> void:
	assert_array(_texts("Title")).contains_exactly(["Rusty sword", "Padded coat", "Swift charm"])
	var shapes := ["Weapon", "Armor", "Charm"]
	for index in shapes.size():
		var marker := _markers()[index]
		var shown := shapes.filter(func(kind: String) -> bool: return marker.get_node(kind).visible)
		assert_array(shown).contains_exactly([shapes[index]])


func test_each_says_how_it_compares_before_a_swap() -> void:
	assert_array(_texts("Comparison")).contains_exactly(
		["Worse: -3 damage", "Better: +20 health", "Better: +0.5 speed"]
	)


func test_the_three_worn_items_are_listed() -> void:
	assert_str(_worn()).is_equal("Weapon: Sharp blade (+7 damage)\nArmor: none\nCharm: none")


func test_a_swap_changes_what_is_shown() -> void:
	_world.send(SimCommand.move(HERO_ID, _world.simulation.floor_items[0].position))
	for tick in 120:
		_world.step()
	var view: LootView = _scene.get_node("LootView")
	view.refresh()

	assert_str(_worn()).starts_with("Weapon: Rusty sword (+4 damage)")
	assert_array(_texts("Title")).contains(["Sharp blade"])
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

	assert_str(_worn()).starts_with("Arma: Sharp blade (+7 de dano)\nArmadura: nada")
	assert_array(_texts("Title")).contains(["Casaco acolchoado"])
	assert_array(_texts("Comparison")).contains(["Pior: -3 de dano"])
	TranslationServer.set_locale(locale)
