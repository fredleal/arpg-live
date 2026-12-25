extends GdUnitTestSuite
## The address and the history of the browser, as `SceneNavigator` uses them.

const NAVIGATOR := "res://features/scene_browser/scene_navigator.tscn"
const EXAMPLE := "res://tests/scenes/example.tscn"
const GAME := "res://features/dungeon/dungeon_game.tscn"


## Stands for the address bar and the history of a browser.
class FakeAddress:
	extends BrowserAddress

	var entries: Array[String] = [""]
	var at := 0
	var moved: Callable
	var backs := 0
	var parameters := ""
	var pushed := ""

	func query() -> String:
		return parameters

	func on_moved(callback: Callable) -> void:
		moved = callback

	func scene_name() -> String:
		return entries[at]

	func is_scene_entry() -> bool:
		return at > 0

	func show_menu() -> void:
		entries[at] = "start"

	func push_scene(scene: String, others: String = "") -> void:
		pushed = others
		entries = entries.slice(0, at + 1)
		entries.append(scene)
		at += 1

	func go_back() -> void:
		backs += 1


var _navigator: SceneNavigator
var _opened: Array[String]


func before_test() -> void:
	_navigator = auto_free(load(NAVIGATOR).instantiate())
	_opened = []
	_navigator.change_scene = func(path: String) -> void: _opened.append(path)
	add_child(_navigator)


func test_a_direct_link_opens_its_scene_with_the_menu_behind_it() -> void:
	var address := _attach(["example"])

	await get_tree().process_frame

	assert_array(_opened).contains_exactly([EXAMPLE])
	assert_array(address.entries).contains_exactly(["start", "example"])


func test_a_direct_link_keeps_the_other_parameters() -> void:
	var address := FakeAddress.new()
	address.entries = ["example"]
	address.parameters = "?scene=example&seed=7"

	_navigator.attach(address)

	assert_str(address.pushed).is_equal("&seed=7")


func test_an_address_without_a_scene_stays_on_the_game() -> void:
	var address := _attach([""])

	await get_tree().process_frame
	_navigator.follow(GAME)

	assert_array(_opened).is_empty()
	assert_array(address.entries).contains_exactly([""])


func test_the_address_can_ask_for_the_menu() -> void:
	var address := _attach(["start"])

	await get_tree().process_frame

	assert_array(_opened).contains_exactly([SceneCatalog.START_SCENE])
	assert_array(address.entries).contains_exactly(["start"])


func test_an_unknown_name_in_the_address_shows_the_menu() -> void:
	var address := _attach(["missing"])

	await get_tree().process_frame

	assert_array(_opened).contains_exactly([SceneCatalog.START_SCENE])
	assert_array(address.entries).contains_exactly(["start"])


func test_the_address_follows_the_scene_and_back_returns_to_the_menu() -> void:
	var address := _attach(["start"])
	_navigator.follow(EXAMPLE)

	_button().pressed.emit()
	_button().pressed.emit()

	assert_array(address.entries).contains_exactly(["start", "example"])
	assert_int(address.backs).is_equal(1)


func test_moving_in_the_history_opens_the_scene_of_the_address() -> void:
	var address := _attach(["start"])
	address.push_scene("example")

	address.moved.call()
	await get_tree().process_frame
	_navigator.follow(EXAMPLE)

	assert_array(_opened).contains_exactly([SceneCatalog.START_SCENE, EXAMPLE])
	assert_array(address.entries).contains_exactly(["start", "example"])


func _attach(entries: Array[String]) -> FakeAddress:
	var address := FakeAddress.new()
	address.entries = entries
	_navigator.attach(address)
	return address


func _button() -> Button:
	return _navigator.get_node("Back")
