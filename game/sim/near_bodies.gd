class_name NearBodies
extends RefCounted
## Finds who is near a point without looking at every actor: the floor is cut into square cells, and
## each cell knows who stands in it (ADR 0029). The answer is in the order the actors were added.

## Meters a side of a cell.
const CELL := 1.6
## With this few actors, looking at all of them costs less than looking up cells.
const FEW := 16

## In the order they were added: the actor with id 1 first.
var _actors: Array[SimActor] = []
var _cells: Dictionary[Vector2i, Array] = {}
## The cell each actor stands in, in the same order.
var _cell_of: Array[Vector2i] = []
## The widest body radius. The size of a body does not change after it is added.
var _widest := 0.0


## Takes actors in the order of their ids, which start at 1. It follows where they go from then on.
func add(actor: SimActor) -> void:
	_actors.append(actor)
	var cell := _cell_at(actor.position)
	_cell_of.append(cell)
	_enter(actor.id, cell)
	_widest = maxf(_widest, actor.stats.body_radius)
	# A callable holds no reference, so the two do not keep each other alive.
	actor.on_moved = _follow


## Every actor, alive or dead, whose centre is within `reach` plus the widest radius of the point,
## and maybe some that are farther. Do not change the list: it can be the one kept here.
func around(at: Vector2, reach: float) -> Array[SimActor]:
	var far := reach + _widest
	var across := far * 2.0 / CELL + 1.0
	# A small fight or a huge reach: there are more cells to look up than actors.
	if _actors.size() <= FEW or not across * across < _actors.size():
		return _actors
	var from := _cell_at(at - Vector2(far, far))
	var to := _cell_at(at + Vector2(far, far))
	var ids: Array[int] = []
	for x in range(from.x, to.x + 1):
		for y in range(from.y, to.y + 1):
			var cell := Vector2i(x, y)
			if _cells.has(cell):
				ids.append_array(_cells[cell])
	ids.sort()
	var found: Array[SimActor] = []
	for id in ids:
		found.append(_actors[id - 1])
	return found


func _follow(actor: SimActor) -> void:
	var cell := _cell_at(actor.position)
	var before := _cell_of[actor.id - 1]
	if cell == before:
		return
	_cells[before].erase(actor.id)
	_cell_of[actor.id - 1] = cell
	_enter(actor.id, cell)


func _enter(id: int, cell: Vector2i) -> void:
	if not _cells.has(cell):
		_cells[cell] = []
	_cells[cell].append(id)


static func _cell_at(point: Vector2) -> Vector2i:
	return Vector2i((point / CELL).floor())
