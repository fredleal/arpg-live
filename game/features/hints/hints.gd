class_name Hints
extends CanvasLayer
## Shows the hints about the controls, one at a time, where they cover nobody and no button. A
## hint is over once the player does it, or closes it twice; one closed once waits for the next
## floor or run. It only draws, and writes what is learned (`HintMemory`).

## In screen units. A narrower screen gets a narrower hint.
const WIDTH := 440.0
## In ticks after a warning is gone. It is over too soon to read what to do about it, so its hint
## stays a while.
const LINGER := 3 * Simulation.TICKS_PER_SECOND
## In meters. So close to the exit, the hero has found it.
const AT_EXIT := 1.5

@export var orders: HeroOrders
@export var camera: Camera3D
## The buttons and texts that the hint keeps off.
@export var avoid: Array[Control] = []
## Tells whether the way to the exit is known. Without one it always is.
@export var minimap: Minimap
## On touch the button that a hint names shows its number.
@export var skills: HeroSkills

## Where the memory is kept. Without one there are no hints, as in scenes made of the game.
var path := ""

var _device := HintDevice.first()
var _progress := HintProgress.new()
## `HintMemory.load_times`, read again after a pause: the options may forget all.
var _times := {}
var _read := false
## The hints that were closed in the run `_run`.
var _closed := {}
var _run := 0
var _roll_until := 0
var _shown := HintRules.NONE
## What the hint on the screen is about.
var _about: HintMoment
var _spot := Vector2.INF

@onready var _text: Label = $Text
@onready var _close: Button = $Text/Close


func _ready() -> void:
	# A button of Godot only knows the first finger, and another one may hold the floor.
	_close.gui_input.connect(_on_close_input)


func _input(event: InputEvent) -> void:
	_device = HintDevice.of(event, _device)


func _unhandled_input(event: InputEvent) -> void:
	if _text.visible and event.is_action_pressed("hint_close"):
		close()
		get_viewport().set_input_as_handled()


func _process(_delta: float) -> void:
	if get_tree().paused:
		_read = false
		_show(HintRules.NONE)
	elif path.is_empty() or orders.world == null or orders.hero() == null:
		_show(HintRules.NONE)
	else:
		_watch(orders.hero())


## The id of the hint on the screen, or `HintRules.NONE`.
func shown() -> String:
	return _shown if _text.visible else HintRules.NONE


## The player does not want to read the hint now.
func close() -> void:
	if _shown == HintRules.NONE:
		return
	_closed[_shown] = true
	_keep(_shown, _times.get(_shown, 0) + 1)
	_show(HintRules.NONE)


func _watch(hero: SimActor) -> void:
	if not _read:
		# What the hero did before does not count anymore.
		_progress = HintProgress.new()
		_times = HintMemory.load_times(path)
		_read = true
		if _times.values().all(func(times: int) -> bool: return times == 0):
			_closed.clear()
	var simulation := orders.world.simulation
	if _run != simulation.get_instance_id():
		_run = simulation.get_instance_id()
		_closed.clear()
		_roll_until = 0
	if orders.is_over():
		_show(HintRules.NONE)
		return
	for done: String in _progress.done_by(hero):
		_keep(done, HintMemory.LEARNED)
	if _is_at_exit(hero):
		_keep(HintRules.id(HintRules.Hint.EXIT), HintMemory.LEARNED)
	var skipped := _closed.duplicate()
	for id: String in _times:
		if _times[id] >= HintMemory.LEARNED:
			skipped[id] = true
	_about = _moment(hero)
	_show(HintRules.wanted(skipped, _about))


func _moment(hero: SimActor) -> HintMoment:
	var simulation := orders.world.simulation
	var moment := HintMoment.new(hero)
	if WarningRules.is_warned(simulation, hero, hero.position):
		_roll_until = simulation.tick_count + LINGER
	moment.warned = simulation.tick_count < _roll_until
	for enemy: SimActor in orders.targets():
		moment.near += int(hero.position.distance_to(enemy.position) <= HintRules.NEAR)
		moment.in_view = moment.in_view or _sees(hero, enemy)
	# The square has no enemies, and nothing to use a skill on.
	if not orders.targets().is_empty():
		moment.read_skills(simulation)
	moment.exit_known = _is_exit_open() and (minimap == null or minimap.shows_exit())
	return moment


func _is_exit_open() -> bool:
	var simulation := orders.world.simulation
	return simulation.exit_radius > 0 and not Outcome.is_shut(simulation)


func _is_at_exit(hero: SimActor) -> bool:
	var simulation := orders.world.simulation
	var reach := simulation.exit_radius + AT_EXIT
	return _is_exit_open() and hero.position.distance_to(simulation.exit_point) <= reach


func _sees(hero: SimActor, enemy: SimActor) -> bool:
	if not FloorPoint.is_on_screen(camera, enemy.position, PointerMove.BODY_HEIGHT):
		return false
	return orders.world.simulation.sees(hero.position, enemy.position)


func _keep(id: String, times: int) -> void:
	if times > _times.get(id, 0):
		_times[id] = times
		HintMemory.keep(id, times, path)


## A hint without a free place waits for one.
func _show(id: String) -> void:
	_shown = id
	if id == HintRules.NONE:
		_text.hide()
		_number_button()
		return
	var screen := get_viewport().get_visible_rect().size
	_close.text = ControlKeys.of(_device, "× H", "× SELECT") if _is_keyed() else "×"
	var words := HintWords.of(id, _device, _about)
	_fit(words, minf(WIDTH, screen.x - HintSpot.EDGE * 2))
	var taken := HintTaken.of(camera, orders.world.simulation.actors(), avoid)
	_spot = HintSpot.pick(screen, _text.size, taken, _spot)
	_text.visible = _spot.is_finite()
	if _text.visible:
		_text.position = _spot
	_number_button()


func _number_button() -> void:
	if skills:
		skills.numbered = HintWords.slot_of(_shown, _about) if _text.visible else -1


func _is_keyed() -> bool:
	return _device != HintDevice.Kind.TOUCH


## A wrapped text is as tall as its width makes it, so the width comes first.
func _fit(words: String, width: float) -> void:
	_text.text = words
	_text.size = Vector2(width, 0)
	var least := maxf(_text.get_minimum_size().y, _close.custom_minimum_size.y)
	_text.size = Vector2(width, least)


func _on_close_input(event: InputEvent) -> void:
	if SkillButton.is_press(event):
		close()
		_close.accept_event()
