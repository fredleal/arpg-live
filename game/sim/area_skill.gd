class_name AreaSkill
extends CommandAbility
## A skill that is aimed at a place or a way, and waits on its cooldown, or with `kills` fills with
## defeated enemies (ADR 0063). Without an aim it goes to the best group.

## Its name in commands and in data.
@export var title: String
## Its `reach` is how far it is aimed, and its `burst_radius` how wide it is around the place.
@export var attack: AttackStats
@export var kills: int
## The most that it moves or slows a boss, in percent.
@export var boss_percent: int


func command_name() -> String:
	return title


func strikes() -> bool:
	return true


func kills_to_fill() -> int:
	return kills


func full_wait(user: SimActor) -> int:
	return 0 if kills > 0 else user.cooldown_of(attack)


func why_ignored(simulation: Simulation, user: SimActor, command: SimCommand) -> String:
	if is_busy(simulation, user) or user.filled < kills:
		return CommandRules.SKILL_NOT_READY
	var waits := super(simulation, user, command)
	if not waits.is_empty():
		return waits
	return CommandRules.NO_AIM if place(simulation, user, command) == Vector2.INF else ""


func use(simulation: Simulation, user: SimActor, command: SimCommand) -> void:
	var at := place(simulation, user, command)
	spend(simulation, user)
	cast(simulation, user, at)


## What it does at `at`.
func cast(_simulation: Simulation, _user: SimActor, _at: Vector2) -> void:
	pass


func spend(simulation: Simulation, user: SimActor) -> void:
	if kills > 0:
		user.filled = 0
	else:
		user.ready_at[title] = simulation.tick_count + full_wait(user)


## Where it goes: the aim, or the best group. `Vector2.INF` without either, or behind a wall.
func place(simulation: Simulation, user: SimActor, command: SimCommand) -> Vector2:
	if not command.aimed:
		return SpellRules.best_point(simulation, user, attack)
	var way := (command.point - user.position).limit_length(user.reach(attack))
	var at := simulation.inside_bounds(user.position + way)
	return at if simulation.sees(user.position, at) else Vector2.INF
