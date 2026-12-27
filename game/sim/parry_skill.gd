class_name ParrySkill
extends CommandAbility
## The skill that parries (`GuardRules`). It faces where it is aimed, or else an enemy (`_facing`).

## Its name in commands and in data.
@export var title: String
@export var cooldown_ticks: int
## Ticks the guard is up.
@export var guard_ticks: int
## Meters within which a parried hit stuns.
@export var stun_reach: float
@export var stun: SkillStun
## Percent of the wait that a parried hit gives back.
@export var refund_percent: int


func command_name() -> String:
	return title


func full_wait(_user: SimActor) -> int:
	return cooldown_ticks


func why_ignored(simulation: Simulation, user: SimActor, command: SimCommand) -> String:
	if is_busy(simulation, user):
		return CommandRules.SKILL_NOT_READY
	return super(simulation, user, command)


func use(simulation: Simulation, user: SimActor, command: SimCommand) -> void:
	user.ready_at[title] = simulation.tick_count + cooldown_ticks
	var guard := Guard.new()
	guard.skill = self
	guard.way = _facing(simulation, user, command)
	guard.end = simulation.tick_count + guard_ticks - 1
	user.guard = guard
	simulation.events.append(SimEvent.new(SimEvent.Kind.GUARD, user.id))


func hash_lines(simulation: Simulation, user: SimActor) -> String:
	var lines := super(simulation, user)
	var guard := user.guard
	if guard != null and simulation.tick_count <= guard.end:
		var way := [StateHash.millimeters(guard.way.x), StateHash.millimeters(guard.way.y)]
		var values := [user.id, guard.end] + way + [int(guard.spent)]
		lines += "guard %d %d %d %d %d\n" % values
	return lines


## The aim, or else the nearest enemy in sight, one that prepares a hit on the user first.
static func _facing(simulation: Simulation, user: SimActor, command: SimCommand) -> Vector2:
	if command.aimed:
		return ArrowRules.toward(user.position, command.point)
	var foes := BlowRules.enemies_near(simulation, user, user.position, INF)
	var attackers := foes.filter(func(each: SimActor) -> bool: return each.preparing == user.id)
	var first := foes if attackers.is_empty() else attackers
	var found := PowerUpRules.nearest(first, user.position, [])
	return Vector2.RIGHT if found == null else ArrowRules.toward(user.position, found.position)
