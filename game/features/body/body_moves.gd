class_name BodyMoves
extends Resource
## How one kind of body walks, attacks, is hit and dies: the numbers that differ between kinds.

@export_group("Walk")
## Meters walked from one step to the next.
@export var stride_meters: float
@export var bob_meters: float
@export var sway_degrees: float
@export_group("Attack")
@export var attack_ticks: int
@export var lunge_meters: float
@export var lunge_degrees: float
## How far the body draws back while it prepares an attack.
@export var windup_meters: float
@export_group("Hit")
@export var hit_ticks: int
@export var knock_meters: float
## How much lower and wider the body gets, as a share of its size.
@export var squash: float
@export_group("Death")
@export var die_ticks: int
## Meters it is raised when flat, so that it does not sink into the floor.
@export var lie_meters: float


## The transform of the shapes of a body, whose feet are at the origin. It starts fully on the tick
## of a hit or an attack, and wears off.
func pose(moment: BodyMoment) -> Transform3D:
	var lunge := _left(moment.attack_age, attack_ticks)
	var blow := _left(moment.hit_age, hit_ticks)
	var fall := 0.0 if moment.death_age < 0 else minf(float(moment.death_age) / die_ticks, 1.0)
	var origin := moment.toward * (lunge * lunge_meters - moment.wind_up * windup_meters)
	origin += moment.away * blow * knock_meters
	origin.y += fall * lie_meters
	var lean := _lean(moment.toward, (lunge - moment.wind_up) * deg_to_rad(lunge_degrees))
	var turn := _lean(moment.away, fall * PI / 2) * lean
	if moment.walking:
		var step := sin(PI * moment.walked / stride_meters)
		origin.y += absf(step) * bob_meters
		turn = turn * Basis(Vector3.BACK, step * deg_to_rad(sway_degrees))
	var flat := blow * squash
	var size := Vector3(1 + flat, 1 - flat, 1 + flat)
	return Transform3D(turn * Basis.from_scale(size), origin)


## From 1 when it happened down to 0 when it is over.
func _left(age: int, ticks: int) -> float:
	if age < 0 or age >= ticks:
		return 0.0
	return 1.0 - float(age) / ticks


## Tips the top of a body toward a direction on the floor.
func _lean(direction: Vector3, angle: float) -> Basis:
	return Basis(Vector3.UP.cross(direction).normalized(), angle)
