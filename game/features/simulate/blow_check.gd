class_name BlowCheck
extends RefCounted
## For `FightCheck`: the rules of a blow all around, of a charged attack and of an earthquake,
## which hit many at once and have their own wait.

## For each actor and each of its two attacks, as `[id, attack]`: the tick the last one landed.
var _last: Dictionary = {}
## For each actor: the tick its last strike landed, and whom that strike hit.
var _ticks: Dictionary[int, int] = {}
var _hit: Dictionary[int, Dictionary] = {}
## For each actor: the attack of that strike.
var _used: Dictionary[int, AttackStats] = {}


## Whether the event is a blow, or a hit of one that landed in this tick.
func takes(simulation: Simulation, event: SimEvent) -> bool:
	if event.kind in [SimEvent.Kind.BLOW, SimEvent.Kind.HEAVY, SimEvent.Kind.QUAKE]:
		return true
	return event.kind == SimEvent.Kind.HIT and _ticks.get(event.actor) == simulation.tick_count


## The broken rule, or an empty text. `before` has where everyone was after the tick before.
func broken_by(simulation: Simulation, event: SimEvent, before: Dictionary[int, Vector2]) -> String:
	var striker := simulation.actor(event.actor)
	if event.kind == SimEvent.Kind.BLOW:
		return _broken_by_start(simulation, striker, striker.stats.blow, "blow after cooldown")
	if event.kind == SimEvent.Kind.HEAVY:
		return _broken_by_start(simulation, striker, striker.stats.heavy, "charged after cooldown")
	if event.kind == SimEvent.Kind.QUAKE:
		var quake := striker.stats.command("earthquake") as QuakeSkill
		return _broken_by_start(simulation, striker, quake.attack, "one quake on a tick")
	if _hit[striker.id].has(event.target):
		return "a blow hits each once"
	_hit[striker.id][event.target] = true
	# Actors act in id order: a target with a higher id had not moved yet.
	var at := before[event.target]
	if event.target < event.actor:
		at = simulation.actor(event.target).position
	if striker.position.distance_to(at) > _farthest(striker, _used[striker.id]):
		return "hit within reach"
	return "" if simulation.sees(striker.position, at) else "no blow through a wall"


func _broken_by_start(
	simulation: Simulation, striker: SimActor, used: AttackStats, rule: String
) -> String:
	var before_it := used.prepare_ticks + used.hold_ticks
	var wait := maxi(FightAttacks.cooldown(striker, used), 1) + before_it
	var now := simulation.tick_count
	if now - _last.get([striker.id, used], -wait) < wait:
		return rule
	_last[[striker.id, used]] = now
	_ticks[striker.id] = now
	_used[striker.id] = used
	_hit[striker.id] = {}
	return ""


## Meters from the striker that a hit can be: a line also reaches its corners, and may have pushed
## its target already.
static func _farthest(striker: SimActor, used: AttackStats) -> float:
	var reach := FightAttacks.reach(striker, used)
	var corner := Vector2(reach, used.line_width / 2.0).length()
	return corner + used.push + Simulation.ARRIVAL_TOLERANCE
