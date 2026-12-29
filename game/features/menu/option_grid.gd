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
## More buttons make a fourth row, which a short screen has no room for at full height.
const MOST_IN_TWO_COLUMNS := 6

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
	_add("Screen", "SCREEN_" + _screen_key(), _change_screen)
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
	var short := screen.y < SHORT_SCREEN
	_size_buttons(MenuRows.BUTTON_SIZE, TextServer.AUTOWRAP_OFF)
	columns = 2
	# Longer texts make the buttons wider, so the grid tells what it needs.
	if get_combined_minimum_size().x > screen.x:
		columns = 1
	var tall := columns == 1 or get_child_count() > MOST_IN_TWO_COLUMNS
	var low := tall and short
	_title.visible = not low
	if low:
		_size_buttons(Vector2(MenuRows.BUTTON_SIZE.x, LOW_BUTTON), TextServer.AUTOWRAP_OFF)
	# So many do not fit in one column of a short screen: two, with texts on two lines.
	if columns == 1 and short and get_child_count() > MOST_IN_TWO_COLUMNS:
		var half := floorf((screen.x - get_theme_constant("h_separation")) / 2.0)
		_size_buttons(Vector2(half, LOW_BUTTON), TextServer.AUTOWRAP_WORD_SMART)
		add_theme_constant_override("v_separation", 1)
		columns = 2


func _size_buttons(least: Vector2, wrap: TextServer.AutowrapMode) -> void:
	for button: Button in get_children():
		button.autowrap_mode = wrap
		button.custom_minimum_size = least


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


func _screen_key() -> String:
	return "AUTO" if _options.screen.is_empty() else _options.screen.to_upper()


func _change_screen() -> void:
	var choices := GameOptions.SCREENS
	_options.screen = choices[(choices.find(_options.screen) + 1) % choices.size()]
	changed.emit()


func _change_brightness() -> void:
	_options.bright = not _options.bright
	changed.emit()


func _change_full_screen() -> void:
	_options.full_screen = not _options.full_screen
	GameOptions.show_full_screen(_options.full_screen)
	changed.emit()
