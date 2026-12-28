class_name RoomMix
extends Resource
## What mixes the rooms of a floor, as data: a crowd of weak enemies with a few threats, and after
## such a room a rest. The threats are the other kinds of `DungeonRules`.

## The weak kind.
@export var crowd: ActorStats
## Weak enemies in a common room.
@export var crowd_min: int
@export var crowd_max: int
## Threats in a common room.
@export var threats_min: int
@export var threats_max: int
## Weak enemies in a room of rest, at most: it can be empty.
@export var rest_max: int
## Weak enemies, and no threat, in the first room of the walk. 0 for a room like the others.
@export var opening: int
## Of the health and the damage that a threat has on its floor. The boss keeps those of the floor.
@export var threat_health_percent := 100
@export var threat_damage_percent := 100


## The weak enemies and the threats of a room, as x and y. The seed decides them.
func draw(role: RoomPlan.Role, rng: Rng) -> Vector2i:
	if role == RoomPlan.Role.OPENING:
		return Vector2i(opening, 0)
	if role == RoomPlan.Role.REST:
		return Vector2i(rng.range_int(0, rest_max), 0)
	var weak := rng.range_int(crowd_min, crowd_max)
	return Vector2i(weak, rng.range_int(threats_min, threats_max))


## Whether a room of `role` may hold this many.
func allows(role: RoomPlan.Role, weak: int, threats: int) -> bool:
	if role == RoomPlan.Role.OPENING:
		return weak == opening and threats == 0
	if role == RoomPlan.Role.REST:
		return weak <= rest_max and threats == 0
	var crowded := weak >= crowd_min and weak <= crowd_max
	return crowded and threats >= threats_min and threats <= threats_max


## The most enemies that one room can hold.
func most() -> int:
	return maxi(crowd_max + threats_max, maxi(rest_max, opening))


## What is wrong with the numbers, or "".
func problem() -> String:
	if crowd == null or crowd_min < 1 or crowd_min > crowd_max:
		return "crowd_min and crowd_max must be at least 1 and in order, of a given crowd"
	if threats_min < 0 or threats_min > threats_max or rest_max < 0 or opening < 0:
		return "threats_min and threats_max must be in order, and no number under 0"
	return ""
