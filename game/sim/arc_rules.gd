class_name ArcRules
extends RefCounted
## An attack in an arc in front of the attacker (ADR 0053): every enemy within its reach and angle
## that no wall hides is hit once, in the order of the actors.

## The cosine of half of each angle an arc can have, by its degrees. Written out: the simulation
## uses no trigonometry.
const COSINES: Dictionary[int, float] = {
	60: 0.8660254037844386,
	90: ArrowRules.DIAGONAL,
	120: 0.5,
	180: 0.0,
	240: -0.5,
}


## Strikes toward the target: whoever else stands in the arc is hit too.
static func swing(simulation: Simulation, attacker: SimActor, target: SimActor) -> void:
	simulation.events.append(SimEvent.new(SimEvent.Kind.SWING, attacker.id, target.id))
	var aim := ArrowRules.toward(attacker.position, target.position)
	for each: SimActor in reached(simulation, attacker, aim):
		StrikeRules.land(simulation, attacker, each)


## The enemies the attack of `attacker` hits when it swings toward `aim`, which has length 1.
static func reached(simulation: Simulation, attacker: SimActor, aim: Vector2) -> Array[SimActor]:
	var used := attacker.attack
	var reach := attacker.reach(used)
	var near := BlowRules.enemies_near(simulation, attacker, attacker.position, reach)
	return near.filter(
		func(each: SimActor) -> bool:
			return is_inside(each.position - attacker.position, aim, used.arc_degrees)
	)


## Whether `offset` from the attacker is within the angle around `aim`, the edges included.
static func is_inside(offset: Vector2, aim: Vector2, degrees: int) -> bool:
	var along := offset.dot(aim)
	var edge := offset.length() * COSINES[degrees]
	# Vector2 is less precise than float, so one at the edge can measure slightly beyond.
	return along >= edge or is_equal_approx(along, edge)


## The enemies of `striker` within `reach` and `degrees` across toward `way`, that no wall hides.
static func cone(
	simulation: Simulation, striker: SimActor, way: Vector2, reach: float, degrees: int
) -> Array[SimActor]:
	var near := BlowRules.enemies_near(simulation, striker, striker.position, reach)
	return near.filter(
		func(each: SimActor) -> bool:
			return is_inside(each.position - striker.position, way, degrees)
	)
