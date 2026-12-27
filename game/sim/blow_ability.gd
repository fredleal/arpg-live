class_name BlowAbility
extends CommandAbility
## The blow of `BlowRules`, or the spell of `SpellRules`, as an ability.

@export var attack: AttackStats


func command_name() -> String:
	return "blow"


func rank() -> int:
	return 2


func why_ignored(simulation: Simulation, user: SimActor, command: SimCommand) -> String:
	var tick := simulation.tick_count
	var busy := user.blow_strike != 0 or user.is_dashing(tick)
	if busy or tick < user.blow_ready:
		return CommandRules.BLOW_NOT_READY
	if not SpellRules.is_spell(attack):
		return ""
	var aimless := SpellRules.aim(simulation, user, command) == Vector2.INF
	return CommandRules.NO_AIM if aimless else ""


func use(simulation: Simulation, user: SimActor, command: SimCommand) -> void:
	BlowRules.begin(simulation, user, command)


func goes_on(simulation: Simulation, user: SimActor) -> bool:
	if user.blow_strike == 0:
		return false
	BlowRules.walk_and_finish(simulation, user)
	return true


## Also where a spell will land.
func hash_lines(simulation: Simulation, user: SimActor) -> String:
	var lines := ""
	if user.blow_strike != 0 or simulation.tick_count < user.blow_ready:
		lines += "blow %d %d %d\n" % [user.id, user.blow_strike, user.blow_ready]
	if user.blow_strike != 0 and SpellRules.is_spell(attack):
		var at := [StateHash.millimeters(user.blow_at.x), StateHash.millimeters(user.blow_at.y)]
		lines += "spell %d %d %d\n" % ([user.id] + at)
	return lines
