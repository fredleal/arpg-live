class_name TileSteps
extends RefCounted
## How many steps of one tile it takes to walk from a tile to each other one.


## One number per tile, row by row: -1 where there is no way. All rows are equally long.
static func from(rows: PackedStringArray, start: Vector2i) -> PackedInt32Array:
	var width := rows[0].length()
	var tiles := "".join(rows).to_ascii_buffer()
	var steps := PackedInt32Array()
	steps.resize(tiles.size())
	steps.fill(-1)
	var queue := PackedInt32Array([start.y * width + start.x])
	steps[queue[0]] = 0
	var next := 0
	while next < queue.size():
		var here := queue[next]
		next += 1
		for there: int in _beside(here, width, tiles.size()):
			if steps[there] == -1 and tiles[there] == FloorMap.FLOOR.unicode_at(0):
				steps[there] = steps[here] + 1
				queue.append(there)
	return steps


static func _beside(index: int, width: int, count: int) -> PackedInt32Array:
	var beside := PackedInt32Array()
	if index % width > 0:
		beside.append(index - 1)
	if index % width < width - 1:
		beside.append(index + 1)
	if index >= width:
		beside.append(index - width)
	if index + width < count:
		beside.append(index + width)
	return beside
