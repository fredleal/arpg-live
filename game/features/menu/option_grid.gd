class_name OptionGrid
extends GridContainer
## The buttons of the options screen, in two columns where they fit side by side and else in one,
## with lower buttons on a short screen.

## An option is another now.
signal changed

const VOLUME_STEP := 10
## Screens lower than this have no room for one column of full buttons.
const SHORT_SCREEN := 800.0
const LOW_BUTTON := 64.0

var _options: GameOptions
## The heading of the screen, which makes room for the buttons where there is none to spare.
var _title: Control


func _init(options: GameOptions, options_path: String, title: Control) -> void:
	_options = options
	_title = title
	size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_add("Quieter", "QUIETER", _change_volume.bind(-VOLUME_STEP))
	_add("Louder", "LOUDER", _change_volume.bind(VOLUME_STEP))
	_add("Language", "LANGUAGE", _change_language)
	_add("TextSize", "TEXT_LARGE" if options.large_text else "TEXT_NORMAL", _change_text_size)
	var light := "BRIGHTNESS_HIGH" if options.bright else "BRIGHTNESS_NORMAL"
	_add("Brightness", light, _change_brightness)
	if GameOptions.full_screen_allowed():
		var state := "FULL_SCREEN_ON" if options.full_screen else "FULL_SCREEN_OFF"
		_add("FullScreen", state, _change_full_screen)
	HintMemory.add_button(self, options_path)


func _ready() -> void:
	get_viewport().size_changed.connect(_arrange)
	_arrange()


func _arrange() -> void:
	var screen := get_viewport().get_visible_rect().size
	columns = 2
	# Longer texts make the buttons wider, so the grid tells what it needs.
	if get_combined_minimum_size().x > screen.x:
		columns = 1
	var low := columns == 1 and screen.y < SHORT_SCREEN
	_title.visible = not low
	for button: Button in get_children():
		button.custom_minimum_size.y = LOW_BUTTON if low else MenuRows.BUTTON_SIZE.y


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


func _change_brightness() -> void:
	_options.bright = not _options.bright
	changed.emit()


func _change_full_screen() -> void:
	_options.full_screen = not _options.full_screen
	GameOptions.show_full_screen(_options.full_screen)
	changed.emit()
