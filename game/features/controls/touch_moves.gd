class_name TouchMoves
extends Node
## The fingers on the floor: a thumb dragged on the left walks, as the left stick does, a swipe on
## the right rolls, and a tap acts on what is there. Buttons of the screen take their own fingers.

## The share of the width, from the left, where a drag walks.
const WALK_SIDE := 0.45
## In screen units. A finger that moved less has not left its place.
const DEAD := 24.0
## In screen units and milliseconds: a swipe is that long, within that time.
const SWIPE := 90.0
const SWIPE_MSEC := 350
const MOVES: Array[StringName] = [&"move_left", &"move_right", &"move_up", &"move_down"]

@export var pointer: PointerMove
@export var action: ActionMove
@export var dash: HeroDash

## By finger: where it went down and when, and whether it has left that place.
var _fingers := {}
## The finger that walks, or -1.
var _stick := -1


func _unhandled_input(event: InputEvent) -> void:
	var touch := event as InputEventScreenTouch
	var drag := event as InputEventScreenDrag
	if touch and touch.pressed:
		var at := Time.get_ticks_msec()
		var finger := {"from": touch.position, "to": touch.position, "at": at, "moved": false}
		_fingers[touch.index] = finger
	elif touch:
		_lift(touch.index, touch.position)
	elif drag and _fingers.has(drag.index):
		_drag(drag.index, drag.position)


## Whether a finger that moved by `moved` within `msec` has swiped.
static func is_flick(moved: Vector2, msec: int) -> bool:
	return moved.length() >= SWIPE and msec <= SWIPE_MSEC


## The finger that walks, or the first one that rests on that side: where it went down ("from") and
## where it is ("to"). Empty without one.
func thumb() -> Dictionary:
	if _fingers.has(_stick):
		return _fingers[_stick]
	var width := pointer.get_viewport().get_visible_rect().size.x
	for finger: Dictionary in _fingers.values():
		if finger.from.x < width * WALK_SIDE:
			return finger
	return {}


## Forgets every finger, so that a thumb that was down walks no further.
func release() -> void:
	_fingers.clear()
	_stop()


## A release can get lost with the focus or behind a screen of the menu.
func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_PAUSED:
		release()


func _drag(index: int, to: Vector2) -> void:
	var finger: Dictionary = _fingers[index]
	finger.to = to
	var moved: Vector2 = to - finger.from
	if not finger.moved and moved.length() < DEAD:
		return
	finger.moved = true
	var width := pointer.get_viewport().get_visible_rect().size.x
	if finger.from.x < width * WALK_SIDE:
		if _stick == -1 or _stick == index:
			_stick = index
			# A thumb back in its place stands still, as a stick does.
			_walk(moved.normalized() if moved.length() >= DEAD else Vector2.ZERO)
	elif not finger.get("rolled", false):
		_swipe(finger, moved)


func _swipe(finger: Dictionary, moved: Vector2) -> void:
	if is_flick(moved, Time.get_ticks_msec() - finger.at):
		finger.rolled = true
		dash.dash_toward(action.on_floor(moved.normalized()))


func _lift(index: int, at: Vector2) -> void:
	if not _fingers.has(index):
		return
	if not _fingers[index].moved:
		pointer.tap(at)
	_fingers.erase(index)
	if index == _stick:
		_stop()


## Presses the four ways as a stick would, so that `ActionMove` walks.
func _walk(way: Vector2) -> void:
	var strengths := [-way.x, way.x, -way.y, way.y]
	for side in MOVES.size():
		if strengths[side] > 0.0:
			Input.action_press(MOVES[side], strengths[side])
		else:
			Input.action_release(MOVES[side])


func _stop() -> void:
	if _stick == -1:
		return
	_stick = -1
	for move: StringName in MOVES:
		Input.action_release(move)
