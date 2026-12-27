class_name IceWaveSkill
extends AreaSkill
## A cone in front of the user that hits and slows. Its `arc_degrees` is how wide it is, and its
## `reach` how long.

@export var slow_percent: int
@export var slow_ticks: int


func cast(simulation: Simulation, user: SimActor, at: Vector2) -> void:
	var way := ArrowRules.toward(user.position, at)
	var event := SimEvent.spell(user.id, SimEvent.Spell.WAVE, way)
	simulation.events.append(event)
	var targets := reached(simulation, user, way)
	BlowRules.finish_on(simulation, user, attack, targets)
	for each: SimActor in targets:
		ZoneRules.slow(simulation, each, slow_percent, slow_ticks, boss_percent)


## The enemies in the cone toward `way`, which has length 1.
func reached(simulation: Simulation, user: SimActor, way: Vector2) -> Array[SimActor]:
	var near := BlowRules.enemies_near(simulation, user, user.position, user.reach(attack))
	return near.filter(
		func(each: SimActor) -> bool:
			return ArcRules.is_inside(each.position - user.position, way, attack.arc_degrees)
	)
