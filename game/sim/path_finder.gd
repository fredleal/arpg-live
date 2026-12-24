class_name PathFinder
extends RefCounted
## The shortest way around walls (ADR 0023): A* over the corners of the walls. A shortest way only
## turns at them.

const _GOAL := -1
const _START := -1

## How many searches were made.
var searches := 0

var _map: FloorMap
## The points where a way can turn: by row, then by column.
var _corners: Array[Vector2] = []
## For each corner, the diagonal direction of its wall.
var _walls: Array[Vector2] = []
## For each corner asked about so far, the corners a way can go to from it.
var _links: Dictionary[int, PackedInt32Array] = {}


func _init(map: FloorMap) -> void:
	_map = map
	for y in range(1, map.rows.size()):
		for x in range(1, map.rows[y].length()):
			_add_corner(x, y)


## The corners to pass, in order, on the way between two floor points that see no straight line.
## Empty when there is no way. The same points always give the same way.
func find(from: Vector2, to: Vector2) -> Array[Vector2]:
	searches += 1
	# Each entry is [estimate, corner, length so far, previous corner], the best one last.
	var open: Array[Array] = []
	for index in _corners.size():
		if _corners[index] != from and _bends(index, from):
			_offer(open, [0.0, index, from.distance_to(_corners[index]), _START], to)
	var previous: Dictionary[int, int] = {}
	while not open.is_empty():
		var entry: Array = open.pop_back()
		var index: int = entry[1]
		if index == _GOAL:
			return _way(previous, entry[3])
		if previous.has(index):
			continue
		# What the start sees is only checked when it matters.
		if entry[3] == _START and not FloorSight.is_clear(_map, from, _corners[index]):
			continue
		previous[index] = entry[3]
		_expand(open, index, entry[2], to)
	return []


func _expand(open: Array[Array], index: int, length: float, to: Vector2) -> void:
	var here := _corners[index]
	if FloorSight.is_clear(_map, here, to):
		_offer(open, [0.0, _GOAL, length + here.distance_to(to), index], to)
	for next: int in _linked(index):
		_offer(open, [0.0, next, length + here.distance_to(_corners[next]), index], to)


func _offer(open: Array[Array], entry: Array, to: Vector2) -> void:
	var index: int = entry[1]
	entry[0] = entry[2] + (0.0 if index == _GOAL else _corners[index].distance_to(to))
	open.insert(open.bsearch_custom(entry, _is_worse), entry)


## Ties go to the first corner, then to the first previous one.
static func _is_worse(one: Array, other: Array) -> bool:
	if one[0] != other[0]:
		return one[0] > other[0]
	if one[1] != other[1]:
		return one[1] > other[1]
	return one[3] > other[3]


func _way(previous: Dictionary[int, int], last: int) -> Array[Vector2]:
	var way: Array[Vector2] = []
	while last != _START:
		way.push_front(_corners[last])
		last = previous[last]
	return way


func _linked(index: int) -> PackedInt32Array:
	if not _links.has(index):
		var linked := PackedInt32Array()
		var here := _corners[index]
		for next in _corners.size():
			if next == index or not _bends(index, _corners[next]) or not _bends(next, here):
				continue
			if FloorSight.is_clear(_map, here, _corners[next]):
				linked.append(next)
		_links[index] = linked
	return _links[index]


## Whether a shortest way can turn at the corner on its way to or from the point. It cannot when the
## point lies towards the wall of the corner, or straight away from it.
func _bends(index: int, point: Vector2) -> bool:
	var towards := (point - _corners[index]) * _walls[index]
	return towards.x * towards.y <= 0.0


## A corner has exactly one wall among its four tiles.
func _add_corner(x: int, y: int) -> void:
	var walls: Array[Vector2] = []
	for tile: Vector2i in [Vector2i(-1, -1), Vector2i(0, -1), Vector2i(-1, 0), Vector2i(0, 0)]:
		if _map.rows[y + tile.y][x + tile.x] == FloorMap.WALL:
			walls.append(Vector2(tile * 2 + Vector2i.ONE))
	if walls.size() == 1:
		_corners.append(Vector2(_map.origin + Vector2i(x, y)))
		_walls.append(walls[0])
