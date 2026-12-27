class_name TurnGuard
extends CanvasLayer
## What happens when the screen turns between upright and wide: the fight waits for the thumbs, a
## finger that was down walks no further, and the first upright run is told once about playing wide.

## In seconds. How long the run waits after a turn.
const HOLD := 1.0
## The option of `PlayerSave` that says the player was told.
const OPTION := "wide_tip_done"
## In screen units. The tip ends this far above the bottom, over the buttons of the fight.
const ABOVE_BOTTOM := 352.0
## Where the tip starts on a screen too short for that: under the buttons and the health on top.
const UNDER_TOP := 208.0
## How far under the middle of the screen the hero reaches.
const HERO_REACH := 60.0

@export var world: World
@export var orders: HeroOrders
@export var pointer: PointerMove

## Where the player was told is kept. Without one nothing is told, as in scenes made of the game.
var path := ""
## Only a screen that is touched can be turned in the hand.
var touch := DisplayServer.is_touchscreen_available()

var _screen := Vector2.ZERO
var _upright := false
var _seen := false
## The player was told: read once, when first needed.
var _told := false
## The tip is up, also while a pause hides it.
var _open := false

@onready var _tip: Control = $Tip
@onready var _close: Button = $Tip/Rows/Close


func _ready() -> void:
	# A button of Godot only knows the first finger, and another one may hold the floor.
	_close.gui_input.connect(_on_close_input)
	get_viewport().size_changed.connect(_look)
	_look()


func _process(_delta: float) -> void:
	if get_tree().paused:
		_tip.hide()
		return
	if _wants_tip():
		_open = true
		_tell()
	_open = _open and _upright and not _is_over()
	_tip.visible = _open
	if _open:
		_place()


## A screen of this size is on. A turn is a change between taller than wide and not.
func see(screen: Vector2) -> void:
	var upright := screen.y > screen.x
	if _seen and upright != _upright:
		_turned()
	if not upright:
		close_tip()
	_screen = screen
	_upright = upright
	_seen = true


func tip_is_shown() -> bool:
	return _tip.visible


func close_tip() -> void:
	_open = false
	_tip.hide()


func _look() -> void:
	see(get_viewport().get_visible_rect().size)


## Low on the screen, or on top where it would lie over the hero in the middle.
func _place() -> void:
	# A wrapped text is first as tall as a narrow box made it: it has to shrink again.
	_tip.size.y = _tip.get_combined_minimum_size().y
	var low := _screen.y - ABOVE_BOTTOM - _tip.size.y
	_tip.position.y = low if low > _screen.y / 2.0 + HERO_REACH else UNDER_TOP


func _turned() -> void:
	var held := pointer.is_held()
	pointer.release()
	if _is_over():
		return
	var hero := orders.hero()
	# Also without a held press: a browser may lift the finger before the new size arrives.
	if held or hero.order == SimActor.Order.MOVE:
		orders.move_to(hero.position)
	world.hold(HOLD)


func _is_over() -> bool:
	return orders.world == null or orders.hero() == null or orders.is_over()


func _wants_tip() -> bool:
	if _told or path.is_empty() or not (touch and _upright) or _is_over():
		return false
	_told = PlayerSave.load_file(path).options.get(OPTION) == true
	return not _told


func _tell() -> void:
	_told = true
	var error := PlayerSave.keep_option(OPTION, true, path)
	if error != OK:
		push_warning("That the tip was shown was not saved: %s" % error_string(error))


func _on_close_input(event: InputEvent) -> void:
	if SkillButton.is_press(event):
		close_tip()
		_close.accept_event()
