class_name SnareSkill
extends TitledSkill
## A trap thrown on the ground: it springs at once, pulls every enemy around it to its centre and
## holds them there (ADR 0066). A boss is neither pulled nor held.

## Meters of each step of the pull, so that a wall stops it.
const PULL_STEP := 0.1

## Meters around its centre that it pulls from.
@export var radius: float
## Ticks whoever it pulled stands still.
@export var hold_ticks: int


func use(simulation: Simulation, user: SimActor, command: SimCommand) -> void:
	super(simulation, user, command)
	var at := SkillAim.place(simulation, user, command, user.reach(attack), radius)
	if at == Vector2.INF:
		at = user.position
	var event := SimEvent.new(SimEvent.Kind.SNARE, user.id)
	event.at = at
	simulation.events.append(event)
	for target: SimActor in caught(simulation, user, at):
		_pull(simulation, target, at)
		_hold(simulation, target)


## The enemies that a trap at `at` catches.
func caught(simulation: Simulation, user: SimActor, at: Vector2) -> Array[SimActor]:
	return BlowRules.enemies_near(simulation, user, at, radius).filter(
		func(each: SimActor) -> bool:
			return each.stats.volley == null and not each.is_dashing(simulation.tick_count)
	)


static func _pull(simulation: Simulation, target: SimActor, to: Vector2) -> void:
	var at := target.position
	for step in ceili(at.distance_to(to) / PULL_STEP):
		at = Walking.slid(simulation, at, at.move_toward(to, PULL_STEP))
	# It does not stand on another body.
	target.position = PlaceRules.place(simulation, target, at)
	target.stay_in_room()


## What it had under way is given up.
func _hold(simulation: Simulation, target: SimActor) -> void:
	target.snared_until = simulation.tick_count + hold_ticks
	target.preparing = 0
	target.blow_strike = 0
	target.charge = null
	target.route.clear()
