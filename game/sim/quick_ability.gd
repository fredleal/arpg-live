class_name QuickAbility
extends CommandAbility
## The second ability of a weapon (`QuickRules`) as an ability.

@export var attack: AttackStats


func command_name() -> String:
	return "quick"


func rank() -> int:
	return 1


func why_ignored(simulation: Simulation, user: SimActor, _command: SimCommand) -> String:
	var tick := simulation.tick_count
	var busy := user.blow_strike != 0 or user.is_dashing(tick)
	if busy or tick < user.quick_ready:
		return CommandRules.QUICK_NOT_READY
	var aimless := QuickRules.aim(simulation, user) == Vector2.ZERO
	return CommandRules.NO_AIM if aimless else ""


func use(simulation: Simulation, user: SimActor, _command: SimCommand) -> void:
	QuickRules.use(simulation, user)


func hash_lines(simulation: Simulation, user: SimActor) -> String:
	if simulation.tick_count >= user.quick_ready:
		return ""
	return "quick %d %d\n" % [user.id, user.quick_ready]
