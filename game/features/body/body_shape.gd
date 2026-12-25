@tool
class_name BodyShape
extends Resource
## One simple shape of a body: a ring of corners at the bottom and one at the top, joined by flat
## sides. Four sides make a box, and a top without a size makes a point, such as of a horn.

## Colors in the palette of a body.
const PALETTE_SIZE := 8

@export_range(3, 12) var sides := 4
## Half the width and half the depth, in meters.
@export var bottom: Vector2
@export var top: Vector2
@export var height: float
## Where the middle of the bottom is, and how the shape is turned around it, in degrees.
@export var at: Vector3
@export var turn: Vector3
## Which color of the palette it has, from 0.
@export_range(0, 7) var color: int
## Also draws it on the other side, as in a mirror: ears, horns and shoulders.
@export var pair := false


## The corners of its triangles, three for each.
func corners() -> PackedVector3Array:
	var found := PackedVector3Array()
	var place := Transform3D(Basis.from_euler(turn * PI / 180), at)
	var low := place * _ring(bottom, 0.0)
	var high := place * _ring(top, height)
	for side in sides:
		var next := (side + 1) % sides
		_add(found, low[side], high[next], high[side])
		_add(found, low[side], low[next], high[next])
	for side in range(1, sides - 1):
		_add(found, high[0], high[side], high[side + 1])
		_add(found, low[0], low[side + 1], low[side])
	if pair:
		found.append_array(_mirrored(found))
	return found


## Its color as a place on the palette, which is one row of pixels.
func palette_point() -> Vector2:
	return Vector2((color + 0.5) / PALETTE_SIZE, 0.5)


func _ring(half: Vector2, up: float) -> PackedVector3Array:
	var ring := PackedVector3Array()
	# The sides touch the box of this size, not the corners.
	var reach := half / cos(PI / sides)
	for side in sides:
		var angle := TAU * (side + 0.5) / sides
		ring.append(Vector3(-sin(angle) * reach.x, up, cos(angle) * reach.y))
	return ring


## Leaves out what a point makes flat.
func _add(to: PackedVector3Array, a: Vector3, b: Vector3, c: Vector3) -> void:
	if (b - a).cross(c - a).length_squared() > 1e-12:
		to.append_array([a, b, c])


## In the opposite order, or a mirror would turn each triangle inside out.
func _mirrored(of: PackedVector3Array) -> PackedVector3Array:
	var found := PackedVector3Array()
	for corner in of:
		found.append(corner * Vector3(-1, 1, 1))
	found.reverse()
	return found
