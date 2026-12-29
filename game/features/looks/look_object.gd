class_name LookObject
extends Resource
## One kind of object of a place: its shape, where it may stand and how often. None of them changes
## where one can walk.

## `ON_WALL` stands on a wall with no floor behind it, `WALL_FACE` is fixed flat on a face of a
## wall, `BY_WALL` lies on the floor along a wall and `CORNER` in a corner. What lies is under the
## warnings.
enum Place { ON_WALL, WALL_FACE, BY_WALL, CORNER }

## Its origin is on the floor: at the middle of its tile, or for `WALL_FACE` at the foot of the
## face, which looks toward +z.
@export var mesh: Mesh
@export var place := Place.ON_WALL
## Chance in percent that a place which fits gets it.
@export_range(0, 100) var chance: int
## Of one heap on the floor.
@export_range(1, 5) var pieces := 1
