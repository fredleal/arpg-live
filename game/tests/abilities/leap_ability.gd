## A test ability on command (ADR 0059): the actor is at once a way further toward the aim.
extends CommandAbility

@export var meters: float
@export var cooldown_ticks: int


func command_name() -> String:
	return "leap"


func strikes() -> bool:
	return false


func use(simulation: Simulation, user: SimActor, command: SimCommand) -> void:
	var way := ArrowRules.toward(Vector2.ZERO, command.point)
	user.position = simulation.inside_bounds(user.position + way * meters)
	user.ready_at[command_name()] = simulation.tick_count + cooldown_ticks
