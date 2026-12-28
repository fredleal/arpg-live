class_name RainSkill
extends TitledSkill
## Arrows that fall on a place for a while and hurt, again and again, every enemy there
## (ADR 0063). The attack has the damage of each fall.

## Meters around its centre that the arrows fall on.
@export var radius: float
## Ticks the arrows fall for, and from one fall to the next.
@export var lasting_ticks: int
@export var every_ticks: int


## Without a place to fall on it is ignored, so that its charge is not wasted.
func why_ignored(simulation: Simulation, user: SimActor, command: SimCommand) -> String:
	var reason := super(simulation, user, command)
	if reason.is_empty() and _place(simulation, user, command) == Vector2.INF:
		return CommandRules.NO_AIM
	return reason


func _place(simulation: Simulation, user: SimActor, command: SimCommand) -> Vector2:
	return SkillAim.place(simulation, user, command, user.reach(attack), radius)


func use(simulation: Simulation, user: SimActor, command: SimCommand) -> void:
	super(simulation, user, command)
	var rain := Rain.new()
	rain.at = _place(simulation, user, command)
	rain.since = simulation.tick_count
	rain.until = simulation.tick_count + lasting_ticks
	rain.skill = self
	user.rain = rain
	var event := SimEvent.new(SimEvent.Kind.RAIN, user.id)
	event.at = rain.at
	simulation.events.append(event)
