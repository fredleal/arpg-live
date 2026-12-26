class_name OptionGrid
extends GridContainer
## The buttons of the options screen, in two columns on a wide screen and in one on an upright one,
## so that they fit also with larger text.

## An option is another now.
signal changed

const VOLUME_STEP := 10

var _options: GameOptions


func _init(options: GameOptions, options_path: String) -> void:
	_options = options
	size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_add("Quieter", "QUIETER", _change_volume.bind(-VOLUME_STEP))
	_add("Louder", "LOUDER", _change_volume.bind(VOLUME_STEP))
	_add("Language", "LANGUAGE", _change_language)
	_add("TextSize", "TEXT_LARGE" if options.large_text else "TEXT_NORMAL", _change_text_size)
	if GameOptions.full_screen_allowed():
		var state := "FULL_SCREEN_ON" if options.full_screen else "FULL_SCREEN_OFF"
		_add("FullScreen", state, _change_full_screen)
	HintMemory.add_button(self, options_path)


func _ready() -> void:
	get_viewport().size_changed.connect(_arrange)
	_arrange()


func _arrange() -> void:
	var screen := get_viewport().get_visible_rect().size
	columns = 2 if screen.x > screen.y else 1


func _add(button_name: String, text: String, pressed: Callable) -> void:
	MenuRows.add_to(self, button_name, text, pressed)


func _change_volume(by: int) -> void:
	_options.volume = clampi(_options.volume + by, 0, 100)
	changed.emit()


func _change_language() -> void:
	_options.change_language()
	changed.emit()


func _change_text_size() -> void:
	_options.large_text = not _options.large_text
	changed.emit()


func _change_full_screen() -> void:
	_options.full_screen = not _options.full_screen
	GameOptions.show_full_screen(_options.full_screen)
	changed.emit()
