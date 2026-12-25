class_name DeveloperCommands
extends RefCounted
## What each developer command does to a simulation. `CommandRules` has already ignored the ones
## about an actor that is dead or does not exist.


static func apply(simulation: Simulation, command: SimCommand) -> void:
	if command.kind == SimCommand.Kind.ADD_ACTOR:
		_add_actor(simulation, command)
		return
	var subject := simulation.actor(command.actor)
	match command.kind:
		SimCommand.Kind.INVINCIBLE:
			subject.invincible = command.on
		SimCommand.Kind.HEAL:
			subject.health.restore()
		SimCommand.Kind.KILL:
			subject.health.apply_damage(subject.health.current)
			simulation.die(subject)
		SimCommand.Kind.TELEPORT:
			var spot := simulation.inside_bounds(command.point)
			subject.position = PlaceRules.place(simulation, subject, spot)
			subject.order = SimActor.Order.NONE
			subject.memory = SimActor.Memory.NONE
			subject.preparing = 0
			subject.charge = null
			subject.route.clear()
			subject.turn = 0


static func _add_actor(simulation: Simulation, command: SimCommand) -> void:
	var id := simulation.add_actor(command.stats, command.point)
	simulation.actor(id).added = true
	if command.prey != id and simulation.actor(command.prey) != null:
		simulation.hunt(id, command.prey)
