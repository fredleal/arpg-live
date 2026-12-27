class_name Hints
extends CanvasLayer
## Shows the hints of the first run about the controls, one at a time, where they cover nobody and
## no button. A hint is over once the player does it, and all are over when the run ends. It only
## draws, and writes what is over (`HintMemory`).

## In screen units. A narrower screen gets a narrower hint.
const WIDTH := 520.0
const UNKNOWN := -1

@export var orders: HeroOrders
@export var camera: Camera3D
## The buttons and texts that the hint keeps off.
@export var avoid: Array[Control] = []

## Where the memory is kept. Without one there are no hints, as in scenes made of the game.
var path := ""

var _device := HintDevice.first()
var _progress := HintProgress.new()
## The hints that are over, or `UNKNOWN` until read: the options may change it while paused.
var _done := UNKNOWN
## The id of the last run whose end was kept: once, so that the options can show the hints again
## after it. Not the run itself, which would stay in memory.
var _ended := 0
var _shown := HintRules.NONE
var _spot := Vector2.INF

@onready var _text: Label = $Text


func _input(event: InputEvent) -> void:
	_device = HintDevice.of(event, _device)


func _process(_delta: float) -> void:
	if get_tree().paused:
		_done = UNKNOWN
		_show(HintRules.NONE)
	elif path.is_empty() or orders.world == null or orders.hero() == null:
		_show(HintRules.NONE)
	else:
		_watch(orders.hero())


## The hint on the screen, or `HintRules.NONE`.
func shown() -> int:
	return _shown if _text.visible else HintRules.NONE


func _watch(hero: SimActor) -> void:
	if _done == UNKNOWN:
		# What the hero did before does not count anymore.
		_progress = HintProgress.new()
		_done = HintMemory.done(path)
	if orders.is_over():
		_end_run()
		return
	_keep(_done | _progress.done_by(hero))
	var closest := INF
	var in_view := false
	for enemy: SimActor in orders.targets():
		closest = minf(closest, hero.position.distance_to(enemy.position))
		in_view = in_view or _sees(hero, enemy)
	_show(HintRules.wanted(_done, hero, closest, in_view))


func _sees(hero: SimActor, enemy: SimActor) -> bool:
	if not FloorPoint.is_on_screen(camera, enemy.position, PointerMove.BODY_HEIGHT):
		return false
	return orders.world.simulation.sees(hero.position, enemy.position)


func _end_run() -> void:
	var run := orders.world.simulation.get_instance_id()
	if _ended != run:
		_ended = run
		_keep(HintRules.ALL)
	_show(HintRules.NONE)


func _keep(done: int) -> void:
	if done != _done:
		_done = done
		HintMemory.keep(_done, path)


## A hint without a free place waits for one.
func _show(hint: int) -> void:
	_shown = hint
	if hint == HintRules.NONE:
		_text.hide()
		return
	var screen := get_viewport().get_visible_rect().size
	_fit(HintRules.key(hint, _device), minf(WIDTH, screen.x - HintSpot.EDGE * 2))
	var taken := HintTaken.of(camera, orders.world.simulation.actors(), avoid)
	_spot = HintSpot.pick(screen, _text.size, taken, _spot)
	_text.visible = _spot.is_finite()
	if _text.visible:
		_text.position = _spot


## A wrapped text is as tall as its width makes it, so the width comes first.
func _fit(key: String, width: float) -> void:
	_text.text = key
	_text.size = Vector2(width, 0)
	_text.size = Vector2(width, _text.get_minimum_size().y)
