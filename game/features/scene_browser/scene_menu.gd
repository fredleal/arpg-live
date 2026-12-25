extends Control
## One button per test scene and the game version. `SceneNavigator` brings the player back here.

const SELECTED: StyleBox = preload("res://core/selected.tres")

## Replaced by tests, which must not change the scene of the test runner.
var open_scene := func(path: String) -> void: get_tree().change_scene_to_file.call_deferred(path)

@onready var _buttons: VBoxContainer = $SceneList/Scenes


func _ready() -> void:
	var version: Label = $Version
	version.text = "v%s" % ProjectSettings.get_setting("application/config/version")
	for scene_name in SceneCatalog.names():
		_add_button(scene_name)
	# So that keys and a gamepad have a place to start from.
	if _buttons.get_child_count() > 0:
		(_buttons.get_child(0) as Button).grab_focus()


func _add_button(scene_name: String) -> void:
	var button := Button.new()
	button.name = scene_name
	button.text = scene_name
	# Large enough to tap on a phone.
	button.custom_minimum_size = Vector2(480, 88)
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	button.add_theme_font_size_override("font_size", 40)
	button.add_theme_stylebox_override("focus", SELECTED)
	button.pressed.connect(func() -> void: open_scene.call(SceneCatalog.path_for(scene_name)))
	_buttons.add_child(button)
