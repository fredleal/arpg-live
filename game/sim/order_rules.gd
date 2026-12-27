class_name OrderRules
extends RefCounted
## How an obeyed command takes effect. `CommandRules` has already said yes.


static func obey(simulation: Simulation, command: SimCommand) -> void:
	match command.kind:
		SimCommand.Kind.ORDER:
			_give(simulation, command)
		SimCommand.Kind.DASH:
			DashRules.begin(simulation, simulation.actor(command.actor), command.point)
		SimCommand.Kind.BLOW:
			BlowRules.begin(simulation, simulation.actor(command.actor), command)
		SimCommand.Kind.QUICK:
			QuickRules.use(simulation, simulation.actor(command.actor))
		_:
			DeveloperCommands.apply(simulation, command)


static func _give(simulation: Simulation, command: SimCommand) -> void:
	var subject := simulation.actor(command.actor)
	if command.order == SimActor.Order.MOVE:
		subject.order_point = Walking.destination(simulation, subject, command.point)
	else:
		subject.order_target = command.target
	if command.order != SimActor.Order.ATTACK:
		subject.turn = 0
	subject.order = command.order
