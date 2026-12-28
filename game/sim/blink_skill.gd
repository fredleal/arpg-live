class_name BlinkSkill
extends AreaSkill
## Goes at once toward the aim, stopping before a wall, and leaves ice where it started. Without an
## aim it goes where its user walks, or else away from the nearest enemy.

## Meters of each part of the way, so that no wall is jumped over.
const STEP := 0.1

@export var distance: float
## Ticks the ice stays.
@export var ice_ticks: int
@export var slow_percent: int
## Ticks an actor stays slow after it left the ice.
@export var slow_ticks: int


func strikes() -> bool:
	return false


func goes_a_way() -> bool:
	return true


func aim_reach(_user: SimActor) -> float:
	return distance


## Where it is aimed: only the direction counts, so a wall in between is no reason to refuse.
func place(simulation: Simulation, user: SimActor, command: SimCommand) -> Vector2:
	if command.aimed:
		return command.point
	if user.order == SimActor.Order.MOVE:
		return user.order_point
	var foe := PowerUpRules.nearest(simulation.targets_of(user.id), user.position, [])
	return user.position + Vector2.RIGHT if foe == null else user.position * 2 - foe.position


func cast(simulation: Simulation, user: SimActor, at: Vector2) -> void:
	var from := user.position
	var ice := ZoneRules.add(simulation, Zone.Kind.ICE, user.id, from, ice_ticks)
	ice.radius = attack.burst_radius
	ice.slow_percent = slow_percent
	ice.slow_ticks = slow_ticks
	ice.boss_percent = boss_percent
	user.halt()
	user.position = end_of(simulation, user, ArrowRules.toward(from, at))
	simulation.events.append(SimEvent.spell(user.id, SimEvent.Spell.BLINK, from))


## The last free spot of the way toward `way` before a wall or the edge of the room. All of it is on
## a straight line, so that a body where it would land cannot push it to the other side of a wall.
func end_of(simulation: Simulation, user: SimActor, way: Vector2) -> Vector2:
	var at := user.position
	var free := at
	var others := BodyRules.obstacles(simulation, user, at, distance)
	for part in roundi(distance / STEP):
		var next := at + way * STEP
		if Walking.slid(simulation, at, next) != next or not user.is_in_room(next):
			break
		at = next
		if BodyRules.is_free(user, at, others):
			free = at
	return free
