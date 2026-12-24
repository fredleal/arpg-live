class_name SimCommand
extends RefCounted
## Plain data that replaces the order of one actor.

var actor: int
var order: SimActor.Order
var point: Vector2
var target: int


static func move(actor_id: int, to: Vector2) -> SimCommand:
	var command := SimCommand.new()
	command.actor = actor_id
	command.order = SimActor.Order.MOVE
	command.point = to
	return command


static func attack(actor_id: int, target_id: int) -> SimCommand:
	var command := SimCommand.new()
	command.actor = actor_id
	command.order = SimActor.Order.ATTACK
	command.target = target_id
	return command
