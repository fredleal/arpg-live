class_name NovaSkill
extends FillingSkill
## A skill that hits every enemy around its user at once (ADR 0061): a stand-in until the classes
## bring their own.

@export var attack: AttackStats


func aim_reach(user: SimActor) -> float:
	return user.reach(attack)


func full_wait(user: SimActor) -> int:
	return user.cooldown_of(attack)


func use(simulation: Simulation, user: SimActor, _command: SimCommand) -> void:
	if kills > 0:
		user.filled = 0
	else:
		user.ready_at[title] = simulation.tick_count + full_wait(user)
	simulation.events.append(SimEvent.new(SimEvent.Kind.BLOW, user.id))
	var targets := BlowRules.enemies_near(simulation, user, user.position, user.reach(attack))
	BlowRules.finish_on(simulation, user, attack, targets)
