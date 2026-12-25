class_name BlowCheck
extends RefCounted
## For `FightCheck`: the rules of a blow all around, which hits many at once and has its own
## cooldown.

## For each actor: the tick its last blow landed, and whom that blow hit.
var _ticks: Dictionary[int, int] = {}
var _hit: Dictionary[int, Dictionary] = {}


## Whether the event is a blow, or a hit of one that landed in this tick.
func takes(simulation: Simulation, event: SimEvent) -> bool:
	if event.kind == SimEvent.Kind.BLOW:
		return true
	return event.kind == SimEvent.Kind.HIT and _ticks.get(event.actor) == simulation.tick_count


## The broken rule, or an empty text. `before` has where everyone was after the tick before.
func broken_by(simulation: Simulation, event: SimEvent, before: Dictionary[int, Vector2]) -> String:
	var striker := simulation.actor(event.actor)
	if event.kind == SimEvent.Kind.BLOW:
		return _broken_by_start(simulation, striker)
	if _hit[striker.id].has(event.target):
		return "a blow hits each once"
	_hit[striker.id][event.target] = true
	# Actors act in id order: a target with a higher id had not moved yet.
	var at := before[event.target]
	if event.target < event.actor:
		at = simulation.actor(event.target).position
	var reach := FightAttacks.reach(striker, striker.stats.blow) + Simulation.ARRIVAL_TOLERANCE
	if striker.position.distance_to(at) > reach:
		return "hit within reach"
	return "" if simulation.sees(striker.position, at) else "no blow through a wall"


func _broken_by_start(simulation: Simulation, striker: SimActor) -> String:
	var blow := striker.stats.blow
	var wait := maxi(FightAttacks.cooldown(striker, blow), 1) + blow.prepare_ticks
	var now := simulation.tick_count
	if now - _ticks.get(striker.id, -wait) < wait:
		return "blow after cooldown"
	_ticks[striker.id] = now
	_hit[striker.id] = {}
	return ""
