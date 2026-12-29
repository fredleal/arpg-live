class_name ExitGuide
extends RefCounted
## What the sign of the exit of one floor says: whether it shows, and which door it points to.

const RULES: ExitSignRules = preload("res://features/dungeon/exit_sign.tres")

var _map: FloorMap
var _rooms: Array[Rect2i]
var _exit: Vector2
var _paths: PathFinder
var _from := Vector2i.MAX
var _door: Vector2
var _progress := Vector2i.MAX
var _waited := 0.0
var _shown := false


func _init(map: FloorMap, rooms: Array[Rect2i], exit: Vector2) -> void:
	_map = map
	_rooms = rooms
	_exit = exit
	_paths = PathFinder.new(map)


## The next door on the way from `at` to the exit, or the exit. Looked for once per tile.
func door_from(at: Vector2) -> Vector2:
	if Vector2i(at.floor()) != _from:
		_from = Vector2i(at.floor())
		var way := FloorWay.of(_paths, _map, at, _exit)
		_door = FloorWay.next_door(way, _map, _rooms, RULES.door_passed)
	return _door


## Whether the sign shows after `seconds` more. It does for good once the exit is `known`, or once
## `progress`, counts that change while the hero gets on, stayed the same for too long.
func advance(known: bool, progress: Vector2i, seconds: float) -> bool:
	_waited = 0.0 if progress != _progress else _waited + seconds
	_progress = progress
	_shown = _shown or known or _waited >= RULES.patience
	return _shown
