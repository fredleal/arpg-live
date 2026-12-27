class_name TrialWalker
extends CarefulRobot
## `CarefulRobot` for the floor of the prototype: it goes to every room, and only then to the exit.

## Meters.
const BEHIND_CORNER := 1.5


## With nothing in sight it also attacks an enemy just behind the corner of a wall, whose body can
## block the way.
func _go_on(simulation: Simulation, hero: SimActor, danger: RobotDanger) -> Array[SimCommand]:
	var hidden := _hidden_beside(simulation, hero) if _eyes.enemies.is_empty() else null
	if hidden == null:
		return super(simulation, hero, danger)
	if hero.order == SimActor.Order.ATTACK and hero.order_target == hidden.id:
		return []
	return [SimCommand.attack(HERO, hidden.id)]


func _goal(simulation: Simulation) -> Vector2:
	var places := _shut_in(simulation)
	if places.is_empty():
		places = _rooms_left(simulation)
	var from := simulation.actor(HERO).position
	var best := simulation.exit_point
	var closest := INF
	for place: Vector2 in places:
		if from.distance_to(place) < closest:
			best = place
			closest = from.distance_to(place)
	return best


## Where the enemies of a shut room are: nothing else can be reached from it.
func _shut_in(simulation: Simulation) -> Array[Vector2]:
	var places: Array[Vector2] = []
	for arena: Arena in simulation.waves.arenas:
		if arena.stage == Arena.Stage.SHUT:
			for id: int in arena.arrived:
				if not simulation.actor(id).health.is_dead():
					places.append(simulation.actor(id).position)
	return places


func _rooms_left(simulation: Simulation) -> Array[Vector2]:
	var places: Array[Vector2] = []
	for arena: Arena in simulation.waves.arenas:
		if arena.stage == Arena.Stage.WAITING:
			places.append(Rect2(arena.area).get_center())
	for room: PackedInt32Array in simulation.rewards.rooms:
		for id: int in room:
			if not simulation.actor(id).health.is_dead():
				places.append(simulation.actor(id).position)
				break
	return places


func _hidden_beside(simulation: Simulation, hero: SimActor) -> SimActor:
	for each: SimActor in simulation.targets_of(HERO):
		var near := hero.position.distance_to(each.position) <= BEHIND_CORNER
		if near and not simulation.sees(hero.position, each.position):
			return each
	return null
