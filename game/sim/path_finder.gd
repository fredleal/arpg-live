class_name PathFinder
extends RefCounted
## The shortest way around walls (ADR 0023): A* over the corners of the walls. A shortest way only
## turns at them.

const _GOAL := -1
const _START := -1
## Linking costs the square of the corners. Up to this many, a floor is linked when it is set up;
## a larger one corner by corner, as searches get there, so that setting it up does not freeze.
const EAGER_CORNERS := 256

## How many searches were made.
var searches := 0

var _map: FloorMap
## The points where a way can turn: by row, then by column.
var _corners: Array[Vector2] = []
## For each corner, the diagonal direction of its wall.
var _walls: Array[Vector2] = []
## For each corner, the corners a way can go to from it, in order.
var _links: Dictionary[int, PackedInt32Array] = {}


func _init(map: FloorMap) -> void:
	_map = map
	for y in range(1, map.rows.size()):
		for x in range(1, map.rows[y].length()):
			_add_corner(x, y)
	if _corners.size() <= EAGER_CORNERS:
		_link_corners()


## The corners to pass, in order, on the way between two floor points that see no straight line.
## Empty when there is no way. The same points always give the same way.
func find(from: Vector2, to: Vector2) -> Array[Vector2]:
	searches += 1
	# See `_offer`.
	var open: Array[Array] = []
	for index in _corners.size():
		if _corners[index] != from and _bends(index, from):
			_offer(open, index, from.distance_to(_corners[index]), _START, to)
	var previous: Dictionary[int, int] = {}
	while not open.is_empty():
		var entry: Array = open.pop_back()
		var index: int = -entry[1]
		var before: int = -entry[2]
		if index == _GOAL:
			# What sees the goal is only checked when it matters, as at the start.
			if FloorSight.is_clear(_map, _corners[before], to):
				return _way(previous, before)
			continue
		if previous.has(index):
			continue
		# What the start sees is only checked when it matters.
		if before == _START and not FloorSight.is_clear(_map, from, _corners[index]):
			continue
		previous[index] = before
		_expand(open, previous, index, entry[3], to)
	return []


func _expand(
	open: Array[Array], previous: Dictionary[int, int], index: int, length: float, to: Vector2
) -> void:
	var here := _corners[index]
	_offer(open, _GOAL, length + here.distance_to(to), index, to)
	for next: int in _linked(index):
		if not previous.has(next):
			_offer(open, next, length + here.distance_to(_corners[next]), index, to)


## Keeps `open` sorted with the best entry last: the shortest estimate, then the first corner, then
## the first previous one. An entry is [-estimate, -corner, -previous corner, length so far], so
## that the engine can compare them itself, without calls into a script.
func _offer(open: Array[Array], index: int, length: float, before: int, to: Vector2) -> void:
	var estimate := length + (0.0 if index == _GOAL else _corners[index].distance_to(to))
	var entry := [-estimate, -index, -before, length]
	open.insert(open.bsearch(entry), entry)


func _way(previous: Dictionary[int, int], last: int) -> Array[Vector2]:
	var way: Array[Vector2] = []
	while last != _START:
		way.push_front(_corners[last])
		last = previous[last]
	return way


## How many corners know what they see.
func linked_corners() -> int:
	return _links.size()


## All at once, when the floor is set up, so that no tick of a run has to do it. A link goes both
## ways, so each pair is looked at once.
func _link_corners() -> void:
	for index in _corners.size():
		_links[index] = PackedInt32Array()
	for index in _corners.size():
		for next in range(index + 1, _corners.size()):
			if _sees_to_turn(index, next):
				_links[index].append(next)
				_links[next].append(index)


func _linked(index: int) -> PackedInt32Array:
	if not _links.has(index):
		var linked := PackedInt32Array()
		for next in _corners.size():
			if next != index and _sees_to_turn(index, next):
				linked.append(next)
		_links[index] = linked
	return _links[index]


## Whether a way can go from one corner to the other, turning at both.
func _sees_to_turn(index: int, next: int) -> bool:
	var here := _corners[index]
	var there := _corners[next]
	if not _bends(index, there) or not _bends(next, here):
		return false
	return FloorSight.is_clear(_map, here, there)


## Whether a shortest way can turn at the corner on its way to or from the point. It cannot when the
## point lies towards the wall of the corner, or straight away from it.
func _bends(index: int, point: Vector2) -> bool:
	var towards := (point - _corners[index]) * _walls[index]
	return towards.x * towards.y <= 0.0


## A corner has exactly one wall among its four tiles.
func _add_corner(x: int, y: int) -> void:
	var walls: Array[Vector2] = []
	for tile: Vector2i in [Vector2i(-1, -1), Vector2i(0, -1), Vector2i(-1, 0), Vector2i(0, 0)]:
		if not _map.is_floor_tile(x + tile.x, y + tile.y):
			walls.append(Vector2(tile * 2 + Vector2i.ONE))
	if walls.size() == 1:
		_corners.append(Vector2(_map.origin + Vector2i(x, y)))
		_walls.append(walls[0])
