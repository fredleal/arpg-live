class_name SceneNavigator
extends CanvasLayer
## The way back from any scene to the menu: a button, `Esc` and, on the web, the browser's history.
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
	var path := SceneCatalog.path_for(_address.scene_name())
	if path == SceneCatalog.START_SCENE:
		_address.show_menu()
		return
	# A direct link: put the menu behind the scene, so that back goes there first.
	if not _address.is_scene_entry():
		var scene := _address.scene_name()
		_address.show_menu()
		_address.push_scene(scene)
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
	var scene := "" if path == SceneCatalog.START_SCENE else path.get_file().get_basename()
	if scene == _address.scene_name():
		return
	if scene.is_empty():
		_address.show_menu()
	else:
		_address.push_scene(scene)


func show_for(path: String) -> void:
	_button.visible = path != SceneCatalog.START_SCENE


func _open_address() -> void:
	_going_back = false
	change_scene.call(SceneCatalog.path_for(_address.scene_name()))


func _show_for_open_scene() -> void:
	var scene := get_tree().current_scene
	if scene:
		show_for(scene.scene_file_path)
