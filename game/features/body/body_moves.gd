class_name BodyMoves
extends Resource
## How one kind of body walks, attacks, is hit and dies: the numbers that differ between kinds.

enum Limb { ARM_LEFT, ARM_RIGHT, LEG_LEFT, LEG_RIGHT }

## The part of an attack in which the weapon comes down. The rest of it goes back to rest.
const STRIKE_SHARE := 0.3

## Against the shapes of its scene.
@export var size := 1.0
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
## How far back it flies as it falls, fast at first.
@export var fling_meters: float
@export_group("Limbs")
## How far a leg swings out in a step. The arms swing half as far.
@export var step_degrees: float
## How far forward the arms go before an attack lands, and right after: x is the left arm and y the
## right one, which holds the weapon. It adds to how they hang in the scene.
@export var raised_degrees: Vector2
@export var struck_degrees: Vector2
## How far the arms fly out when the body is hit or falls.
@export var flail_degrees: float


## The transform of the shapes of a body, whose feet are at the origin. It starts fully on the tick
## of a hit or an attack, and wears off.
func pose(moment: BodyMoment) -> Transform3D:
	var lunge := _left(moment.attack_age, attack_ticks)
	var blow := _left(moment.hit_age, hit_ticks)
	var fall := _fallen(moment)
	var origin := moment.toward * (lunge * lunge_meters - moment.wind_up * windup_meters)
	origin += moment.away * (blow * knock_meters + fall * (2.0 - fall) * fling_meters)
	origin.y += fall * lie_meters
	var lean := _lean(moment.toward, (lunge - moment.wind_up) * deg_to_rad(lunge_degrees))
	var turn := _lean(moment.away, fall * PI / 2) * lean * Basis(Vector3.UP, moment.facing)
	var step := _step(moment)
	origin.y += absf(step) * bob_meters
	turn = turn * Basis(Vector3.BACK, step * deg_to_rad(sway_degrees))
	var flat := blow * squash
	var shape := Vector3(1 + flat, 1 - flat, 1 + flat) * size
	return Transform3D(turn * Basis.from_scale(shape), origin)


## How a limb is turned around the point where it joins the body, whose front is -Z.
func limb(which: Limb, moment: BodyMoment) -> Basis:
	var side := -1.0 if which in [Limb.ARM_LEFT, Limb.LEG_LEFT] else 1.0
	var step := _step(moment) * side * step_degrees
	var limp := maxf(_left(moment.hit_age, hit_ticks), _fallen(moment)) * flail_degrees * side
	if which in [Limb.LEG_LEFT, Limb.LEG_RIGHT]:
		# The left leg goes first into a lunge.
		var lunge := _left(moment.attack_age, attack_ticks) * -side * step_degrees
		return _turned(step + lunge, limp / 4)
	var axis := Vector2.AXIS_X if which == Limb.ARM_LEFT else Vector2.AXIS_Y
	var swing := _swing(moment, raised_degrees[axis], struck_degrees[axis])
	return _turned(swing - step / 2, limp)


func _turned(forward: float, outward: float) -> Basis:
	return Basis.from_euler(Vector3(deg_to_rad(forward), 0, deg_to_rad(outward)))


## Up while an attack is prepared, down as it lands, and back to 0. An attack without preparation
## starts with the weapon up.
func _swing(moment: BodyMoment, raised: float, struck: float) -> float:
	if moment.attack_age < 0 or moment.attack_age >= attack_ticks:
		return raised * moment.wind_up
	var done := float(moment.attack_age) / attack_ticks
	if done < STRIKE_SHARE:
		return lerpf(raised, struck, done / STRIKE_SHARE)
	return lerpf(struck, 0.0, (done - STRIKE_SHARE) / (1.0 - STRIKE_SHARE))


## From -1 to 1, one step to each side.
func _step(moment: BodyMoment) -> float:
	return sin(PI * moment.walked / stride_meters) if moment.walking else 0.0


## From 0 when it dies to 1 when it is flat.
func _fallen(moment: BodyMoment) -> float:
	return 0.0 if moment.death_age < 0 else minf(float(moment.death_age) / die_ticks, 1.0)


## From 1 when it happened down to 0 when it is over.
func _left(age: int, ticks: int) -> float:
	if age < 0 or age >= ticks:
		return 0.0
	return 1.0 - float(age) / ticks


## Tips the top of a body toward a direction on the floor.
func _lean(direction: Vector3, angle: float) -> Basis:
	return Basis(Vector3.UP.cross(direction).normalized(), angle)
