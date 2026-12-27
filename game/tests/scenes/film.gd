extends "res://features/dungeon/dungeon_game.gd"
## The published game playing a recording of a floor, for the film (`docs/film.md`): the page of
## the web build calls `filmOpen(floor, seed, text)` and then `filmStep(ticks)`, once per picture.
## Without a page it opens on the first floor of the game.

## Kept, because the browser drops a callback that nothing references.
var _page_calls: Array[JavaScriptObject] = []


func _ready() -> void:
	shows_title = false
	super()
	_hide_controls()
	if OS.has_feature("web"):
		_page_calls = PageCalls.listen({"filmOpen": _open_for_page, "filmStep": _step_for_page})


## Shows the start of `recording`, which is floor `floor_number` of the run of `seed_value`.
## Returns its problems. The floors have to be opened from the first one on, so that the numbers
## at the end are of the whole run.
func open(floor_number: int, seed_value: int, recording: Dictionary) -> PackedStringArray:
	if floor_number == 1:
		_descent = DungeonDescent.new(seed_value)
	_descent.rules.floor_number = floor_number
	_show_floor(_descent.enter(_world, []))
	var errors := _world.play(recording)
	if errors.is_empty():
		_descent.simulation = _world.simulation
		_show_run()
		_show_state()
	return errors


## The buttons that do nothing in a film: sound, camera shake and the way back to the scenes.
func _hide_controls() -> void:
	($FightSounds/Buttons as CanvasLayer).hide()
	($Hud/Shake as Control).hide()
	Navigator.hide()


func _exit_tree() -> void:
	Engine.time_scale = 1.0
	Navigator.show()


## Only counts: a recording that is played neither goes on down nor wins anything to keep.
func _on_tick(_events: Array[SimEvent]) -> void:
	_tally.add_tick(_world.simulation)


func _open_for_page(arguments: Array) -> void:
	# The page decides when the run advances, so nothing may move by real time.
	Engine.time_scale = 0.0
	var data: Variant = DataCheck.parse_json(str(arguments[2]))
	for error in open(int(arguments[0]), int(arguments[1]), data):
		push_error(error)
	_world.paused = true
	_answer_page()


func _step_for_page(arguments: Array) -> void:
	for tick in int(arguments[0]):
		_world.step()
	_answer_page()


func _answer_page() -> void:
	var state := {"hash": StateHash.of(_world.simulation)}
	PageCalls.answer(get_tree(), "filmState", state)
