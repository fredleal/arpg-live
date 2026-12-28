class_name AreaSkill
extends TitledSkill
## A skill that is aimed at a place or a way, and waits on its cooldown, or with `kills` fills with
## defeated enemies (ADR 0065). Without an aim it goes to the best group. The `reach` of its attack
## is how far it is aimed, and its `burst_radius` how wide it is around the place.

## The most that it moves or slows a boss, in percent.
@export var boss_percent: int


func why_ignored(simulation: Simulation, user: SimActor, command: SimCommand) -> String:
	var waits := super(simulation, user, command)
	if not waits.is_empty():
		return waits
	return CommandRules.NO_AIM if place(simulation, user, command) == Vector2.INF else ""


func use(simulation: Simulation, user: SimActor, command: SimCommand) -> void:
	var at := place(simulation, user, command)
	super(simulation, user, command)
	cast(simulation, user, at)


## What it does at `at`.
func cast(_simulation: Simulation, _user: SimActor, _at: Vector2) -> void:
	pass


## Where it goes: the aim, or the best group. `Vector2.INF` without either, or behind a wall.
func place(simulation: Simulation, user: SimActor, command: SimCommand) -> Vector2:
	if not command.aimed:
		return SpellRules.best_point(simulation, user, attack)
	return SpellRules.aimed_point(simulation, user, command.point, user.reach(attack))
