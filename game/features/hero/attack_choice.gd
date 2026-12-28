class_name AttackChoice
extends Resource
## Which enemies the attack key can choose, besides those on the screen, and which of them it takes.

## In meters. An enemy this close can be chosen also off the screen.
@export var close: float


## The closest target in the half of the floor that `facing` points to, else the closest one.
static func pick(targets: Array[SimActor], from: Vector2, facing: Vector2) -> SimActor:
	var closest: SimActor = null
	var closest_ahead: SimActor = null
	for each: SimActor in targets:
		var distance := from.distance_squared_to(each.position)
		if closest == null or distance < from.distance_squared_to(closest.position):
			closest = each
		if (each.position - from).dot(facing) <= 0.0:
			continue
		if closest_ahead == null or distance < from.distance_squared_to(closest_ahead.position):
			closest_ahead = each
	return closest_ahead if closest_ahead else closest
