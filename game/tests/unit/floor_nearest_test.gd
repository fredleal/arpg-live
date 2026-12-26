extends GdUnitTestSuite

## The nearest floor of a point in a wall: the same as by looking at every tile, and quick enough
## for a crowd that broken data puts in the walls of a large floor.

## In yardsticks: about four times what the search takes, so a ten times slower one fails.
## Looking at every tile takes hundreds.
const MAX_IN_WALLS := 20.0
## The same for points far from the floor.
const MAX_FAR := 10.0


## It was 23 ms for each actor on the largest floor: half a minute for a crowd.
func test_a_crowd_in_the_walls_of_a_large_floor_is_read_quickly() -> void:
	var rows := PackedStringArray()
	for y in RunData.MAX_FLOOR_SIDE:
		rows.append(".".repeat(RunData.MAX_FLOOR_SIDE))
	rows[0] = "#" + rows[0].substr(1)
	var map := FloorMap.new(Vector2i.ZERO, rows)
	var before := Yardstick.usec()
	var start := Time.get_ticks_usec()

	for each in RunData.MAX_ACTORS:
		map.nearest(Vector2(-5, -5))

	var usec := Time.get_ticks_usec() - start
	assert_float(Yardstick.count(usec, before)).is_less(MAX_IN_WALLS)


## Rows that get nearer one after the other, and rows without floor, cost as little as any.
func test_a_crowd_far_from_a_large_floor_is_read_quickly() -> void:
	var all := PackedStringArray()
	var last := PackedStringArray()
	for y in RunData.MAX_FLOOR_SIDE:
		all.append(".".repeat(RunData.MAX_FLOOR_SIDE))
		last.append("#".repeat(RunData.MAX_FLOOR_SIDE))
	last[-1] = all[0]
	var before := Yardstick.usec()
	var start := Time.get_ticks_usec()

	for rows: PackedStringArray in [all, last]:
		var map := FloorMap.new(Vector2i.ZERO, rows)
		for each in RunData.MAX_ACTORS / 10:
			map.nearest(Vector2(100, 100000))
			map.nearest(Vector2(-100000, -5))

	var usec := Time.get_ticks_usec() - start
	assert_float(Yardstick.count(usec, before)).is_less(MAX_FAR)


func test_the_nearest_floor_is_the_same_as_by_looking_at_every_tile() -> void:
	var rng := Rng.new(5)
	for each in 200:
		var map := _random_floor(rng)
		var point := Vector2(rng.range_float(-4, 12), rng.range_float(-4, 12))
		if each % 2 == 0:
			point = (point * 2).round() / 2

		assert_vector(map.nearest(point)).is_equal(_nearest_of_all(map, point))


func _random_floor(rng: Rng) -> FloorMap:
	var rows := PackedStringArray()
	for y in 8:
		var row := ""
		for x in 8:
			row += FloorMap.FLOOR if rng.range_int(0, 3) == 0 else FloorMap.WALL
		rows.append(row)
	rows[7] = rows[7].substr(1) + FloorMap.FLOOR
	return FloorMap.new(Vector2i(-2, 1), rows)


func _nearest_of_all(map: FloorMap, point: Vector2) -> Vector2:
	if map.is_floor(point):
		return point
	var best := Vector2.INF
	for y in map.rows.size():
		for x in map.rows[y].length():
			var corner := Vector2(map.origin + Vector2i(x, y))
			var candidate := point.clamp(corner, corner + Vector2.ONE)
			var closer := point.distance_squared_to(candidate) < point.distance_squared_to(best)
			if map.is_floor_tile(x, y) and closer:
				best = candidate
	return best
