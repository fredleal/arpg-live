class_name HeavyAbility
extends CommandAbility
## The charged attack of a weapon (`HeavyRules`) as an ability. Using it raises the weapon, and
## using it with a direction lets go.

@export var attack: AttackStats


func command_name() -> String:
	return "heavy"


## The blindness that keeps the actor from it is in `why_ignored`: letting go is never refused.
func strikes() -> bool:
	return false


func why_ignored(simulation: Simulation, user: SimActor, command: SimCommand) -> String:
	if command.aimed:
		return CommandRules.HEAVY_NOT_READY if user.held_since == 0 else ""
	if ElementRules.is_blind(simulation, user):
		return CommandRules.BLIND
	var tick := simulation.tick_count
	var busy := user.held_since != 0 or user.blow_strike != 0 or user.is_dashing(tick)
	return CommandRules.HEAVY_NOT_READY if busy or tick < user.heavy_ready else ""


func use(simulation: Simulation, user: SimActor, command: SimCommand) -> void:
	if command.aimed:
		HeavyRules.let_go(simulation, user, command.point)
	else:
		HeavyRules.raise(simulation, user)


func goes_on(simulation: Simulation, user: SimActor) -> bool:
	if user.held_since == 0:
		return false
	HeavyRules.hold(simulation, user)
	return true


func hash_lines(simulation: Simulation, user: SimActor) -> String:
	if user.held_since == 0 and simulation.tick_count >= user.heavy_ready:
		return ""
	return "heavy %d %d %d\n" % [user.id, user.held_since, user.heavy_ready]
