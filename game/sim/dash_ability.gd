class_name DashAbility
extends CommandAbility
## The dash of `DashRules` as an ability.

@export var dash: DashStats


func command_name() -> String:
	return "dash"


func rank() -> int:
	return 0


func strikes() -> bool:
	return false


func why_ignored(simulation: Simulation, user: SimActor, _command: SimCommand) -> String:
	var tick := simulation.tick_count
	var last := user.dash
	if last != null and (user.is_dashing(tick) or tick < last.ready):
		return CommandRules.DASH_NOT_READY
	return ""


func use(simulation: Simulation, user: SimActor, command: SimCommand) -> void:
	DashRules.begin(simulation, user, command.point)


func goes_on(simulation: Simulation, user: SimActor) -> bool:
	if not user.is_dashing(simulation.tick_count):
		return false
	DashRules.step(simulation, user)
	return true


func hash_lines(simulation: Simulation, user: SimActor) -> String:
	var tick := simulation.tick_count
	if user.dash == null or not (user.is_dashing(tick) or tick < user.dash.ready):
		return ""
	return "dash %d %d %d\n" % [user.id, user.dash.end, user.dash.ready]
