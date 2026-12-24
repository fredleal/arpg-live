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
## One group per room, in the order of `rooms`: where each of its enemies stands.
var enemies: Array[PackedVector2Array] = []


func floor_map() -> FloorMap:
	return FloorMap.new(Vector2i.ZERO, rows)


## The floor with the start as `S`, the exit as `X` and each enemy as `e`.
func text() -> String:
	var lines := rows.duplicate()
	for group: PackedVector2Array in enemies:
		for position: Vector2 in group:
			_mark(lines, position, "e")
	_mark(lines, start, "S")
	_mark(lines, exit, "X")
	return "\n".join(lines)


static func _mark(lines: PackedStringArray, position: Vector2, mark: String) -> void:
	var tile := Vector2i(position.floor())
	lines[tile.y][tile.x] = mark
