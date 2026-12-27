class_name Replay
extends Node3D
## Draws a recording: the floor of a dungeon, every actor, the hits, and the health of a fight of
## two. In the web build, `task replay:gif` drives it from the page, a few ticks per picture.

const HERO: PackedScene = preload("res://features/hero/hero.tscn")
## The first actor of a fight is its hero.
const HERO_ID := 1
## Characters. A saved recording is indented, about 100 for each command; a longer one is refused.
const MAX_LENGTH := 32_000_000
## Ticks shown after a recording ends, so that the last to die is seen falling.
const TAIL_TICKS := 60
## The smallest view in meters while the camera follows the hero through a floor.
const FLOOR_VIEW := Vector2(18, 13)
const DEFAULT_RECORDING := "res://tests/recordings/prototype_win.json"

## The recording it opens with.
@export_file("*.json") var opens := DEFAULT_RECORDING

var _bodies: Dictionary[int, Node3D] = {}
var _ticks := 0
## The recording on the screen, to start it again.
var _text := ""
## Kept, because the browser drops a callback that nothing references.
var _page_calls: Array[JavaScriptObject] = []

@onready var _world: World = $World
@onready var _effects: CombatEffects = $CombatEffects
@onready var _hud: FightHud = $Hud
@onready var _loot: LootView = $LootView
@onready var _chests: ChestView = $ChestView
@onready var _floor: FloorView = $FloorView
@onready var _exit: ExitMarker = $ExitMarker
@onready var _camera: IsoCamera = $IsoCamera
@onready var _room_view := _camera.min_view


func _ready() -> void:
	_effects.follow(_world)
	_loot.follow(_world, HERO_ID)
	_chests.follow(_world, HERO_ID)
	($WaveView as WaveView).follow(_world)
	var companion := CompanionView.new()
	add_child(companion)
	companion.follow(_world)
	_hud.restart_requested.connect(func() -> void: open(_text))
	open(FileAccess.get_file_as_string(opens))
	if OS.has_feature("web"):
		_listen_to_the_page()


## The recording in `text`, which is one or a copied situation. Problems go to `check`.
static func recording_in(text: String, check: DataCheck) -> Dictionary:
	if text.length() > MAX_LENGTH:
		check.fail("recording", "the text is too long")
		return {}
	var data: Variant = DataCheck.parse_json(text)
	if data is Dictionary and data.has("situation"):
		return Situation.read(text, check).get("recording", {})
	return data if data is Dictionary else {}


## Starts the recording in `text` from its first tick. Returns its problems.
func open(text: String) -> PackedStringArray:
	var check := DataCheck.new()
	var data := recording_in(text, check)
	var errors := check.errors if not check.errors.is_empty() else _world.play(data)
	if errors.is_empty():
		_ticks = data["ticks"]
		_text = text
		_clear_bodies()
		_show_state()
		_show_ground()
	return errors


func advance(ticks: int) -> void:
	for tick in ticks:
		_world.step()
	_show_state()


func ticks_left() -> int:
	return _ticks + TAIL_TICKS - _world.clock()


func state_hash() -> String:
	return StateHash.of(_world.simulation)


## What draws each actor, by its id.
func bodies() -> Dictionary[int, Node3D]:
	return _bodies


func _process(_delta: float) -> void:
	_show_state()


func _clear_bodies() -> void:
	for body: Node3D in _bodies.values():
		body.queue_free()
	_bodies.clear()


func _show_state() -> void:
	var actors := _world.simulation.actors()
	for each: SimActor in actors:
		if not _bodies.has(each.id):
			_add_body(each.id)
		_refresh_body(each.id)
	_show_fight(actors)
	_show_exit()
	_loot.refresh()


## A run with a floor has its own walls, and the camera follows the hero through them. Any other
## run is drawn in the room.
func _show_ground() -> void:
	var walled := _world.simulation.floor_map != null
	for part: Node in $Room.get_children():
		if part is MeshInstance3D:
			part.visible = not walled
	_floor.follow(_world, HERO_ID)
	_camera.target = _bodies[HERO_ID] if walled else null
	_camera.min_view = FLOOR_VIEW if walled else _room_view


func _add_body(actor_id: int) -> void:
	if actor_id == HERO_ID:
		var hero: Hero = HERO.instantiate()
		add_child(hero)
		hero.follow(_world, actor_id)
		_dress(hero)
		_bodies[actor_id] = hero
	else:
		_bodies[actor_id] = Enemy.add_to(self, _world, actor_id)


## As the class of the run looks. The warrior is how the hero already looks.
func _dress(hero: Hero) -> void:
	var name := _world.simulation.hero_class
	if not name.is_empty() and name != HeroClasses.WARRIOR:
		hero.dress(HeroClasses.named(name).look)


func _refresh_body(actor_id: int) -> void:
	var body := _bodies[actor_id]
	if body is Hero:
		body.refresh()
	else:
		(body as Enemy).refresh()


## Only an exit with a guard, so that whether it is shut can be seen.
func _show_exit() -> void:
	var simulation := _world.simulation
	_exit.visible = simulation.exit_guard != 0
	if _exit.visible:
		_exit.show_at(simulation.exit_point)
		_exit.show_shut(Outcome.is_shut(simulation))


## The health and the end message are of one hero against one enemy.
func _show_fight(actors: Array[SimActor]) -> void:
	_hud.visible = actors.size() == 2
	if _hud.visible:
		_hud.show_health(actors[0].health, actors[1].health)
		_hud.show_result(Outcome.of(_world.simulation, HERO_ID))


## The page calls `replayOpen(text)` and then `replayStep(ticks)`, once per picture.
func _listen_to_the_page() -> void:
	_page_calls = PageCalls.listen({"replayOpen": _open_for_page, "replayStep": _step_for_page})


func _open_for_page(arguments: Array) -> void:
	# The page decides when the run advances, so nothing may move by real time.
	_world.paused = true
	Engine.time_scale = 0.0
	var errors := open(str(arguments[0]))
	for error in errors:
		push_error(error)
	_answer_page()


func _step_for_page(arguments: Array) -> void:
	advance(int(arguments[0]))
	_answer_page()


func _answer_page() -> void:
	PageCalls.answer(get_tree(), "replayState", {"left": ticks_left(), "hash": state_hash()})


func _exit_tree() -> void:
	Engine.time_scale = 1.0
