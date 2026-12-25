class_name DamageNumbers
extends Node2D
## How much each hit took, above the one who was hit: it rises and fades. This one node draws all
## the numbers, so that many hits add no nodes and few draw calls. They go by the clock of the
## world, so they stand still with it and look the same in a replay.

## With more at the same time, the oldest go first.
const MOST := 64
const TICKS := 48
## Meters above the floor where a number starts, over the head, and how far it rises.
const START_HEIGHT := 2.5
const RISE := 1.3
## In screen units.
const SIZE := 34
const STRONG_SIZE := 52
const OUTLINE := 10
## Numbers that follow each other start this far apart, so that both can be read.
const ASIDE: Array[float] = [0.0, 26.0, -26.0]
const WIDTH := 200.0
const ON_ENEMY := Color(1, 0.95, 0.7)
const ON_HERO := Color(1, 0.35, 0.25)
const EDGE := Color(0.08, 0.05, 0.05)


class Number:
	extends RefCounted

	var text: String
	var on_floor: Vector2
	var on_hero: bool
	var strong: bool
	var aside: float
	var born: int


var world: World

var _shown: Array[Number] = []
var _count := 0


func _ready() -> void:
	# After the camera has moved, so that a number does not trail one frame behind.
	process_priority = 1
	# Over the health bars.
	z_index = 1


func _process(_delta: float) -> void:
	if not _shown.is_empty():
		_drop_old()
		queue_redraw()


func add(on_floor: Vector2, amount: int, on_hero: bool, strong: bool) -> void:
	var number := Number.new()
	number.text = str(amount)
	number.on_floor = on_floor
	number.on_hero = on_hero
	number.strong = strong
	number.aside = ASIDE[_count % ASIDE.size()]
	number.born = world.clock()
	_count += 1
	_shown.append(number)
	if _shown.size() > MOST:
		_shown.pop_front()


## Those on the screen now, the oldest first.
func shown() -> Array[Number]:
	_drop_old()
	return _shown


func clear() -> void:
	_shown.clear()
	queue_redraw()


## From 0 when a number appears to 1 when it is gone.
func progress(number: Number) -> float:
	return clampf(float(world.clock() - number.born) / TICKS, 0.0, 1.0)


## Fast at first.
static func height(share: float) -> float:
	return START_HEIGHT + RISE * (1.0 - (1.0 - share) * (1.0 - share))


## Solid for the first half.
static func opacity(share: float) -> float:
	return minf(2.0 - 2.0 * share, 1.0)


func _drop_old() -> void:
	_shown = _shown.filter(func(each: Number) -> bool: return progress(each) < 1.0)


## All the edges first: Godot draws letters of one kind in one go.
func _draw() -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	for edge: bool in [true, false]:
		for number in _shown:
			_draw_number(camera, number, edge)


func _draw_number(camera: Camera3D, number: Number, edge: bool) -> void:
	var share := progress(number)
	var over := Vector3(number.on_floor.x, height(share), number.on_floor.y)
	var at := camera.unproject_position(over) + Vector2(number.aside - WIDTH / 2, 0)
	var font := ThemeDB.fallback_font
	var size := STRONG_SIZE if number.strong else SIZE
	var color := EDGE if edge else (ON_HERO if number.on_hero else ON_ENEMY)
	color.a = opacity(share)
	var middle := HORIZONTAL_ALIGNMENT_CENTER
	if edge:
		draw_string_outline(font, at, number.text, middle, WIDTH, size, OUTLINE, color)
	else:
		draw_string(font, at, number.text, middle, WIDTH, size, color)
