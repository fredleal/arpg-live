class_name GameMenu
extends CanvasLayer
## The title, the pause and the options of the game, and the button that pauses. While a screen
## is open the tree is paused, so the simulation makes no tick.

signal new_dungeon_chosen
signal seed_chosen(seed_value: int)
## The run goes on.
signal closed

enum Screen { NONE, TITLE, PAUSE, OPTIONS, SEED }

const VOLUME_STEP := 10

## Where the options are kept.
var options_path := PlayerSave.PATH
var screen := Screen.NONE

var _options := GameOptions.new()
## The screen that the options go back to.
var _options_from := Screen.TITLE
## What had the focus in the game, such as the end message.
var _focus_before: Control
var _tab_listener: JavaScriptObject

@onready var _pause: Button = $Pause
@onready var _shade: Control = $Shade
@onready var _rows: MenuRows = $Shade/Center/Rows


func _ready() -> void:
	_pause.pressed.connect(open_pause)
	if OS.has_feature("web"):
		_tab_listener = JavaScriptBridge.create_callback(func(_a: Array) -> void: open_pause())
		_document().addEventListener("visibilitychange", _tab_listener)


func _exit_tree() -> void:
	if screen != Screen.NONE:
		get_tree().paused = false
	if _tab_listener:
		_document().removeEventListener("visibilitychange", _tab_listener)


func _notification(what: int) -> void:
	# A browser tells about a hidden tab itself: there the focus also leaves for a text area.
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and not OS.has_feature("web"):
		open_pause()


func _unhandled_input(event: InputEvent) -> void:
	var cancels := screen != Screen.NONE and event.is_action_pressed("ui_cancel")
	if not (cancels or event.is_action_pressed("pause")):
		return
	get_viewport().set_input_as_handled()
	if screen == Screen.NONE:
		open_pause()
	else:
		back()


## Reads the kept options and applies them.
func apply_options(address_query: String) -> void:
	_options = GameOptions.load_from(options_path)
	_options.apply(address_query)


func open_pause() -> void:
	if screen == Screen.NONE:
		show_screen(Screen.PAUSE)


func back() -> void:
	match screen:
		Screen.OPTIONS:
			show_screen(_options_from)
		Screen.SEED:
			show_screen(Screen.TITLE)
		Screen.PAUSE:
			show_screen(Screen.NONE)


## Also draws the open screen again, keeping the selected button.
func show_screen(next: Screen) -> void:
	var focus := get_viewport().gui_get_focus_owner()
	if screen == Screen.NONE:
		_focus_before = focus
	var selected := str(focus.name) if focus and next == screen else ""
	screen = next
	get_tree().paused = next != Screen.NONE
	_shade.visible = next != Screen.NONE
	_pause.visible = next == Screen.NONE
	_rows.clear()
	if next == Screen.NONE:
		_leave()
		return
	_fill()
	_select(selected)


func _leave() -> void:
	if is_instance_valid(_focus_before) and _focus_before.is_visible_in_tree():
		_focus_before.grab_focus()
	closed.emit()


func _select(button_name: String) -> void:
	var buttons := _rows.find_children("*", "Button", true, false)
	var named := _rows.find_child(button_name, true, false) if button_name else null
	((named if named else buttons[0]) as Button).grab_focus()


func _fill() -> void:
	match screen:
		Screen.TITLE:
			_fill_title()
		Screen.PAUSE:
			_fill_pause()
		Screen.OPTIONS:
			_fill_options()
		Screen.SEED:
			_fill_seed()


func _fill_title() -> void:
	_rows.add_text("ARPG Live", 72)
	_rows.add_button("Continue", "CONTINUE", _play.bind(Callable()))
	_rows.add_button("NewDungeon", "NEW_DUNGEON", _play.bind(new_dungeon_chosen.emit))
	_rows.add_button("ChooseSeed", "CHOOSE_SEED", show_screen.bind(Screen.SEED))
	_rows.add_button("Options", "OPTIONS", _open_options)


func _fill_pause() -> void:
	_rows.add_text("PAUSED", 56)
	_rows.add_button("Resume", "RESUME", show_screen.bind(Screen.NONE))
	_rows.add_button("Options", "OPTIONS", _open_options)
	_rows.add_button("Title", "TO_TITLE", show_screen.bind(Screen.TITLE))


func _fill_options() -> void:
	_rows.add_text("OPTIONS", 56)
	_rows.add_text(tr("VOLUME") % _options.volume)
	_rows.add_button("Quieter", "QUIETER", _change_volume.bind(-VOLUME_STEP))
	_rows.add_button("Louder", "LOUDER", _change_volume.bind(VOLUME_STEP))
	_rows.add_button("Language", "LANGUAGE", _change_language)
	if GameOptions.full_screen_allowed():
		var state := "FULL_SCREEN_ON" if _options.full_screen else "FULL_SCREEN_OFF"
		_rows.add_button("FullScreen", state, _change_full_screen)
	_rows.add_button("Back", "BACK", back)


func _fill_seed() -> void:
	var pad := SeedPad.new(_rows.add_text(""))
	pad.chosen.connect(func(value: int) -> void: _play(seed_chosen.emit.bind(value)))
	_rows.add_child(pad)
	_rows.add_button("Back", "BACK", back)


## Leaves the title for a run, after `choose` has set it up.
func _play(choose: Callable) -> void:
	# A browser allows full screen only now, in a press.
	if _options.full_screen and GameOptions.full_screen_allowed():
		GameOptions.show_full_screen(true)
	if choose.is_valid():
		choose.call()
	show_screen(Screen.NONE)


func _open_options() -> void:
	_options_from = screen
	show_screen(Screen.OPTIONS)


func _change_volume(by: int) -> void:
	_options.volume = clampi(_options.volume + by, 0, 100)
	_keep()


func _change_language() -> void:
	var now := TranslationServer.get_locale().left(2)
	var choices := Language.CHOICES
	_options.language = choices[(choices.find(now) + 1) % choices.size()]
	# The player asks now, so `?lang=` has no say anymore.
	_keep()


func _change_full_screen() -> void:
	_options.full_screen = not _options.full_screen
	GameOptions.show_full_screen(_options.full_screen)
	_keep()


func _keep() -> void:
	_options.keep(options_path)
	_options.apply("")
	show_screen(screen)


func _document() -> JavaScriptObject:
	return JavaScriptBridge.get_interface("document")
