class_name TorchPlan
## Where the torches of a dungeon hang, drawn from its seed, and which are lit. A torch hangs only
## on a wall of a room that is never cut down: so it never floats, and it faces the camera.

## Meters of the flame above the floor, and from the middle of its wall.
const HEIGHT := 0.85
const OUT := 0.6
## The two walls of a room whose faces the camera sees, as the way from the wall into the room.
const SIDES: Array[Vector2i] = [Vector2i.DOWN, Vector2i.RIGHT]


## One torch on each of these walls of each room, where one of them can hang.
## With less than 100 `percent`, some of those walls stay without one.
static func of(
	map: FloorMap, rooms: Array[Rect2i], seed_value: int, percent: int = 100
) -> Array[Vector3]:
	var rng := Rng.new(seed_value)
	var torches: Array[Vector3] = []
	for room: Rect2i in rooms:
		for side: Vector2i in SIDES:
			var walls := _walls(map, room, side)
			if walls.is_empty() or (percent < 100 and rng.range_int(1, 100) > percent):
				continue
			var wall := walls[rng.range_int(0, walls.size() - 1)]
			var at := Vector2(map.origin + wall) + Vector2.ONE * 0.5 + Vector2(side) * OUT
			torches.append(Vector3(at.x, HEIGHT, at.y))
	return torches


## The `count` torches nearest to `from`, by their place in `torches`, each with its strength from 0
## to 1. A torch is at 0 when the first one that is left out is as near, and at 1 when that one is
## `fade` meters farther.
static func lit(
	torches: Array[Vector3], from: Vector2, count: int, fade: float
) -> Dictionary[int, float]:
	var away: Array[float] = []
	for torch: Vector3 in torches:
		away.append(from.distance_to(Vector2(torch.x, torch.z)))
	var nearest := range(torches.size())
	nearest.sort_custom(func(one: int, other: int) -> bool: return away[one] < away[other])
	var limit := away[nearest[count]] if count < nearest.size() else INF
	var strengths: Dictionary[int, float] = {}
	for index: int in nearest.slice(0, count):
		strengths[index] = clampf((limit - away[index]) / fade, 0.0, 1.0)
	return strengths


## The wall tiles along one side of a room that a torch can hang on.
static func _walls(map: FloorMap, room: Rect2i, side: Vector2i) -> Array[Vector2i]:
	var along := Vector2i(absi(side.y), absi(side.x))
	var walls: Array[Vector2i] = []
	for step in room.size.x if along.x == 1 else room.size.y:
		var inside := room.position + along * step
		var wall := inside - side
		var open := map.is_floor_tile(inside.x, inside.y)
		if open and DecorationPlan.is_far_wall(map, wall):
			walls.append(wall)
	return walls
