class_name HitShake
extends Node
## Shakes the picture for a moment after a strong hit or one on a group, unless the player does
## not want it (`ShakeChoice`). It goes by the clock of the world, so a replay shakes the same way.

const TICKS := 18
## How far the picture moves at first, in meters.
const METERS := 0.22

var world: World
## Tests use another file, so that they keep the choice of the player.
var choice_path := PlayerSave.PATH

var _began := -1
var _meters := METERS


func _process(_delta: float) -> void:
	var camera := get_viewport().get_camera_3d() as IsoCamera
	if camera:
		camera.picture_offset = offset_now()


## The choice is read each time, so that changing it needs no news from the options.
## A weaker shake does not take the place of a stronger one that still goes on.
func start(meters := METERS) -> void:
	if not ShakeChoice.is_on(choice_path):
		return
	if meters >= _meters or offset_now() == Vector2.ZERO:
		_meters = meters
		_began = world.clock()


func stop() -> void:
	_began = -1


## Meters across and up the screen.
func offset_now() -> Vector2:
	return Vector2.ZERO if _began < 0 else offset(world.clock() - _began) * (_meters / METERS)


## The same for the same age: it needs no random numbers.
static func offset(age: int) -> Vector2:
	if age < 0 or age >= TICKS:
		return Vector2.ZERO
	var left := 1.0 - float(age) / TICKS
	return Vector2(sin(age * 2.0 + 1.0), cos(age * 1.5)) * METERS * left * left
