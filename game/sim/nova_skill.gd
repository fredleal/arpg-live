class_name NovaSkill
extends TitledSkill
## A skill that hits every enemy around its user at once (ADR 0061): a stand-in until the classes
## bring their own. With `kills` it has no clock and fills with defeated enemies instead.


func use(simulation: Simulation, user: SimActor, command: SimCommand) -> void:
	super(simulation, user, command)
	simulation.events.append(SimEvent.new(SimEvent.Kind.BLOW, user.id))
	var targets := BlowRules.enemies_near(simulation, user, user.position, user.reach(attack))
	BlowRules.finish_on(simulation, user, attack, targets)
