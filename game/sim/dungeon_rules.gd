class_name DungeonRules
extends Resource
## The numbers a dungeon is generated from, so that changing them needs no code. The map is a square
## grid of cells; a room takes part of a cell, and corridors join rooms of neighbouring cells.

## Tiles of 1 meter per side of the map.
@export var size: int
## Cells per side of the map.
@export var cells: int
@export var rooms_min: int
@export var rooms_max: int
## Tiles per side of a room.
@export var room_side_min: int
@export var room_side_max: int
## In tiles.
@export var corridor_width: int
## Per room, except the one the hero starts in.
@export var enemies_min: int
@export var enemies_max: int
## The kind of enemy. None of them stands where it would notice the hero at the start.
@export var enemy: ActorStats


func cell_side() -> int:
	@warning_ignore("integer_division")
	return size / cells


## What is wrong with the numbers, or "" when a dungeon can be made of them.
func problem() -> String:
	if rooms_min < 2 or rooms_min > rooms_max or rooms_max > cells * cells:
		return "rooms_min and rooms_max must be from 2 to the number of cells, in order"
	# A tile of wall around each room keeps two rooms apart.
	if room_side_min > room_side_max or room_side_max > cell_side() - 2:
		return "room_side_min and room_side_max must be in order, at most a cell without its walls"
	if corridor_width < 1 or corridor_width > room_side_min / 2:
		return "corridor_width must be from 1 to half of room_side_min"
	if enemies_min < 1 or enemies_min > enemies_max or enemy == null:
		return "enemies_min and enemies_max must be at least 1 and in order, of a given enemy"
	return _hiding_problem()


## Every room but the first needs a whole side of tiles that the start cannot be noticed from.
func _hiding_problem() -> String:
	if enemies_max >= room_side_min:
		return "enemies_max must be under room_side_min"
	# The nearest the farthest side of a room can be: past half a room, 2 tiles of wall and a room.
	@warning_ignore("integer_division")
	var hidden := room_side_min + (room_side_min + 1) / 2 + 1
	if enemy.detection >= hidden:
		return "the detection of the enemy must be under %d with this room_side_min" % hidden
	return ""
