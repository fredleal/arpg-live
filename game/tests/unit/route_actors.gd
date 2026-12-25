class_name RouteActors
## What the tests about ways around walls share.

## A wall across the room, open at its right end.
const WALL: Array[String] = [".....", "####.", "....."]


static func stats() -> ActorStats:
	var made := ActorStats.new()
	made.speed = 3.0
	made.max_health = 10
	made.attack = AttackStats.new()
	made.attack.reach = 0.5
	return made
