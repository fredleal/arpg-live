class_name FightAttacks
extends RefCounted
## For `FightCheck`: which attack of an actor a hit or a preparation is, also for a boss or a
## healer with two.

var _simulation: Simulation
## The arrows that were in the air after the tick before.
var _arrows: Array[Arrow] = []
## For each archer: how many of its arrows left the air in this tick, so how many hits are theirs.
var _landed: Dictionary[int, int] = {}


func _init(simulation: Simulation) -> void:
	_simulation = simulation


func remember() -> void:
	_arrows = _simulation.arrows.duplicate()


func count_landed() -> void:
	_landed = {}
	for arrow: Arrow in _arrows:
		if arrow not in _simulation.arrows:
			_landed[arrow.shooter] = _landed.get(arrow.shooter, 0) + 1


## Whether this hit of the actor is one of an arrow. Arrows land before anyone strikes, so of an
## actor with a blow too, the first hits of a tick are those of the arrows that left the air.
func is_arrow(attacker: SimActor) -> bool:
	var volley := attacker.stats.volley
	if attacker.stats.attack.arrow_speed > 0.0 and (volley == null or volley.arrow_speed > 0.0):
		return true
	if _landed.get(attacker.id, 0) == 0:
		return false
	_landed[attacker.id] -= 1
	return true


## Which attack of its kind it is using. Only its own act changes that, and before it strikes.
func used(attacker: SimActor) -> AttackStats:
	for second: AttackStats in [attacker.stats.volley, attacker.stats.heal]:
		if second != null and attacker.attack == second:
			return second
	return attacker.stats.attack
