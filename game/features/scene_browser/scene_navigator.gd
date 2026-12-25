class_name SceneNavigator
extends CanvasLayer
## The way from a test scene to the menu: a button, `Esc` and, on the web, the browser history.
## It is an autoload, so a new scene gets all of it without code of its own.

## Replaced by tests, which must not change the scene of the test runner.
var change_scene := func(path: String) -> void: get_tree().change_scene_to_file.call_deferred(path)

## Stays null outside the web.
var _address: BrowserAddress
var _going_back := false

@onready var _button: Button = $Back


func _ready() -> void:
	_button.hide()
	_button.pressed.connect(back)
	get_tree().scene_changed.connect(
		func() -> void: follow(get_tree().current_scene.scene_file_path)
	)
	if OS.has_feature("web"):
		attach(BrowserAddress.new())
	else:
		# A scene started from the editor is already open and does not report a change.
		_show_for_open_scene.call_deferred()


func _unhandled_input(event: InputEvent) -> void:
	if _button.visible and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		back()


## Keeps `address` in step with the scenes and opens the one it asks for.
func attach(address: BrowserAddress) -> void:
	_address = address
	_address.on_moved(_open_address)
	var scene := _address.scene_name()
	# Without a scene in the address, the game is already open.
	if scene.is_empty():
		return
	var path := SceneCatalog.path_for(scene)
	if path == SceneCatalog.START_SCENE:
		_address.show_menu()
	# A direct link: put the menu behind the scene, so that back goes there first.
	elif not _address.is_scene_entry():
		# Read now: the menu's address has no other parameters.
		var others := BrowserAddress.other_parameters(_address.query())
		_address.show_menu()
		_address.push_scene(scene, others)
	change_scene.call(path)


func back() -> void:
	if _address == null or not _address.is_scene_entry():
		change_scene.call(SceneCatalog.START_SCENE)
	elif not _going_back:
		# The browser moves later. A second press until then must not leave the page.
		_going_back = true
		_address.go_back()


## Called for every scene that opens: shows or hides the button and writes the address.
func follow(path: String) -> void:
	show_for(path)
	if _address == null:
		return
	var scene := "" if path == _game_scene() else path.get_file().get_basename()
	if scene == _address.scene_name():
		return
	if path == SceneCatalog.START_SCENE:
		_address.show_menu()
	else:
		_address.push_scene(scene)


func show_for(path: String) -> void:
	_button.visible = path != SceneCatalog.START_SCENE and path != _game_scene()


func _open_address() -> void:
	_going_back = false
	var scene := _address.scene_name()
	change_scene.call(_game_scene() if scene.is_empty() else SceneCatalog.path_for(scene))


func _game_scene() -> String:
	return ProjectSettings.get_setting("application/run/main_scene")


func _show_for_open_scene() -> void:
	var scene := get_tree().current_scene
	if scene:
		show_for(scene.scene_file_path)
