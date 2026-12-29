class_name TorchPlan
## Where the torches of a dungeon hang, beside the doors of its rooms, and which of them burn. A
## torch hangs only on a wall that is never cut down: so it never floats, and it faces the camera.

## Meters of the flame above the floor, and from the middle of its wall.
const HEIGHT := 0.85
const OUT := 0.6
## The two walls whose faces the camera sees, as the way from the wall to the floor before it.
const SIDES: Array[Vector2i] = [Vector2i.DOWN, Vector2i.RIGHT]
## Tiles from a door that a wall may be for a torch of that door.
const BESIDE := 4
## Meters from the way to the exit at which a door is on it.
const ON_WAY := 2.0


## The place of one torch for each door that has a wall for it, and whether it burns. Those of
## doors on `way` do, and `percent` of the others; without a `way` all do. Two doors can share one.
static func of(
	map: FloorMap,
	rooms: Array[Rect2i],
	seed_value: int,
	way := PackedVector2Array(),
	percent := 100
) -> Dictionary[Vector3, bool]:
	var rng := Rng.new(seed_value)
	var torches: Dictionary[Vector3, bool] = {}
	for room: Rect2i in rooms:
		for doorway: Rect2i in Doorways.of(map, room):
			var at := beside(map, doorway)
			var chance := rng.range_int(1, 100) <= percent
			if at.is_finite():
				var away := FloorWay.distance(way, Doorways.middle(map, doorway))
				var on_way := way.is_empty() or away <= ON_WAY
				torches[at] = on_way or torches.get(at, chance)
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


## The place of a torch on the wall nearest to a doorway, or `Vector3.INF` without one.
static func beside(map: FloorMap, doorway: Rect2i) -> Vector3:
	var middle := Vector2(doorway.position) + Vector2(doorway.size - Vector2i.ONE) / 2
	var around := doorway.grow(BESIDE)
	var best := Vector3.INF
	var nearest := INF
	for y in range(around.position.y, around.end.y):
		for x in range(around.position.x, around.end.x):
			var wall := Vector2i(x, y)
			var away := middle.distance_to(Vector2(wall))
			if away < nearest and away <= BESIDE and DecorationPlan.is_far_wall(map, wall):
				for side: Vector2i in SIDES:
					if map.is_floor_tile(x + side.x, y + side.y):
						var at := (
							Vector2(map.origin + wall) + Vector2.ONE * 0.5 + Vector2(side) * OUT
						)
						best = Vector3(at.x, HEIGHT, at.y)
						nearest = away
						break
	return best
