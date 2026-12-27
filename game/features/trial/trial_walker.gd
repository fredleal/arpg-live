class_name TrialWalker
extends CarefulRobot
## `CarefulRobot` for the floor of the prototype: it goes to every room, and only then to the exit,
## and it keeps walking around the enemy it fights.

## Meters.
const BEHIND_CORNER := 1.5
## Share of its reach at which it circles an enemy, and how far ahead on the circle it walks.
const CIRCLE := 0.75
const STRIDE := 1.2

## Which way around: 1 or -1. It turns when a wall or a warning is in the way.
var _around := 1.0
var _floor: Simulation


## A hero that attacks on the move circles the enemy while it can hit it.
func _fight(hero: SimActor, danger: RobotDanger) -> Array[SimCommand]:
	var target := _target(hero)
	var reach := hero.reach(hero.attack)
	var close := AttackRules.is_in_reach(hero.position, target.position, reach)
	if not StrideRules.strides(hero) or not close:
		return super(hero, danger)
	for turn in 2:
		var point := _on_circle(hero.position, target.position, reach * CIRCLE)
		if _is_open(hero.position, point) and danger.is_safe(point):
			return _walk(hero, point)
		_around = -_around
	return super(hero, danger)


## A staff also circles instead of standing to shoot.
func _shoot(simulation: Simulation, hero: SimActor, danger: RobotDanger) -> Array[SimCommand]:
	_floor = simulation
	var away := RobotRanged.step_back(simulation, hero, _eyes.enemies, danger)
	return _walk(hero, away) if away != Vector2.INF else _fight(hero, danger)


func _on_circle(from: Vector2, middle: Vector2, radius: float) -> Vector2:
	var out := middle.direction_to(from)
	var ahead := middle + out * radius + out.orthogonal() * _around * STRIDE
	return middle + middle.direction_to(ahead) * radius


func _is_open(from: Vector2, to: Vector2) -> bool:
	return _floor.inside_bounds(to) == to and _floor.sees(from, to)


## With nothing in sight it also attacks an enemy just behind the corner of a wall, whose body can
## block the way.
func _go_on(simulation: Simulation, hero: SimActor, danger: RobotDanger) -> Array[SimCommand]:
	_floor = simulation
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
