class_name OrderRules
extends RefCounted
## How an obeyed order of a player is given to its actor. `CommandRules` has already said yes.


static func give(simulation: Simulation, command: SimCommand) -> void:
	var subject := simulation.actor(command.actor)
	if command.order == SimActor.Order.MOVE:
		subject.order_point = Walking.destination(simulation, subject, command.point)
	else:
		subject.order_target = command.target
	if command.order != SimActor.Order.ATTACK:
		subject.turn = 0
	subject.order = command.order
