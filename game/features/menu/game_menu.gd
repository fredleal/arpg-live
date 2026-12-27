class_name GameMenu
extends CanvasLayer
## The title, the pause and the options of the game, and the button that pauses. While a screen
## is open the tree is paused, so the simulation makes no tick.

signal new_dungeon_chosen
signal seed_chosen(seed_value: int)
## The player wants to go on with the run of an earlier visit.
signal kept_run_chosen
## The run goes on.
signal closed

enum Screen { NONE, TITLE, PAUSE, OPTIONS, SEED }

## Where the options are kept.
var options_path := PlayerSave.PATH
var screen := Screen.NONE
## Whether an earlier visit left a run: the title then offers to go on with it.
var offers_kept_run := false
## A key of `texts.csv` that the title says under its name, or "".
var notice := ""

var _options := GameOptions.new()
## The screen that the options go back to.
var _options_from := Screen.TITLE
## What had the focus in the game, such as the end message.
var _focus_before: Control
var _tab := TabWatch.new()

@onready var _pause: Button = $Pause
@onready var _shade: Control = $Shade
@onready var _rows: MenuRows = $Shade/Center/Rows


func _ready() -> void:
	_pause.pressed.connect(open_pause)
	_tab.start(open_pause)


func _exit_tree() -> void:
	if screen != Screen.NONE:
		get_tree().paused = false
	_tab.stop()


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


## `?seed=`, `?class=` and `?scene=` go straight to the run.
static func skips_title(address_query: String) -> bool:
	return ["seed", "class", "scene"].any(
		func(key: String) -> bool:
			return not BrowserAddress.parameter(address_query, key).is_empty()
	)


## A `?class=` link alone must not replace a kept run unasked, so the title offers it first.
static func begins_on_title(address_query: String, is_kept: bool) -> bool:
	var class_alone := ["seed", "scene"].all(
		func(key: String) -> bool: return BrowserAddress.parameter(address_query, key).is_empty()
	)
	return not skips_title(address_query) or (is_kept and class_alone)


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
	if not notice.is_empty():
		var said := _rows.add_text(notice, 28)
		said.name = "Notice"
		said.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var go_on := kept_run_chosen.emit if offers_kept_run else Callable()
	var words := "CONTINUE_RUN" if offers_kept_run else "CONTINUE"
	_rows.add_button("Continue", words, _play.bind(go_on))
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
	var grid := OptionGrid.new(_options, options_path)
	grid.changed.connect(_keep)
	_rows.add_child(grid)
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
	notice = ""
	if choose.is_valid():
		choose.call()
	# A choice that failed says why, on the title.
	show_screen(Screen.NONE if notice.is_empty() else Screen.TITLE)


func _open_options() -> void:
	_options_from = screen
	show_screen(Screen.OPTIONS)


func _keep() -> void:
	_options.keep(options_path)
	_options.apply(_options.address_query)
	show_screen(screen)
