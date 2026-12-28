class_name GameMenu
extends CanvasLayer
## The title, the choice of class, the pause and the options of the game, and the button that
## pauses. While a screen is open the tree is paused, so the simulation makes no tick.

signal new_dungeon_chosen
signal seed_chosen(seed_value: int)
## The player wants to go on with the run of an earlier visit, as this class.
signal kept_run_chosen(id: String)
## The player wants the seed of the link, and with it the end of the kept run.
signal link_seed_chosen
## The player chose who to be. The signal of the run that starts follows.
signal class_chosen(id: String)
## The player wants to play on: the next dungeon of the save, or the one of the address.
signal play_chosen
## The player leaves the run for the town.
signal town_chosen
## The run goes on.
signal closed
## The progress of this class is gone.
signal erased(id: String)

enum Screen { NONE, TITLE, PAUSE, OPTIONS, SEED, LINK, ABOUT, CHOICE }

## Where the options are kept.
var options_path := PlayerSave.PATH
var screen := Screen.NONE
## The classes that have a kept run: the title offers to go on with each.
var kept: Array[String] = []
## The class that a link starts, whose kept run it would end.
var link_class := ""
## The class of the run that goes on behind the menu, or "" when none has begun.
var running_class := ""
## A key of `texts.csv` that the title says under its name, or "".
var notice := ""
## What the choice of class shows, and the class it marks.
var classes := HeroClasses.playable()
var last_class := ""

## The screen that the options go back to.
var options_from := Screen.TITLE

var _next_run := NextRun.new(self)
var _options := GameOptions.new()
## The screen that the page "About" goes back to.
var _about_from := Screen.OPTIONS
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


## Reads the kept options and applies them.
func apply_options(address_query: String) -> void:
	_options = GameOptions.load_from(options_path)
	last_class = str(PlayerSave.load_file(options_path).options.get("class", ""))
	_options.apply(address_query)


func open_pause() -> void:
	if screen == Screen.NONE:
		show_screen(Screen.PAUSE)


func back() -> void:
	match screen:
		Screen.OPTIONS:
			show_screen(options_from)
		Screen.ABOUT:
			show_screen(_about_from)
			_select("About")
		Screen.CHOICE:
			show_screen(Screen.TITLE)
		Screen.SEED:
			show_screen(Screen.CHOICE)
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
	TitleBackdrop.behind(_shade, next in [Screen.TITLE, Screen.CHOICE, Screen.SEED])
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
	if not named and screen == Screen.CHOICE:
		named = (_rows.find_child("Choice", false, false) as ClassChoice).marked_card()
	((named if named else buttons[0]) as Button).grab_focus()


func _fill() -> void:
	match screen:
		Screen.TITLE:
			_next_run.reset()
			TitlePage.fill(self, _rows)
		Screen.CHOICE:
			_next_run.fill(_rows)
		Screen.PAUSE:
			PausePage.fill(self, _rows)
		Screen.OPTIONS:
			OptionsPage.fill(self, _rows, _options)
		Screen.SEED:
			var pad := SeedPad.new(_rows.add_text(""))
			pad.chosen.connect(_next_run.choose_seed)
			_rows.add_child(pad)
			_rows.add_button("Back", "BACK", back)
		Screen.LINK:
			var go_on_kept := go_on.bind(link_class)
			_rows.add_child(LinkQuestion.new(go_on_kept, play.bind(link_seed_chosen.emit)))
		Screen.ABOUT:
			AboutPage.fill(_rows, back)


## Goes on with the run of this class: the one behind the menu, or else the kept one.
func go_on(id: String) -> void:
	var is_kept := kept.has(id) and id != running_class
	play(kept_run_chosen.emit.bind(id) if is_kept else Callable())


## Leaves the title for a run, after `choose` has set it up.
func play(choose: Callable) -> void:
	# A browser allows full screen only now, in a press.
	if _options.full_screen and GameOptions.full_screen_allowed():
		GameOptions.show_full_screen(true)
	notice = ""
	if choose.is_valid():
		choose.call()
	# A choice that failed says why, on the title.
	show_screen(Screen.NONE if notice.is_empty() else Screen.TITLE)


## Keeps and applies the options, which changed on the options screen.
func keep_options() -> void:
	_options.keep(options_path)
	_options.apply(_options.address_query)
	show_screen(screen)


func open_options() -> void:
	options_from = screen
	show_screen(Screen.OPTIONS)


func open_about() -> void:
	_about_from = screen
	show_screen(Screen.ABOUT)
