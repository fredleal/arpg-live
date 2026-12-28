class_name Dungeon
extends RefCounted
## A generated dungeon as plain data. Positions are in meters, on the floor of `rows`.

## The floor, as `FloorMap` takes it, from the corner (0, 0).
var rows: PackedStringArray
## In tiles. The hero starts in the first one.
var rooms: Array[Rect2i] = []
var start: Vector2
var exit: Vector2
var exit_room: int
## The `TileSteps` from the start and from the exit, kept so that they are counted once.
var steps_from_start: PackedInt32Array
var steps_from_exit: PackedInt32Array
## One group per room, in the order of `rooms`: where each of its enemies stands.
var enemies: Array[PackedVector2Array] = []
## How many of the last of a group are threats, by the room, on a mixed floor (`RoomMix`).
var threats: Dictionary[int, int] = {}
## The room whose last threat is the elite of the floor, or -1 for none (`EliteRooms`).
var elite_room := -1
## Where the chest of a room stands, by the room's place in `rooms`. Most rooms have none.
var chests: Dictionary[int, Vector2] = {}


func floor_map() -> FloorMap:
	return FloorMap.new(Vector2i.ZERO, rows)


## The floor with the start as `S`, the exit as `X`, each enemy as `e` and each chest as `C`.
func text() -> String:
	var lines := rows.duplicate()
	for group: PackedVector2Array in enemies:
		for position: Vector2 in group:
			_mark(lines, position, "e")
	for position: Vector2 in chests.values():
		_mark(lines, position, "C")
	_mark(lines, start, "S")
	_mark(lines, exit, "X")
	return "\n".join(lines)


static func _mark(lines: PackedStringArray, position: Vector2, mark: String) -> void:
	var tile := Vector2i(position.floor())
	lines[tile.y][tile.x] = mark
