class_name NextRun
extends RefCounted
## What the card of a class starts: the player's next run, or the dungeon asked for before it.

var _menu: GameMenu
## What starts instead of `GameMenu.play_chosen`, and the words that say so.
var _then := Callable()
var _words := ""


func _init(menu: GameMenu) -> void:
	_menu = menu


## Back to the next run of the player.
func reset() -> void:
	_then = Callable()
	_words = ""


func fill(rows: MenuRows) -> void:
	var choice := ClassChoice.new(_menu.classes, _menu.last_class, _words)
	choice.picked.connect(_on_picked)
	choice.new_dungeon_asked.connect(_on_new_dungeon)
	choice.seed_asked.connect(_menu.show_screen.bind(GameMenu.Screen.SEED))
	choice.back_asked.connect(_menu.back)
	rows.add_child(choice)
	_warn(choice)


## Says of which classes another run would leave a hunted hero.
func _warn(choice: ClassChoice) -> void:
	var keeper: RunKeeper = _menu.get_parent().get_node_or_null("RunKeeper")
	if keeper == null:
		return
	for each: HeroClass in _menu.classes:
		if keeper.is_hunted(each.id()):
			choice.warn(_menu.tr("NEW_RUN_HUNTED") % each.shown_name())


func choose_seed(value: int) -> void:
	_then = _menu.seed_chosen.emit.bind(value)
	_words = _menu.tr("SEED") % value
	_menu.show_screen(GameMenu.Screen.CHOICE)


func _on_new_dungeon() -> void:
	_then = _menu.new_dungeon_chosen.emit
	_words = "NEW_DUNGEON"
	# The card of the last class is selected next, not the button that was pressed.
	_menu.get_viewport().gui_release_focus()
	_menu.show_screen(GameMenu.Screen.CHOICE)


func _on_picked(id: String) -> void:
	_menu.last_class = id
	PlayerSave.keep_option("class", id, _menu.options_path)
	var start := _then if _then.is_valid() else _menu.play_chosen.emit
	_menu.play(
		func() -> void:
			_menu.class_chosen.emit(id)
			start.call()
	)
