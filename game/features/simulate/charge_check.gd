class_name ChargeCheck
extends RefCounted
## For `FightCheck`: the rules of a hit on the run of a charger, which a blow does not have, and
## who was running, as only those may pass through bodies.

var _simulation: Simulation
## Who was running after the tick before.
var _running: Dictionary[int, bool] = {}
## For each charger and target: the tick at which the run that hit it began.
var _struck: Dictionary[Vector2i, int] = {}


func _init(simulation: Simulation) -> void:
	_simulation = simulation


func remember() -> void:
	_running = {}
	for each: SimActor in _simulation.actors():
		if ChargerRules.runs(each):
			_running[each.id] = true


## Whether it ran in this tick.
func ran(actor: SimActor) -> bool:
	return _running.has(actor.id) or ChargerRules.runs(actor)


## `began` is the tick the run was due, 0 without one. `from` is where the charger was before this
## tick, and `aimed_at` where its target was when it acted.
func broken_by(hit: SimEvent, began: int, from: Vector2, aimed_at: Vector2) -> String:
	if began == 0 or _simulation.tick_count <= began:
		return "hit after preparing"
	var pair := Vector2i(hit.actor, hit.target)
	if _struck.get(pair, 0) == began:
		return "one hit per run"
	_struck[pair] = began
	var attacker := _simulation.actor(hit.actor)
	var radii := attacker.stats.body_radius + _simulation.actor(hit.target).stats.body_radius
	var step := attacker.stats.attack.charge_speed / Simulation.TICKS_PER_SECOND
	var far := maxf(radii, ArrowRules.HIT_RADIUS) + step + Simulation.ARRIVAL_TOLERANCE
	return "hit along the run" if from.distance_to(aimed_at) > far else ""
