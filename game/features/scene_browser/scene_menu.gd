extends Control
## One button per test scene. On the web, `?scene=<name>` in the address opens that scene at once.

## Replaced by tests, which must not change the scene of the test runner.
var open_scene := func(path: String) -> void: get_tree().change_scene_to_file.call_deferred(path)

@onready var _buttons: VBoxContainer = $SceneList/Scenes


func _ready() -> void:
	for scene_name in SceneCatalog.names():
		_add_button(scene_name)
	if OS.has_feature("web"):
		var query: String = JavaScriptBridge.eval("window.location.search", true)
		var path := SceneCatalog.path_for(SceneCatalog.requested_name(query))
		if path != SceneCatalog.START_SCENE:
			open_scene.call(path)


func _add_button(scene_name: String) -> void:
	var button := Button.new()
	button.name = scene_name
	button.text = scene_name
	# Large enough to tap on a phone.
	button.custom_minimum_size = Vector2(480, 88)
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	button.add_theme_font_size_override("font_size", 40)
	button.pressed.connect(func() -> void: open_scene.call(SceneCatalog.path_for(scene_name)))
	_buttons.add_child(button)
