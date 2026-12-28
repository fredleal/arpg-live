class_name ShotSkill
extends TitledSkill
## Arrows shot at once, spread around the aim; with a `leap` the archer jumps away from them, and
## nothing hits it in the air (ADR 0066).

## The turn of each arrow from the aim, as the cosine and the sine of its angle.
@export var turns: Array[Vector2]
## The jump back, or null to stand.
@export var leap: DashStats


func use(simulation: Simulation, user: SimActor, command: SimCommand) -> void:
	super(simulation, user, command)
	var way := SkillAim.way(simulation, user, command, user.reach(attack))
	var kind := SimEvent.Kind.VOLLEY if leap == null else SimEvent.Kind.LEAP
	var event := SimEvent.new(kind, user.id)
	event.at = way
	simulation.events.append(event)
	user.last_attack_tick = simulation.tick_count
	ArrowRules.shoot(simulation, user, attack, ways(way))
	if leap != null:
		DashRules.begin(simulation, user, _jump(simulation, user, command, way), leap)


## Away from where it shoots. With no aim and no enemy it goes on the way it walks.
func _jump(simulation: Simulation, user: SimActor, command: SimCommand, way: Vector2) -> Vector2:
	var far := user.reach(attack)
	var nobody := BlowRules.enemies_near(simulation, user, user.position, far).is_empty()
	var walks := user.order == SimActor.Order.MOVE
	return way if nobody and walks and not command.aimed else -way


## The directions of its arrows around `aim`.
func ways(aim: Vector2) -> Array[Vector2]:
	var found: Array[Vector2] = []
	for turn: Vector2 in turns:
		found.append(ArrowRules.turned(aim, turn))
	return found


## The leap goes on as a dash does, also for an actor without one.
func goes_on(simulation: Simulation, user: SimActor) -> bool:
	var leaping := user.is_dashing(simulation.tick_count) and user.dash.stats == leap
	if leap == null or not leaping:
		return false
	DashRules.step(simulation, user)
	return true
