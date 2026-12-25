class_name OptionsRows
extends RefCounted
## The options screen of the menu, and what its buttons change.

const VOLUME_STEP := 10

var _options: GameOptions
var _path: String
var _changed: Callable


## `changed` is called after each change, which is already kept and applied.
func _init(options: GameOptions, path: String, changed: Callable) -> void:
	_options = options
	_path = path
	_changed = changed


func fill(rows: MenuRows, back: Callable) -> void:
	rows.add_text("OPTIONS", 56)
	rows.add_text(rows.tr("VOLUME") % _options.volume)
	rows.add_button("Quieter", "QUIETER", _change_volume.bind(-VOLUME_STEP))
	rows.add_button("Louder", "LOUDER", _change_volume.bind(VOLUME_STEP))
	rows.add_button("Language", "LANGUAGE", _change_language)
	if GameOptions.full_screen_allowed():
		var state := "FULL_SCREEN_ON" if _options.full_screen else "FULL_SCREEN_OFF"
		rows.add_button("FullScreen", state, _change_full_screen)
	rows.add_button("Back", "BACK", back)


func _change_volume(by: int) -> void:
	_options.volume = clampi(_options.volume + by, 0, 100)
	_keep()


func _change_language() -> void:
	_options.change_language()
	_keep()


func _change_full_screen() -> void:
	_options.full_screen = not _options.full_screen
	GameOptions.show_full_screen(_options.full_screen)
	_keep()


func _keep() -> void:
	_options.keep(_path)
	_options.apply(_options.address_query)
	_changed.call()
