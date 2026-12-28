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
## For each actor: where it stood when that strike landed.
var _from: Dictionary[int, Vector2] = {}
## For each actor: its swings, or its arrows that hit, since its last spin, each of which may bring
## the spin back sooner.
var _swings: Dictionary[int, int] = {}


## Whether the event is a blow, or a hit of one that landed in this tick.
func takes(simulation: Simulation, event: SimEvent) -> bool:
	if event.kind == SimEvent.Kind.SWING or _is_basic_arrow(simulation, event):
		_swings[event.actor] = _swings.get(event.actor, 0) + 1
	if (
		event.kind
		in [SimEvent.Kind.BLOW, SimEvent.Kind.HEAVY, SimEvent.Kind.SPIN, SimEvent.Kind.QUAKE]
	):
		return true
	if event.kind != SimEvent.Kind.HIT or _ticks.get(event.actor) != simulation.tick_count:
		return false
	# The basic attack goes on during a spin or an earthquake, and may land in the same tick.
	return event.used == null or event.used == _used[event.actor]


static func _is_basic_arrow(simulation: Simulation, event: SimEvent) -> bool:
	if event.kind != SimEvent.Kind.HIT or event.used == null or event.used.arrow_speed <= 0.0:
		return false
	return event.used == simulation.actor(event.actor).attack


## The broken rule, or an empty text. `before` has where everyone was after the tick before.
func broken_by(simulation: Simulation, event: SimEvent, before: Dictionary[int, Vector2]) -> String:
	var striker := simulation.actor(event.actor)
	if event.kind in [SimEvent.Kind.HEAVY, SimEvent.Kind.QUAKE]:
		# An order is obeyed before anyone takes a step in that tick.
		_from[striker.id] = before[striker.id]
	elif event.kind != SimEvent.Kind.HIT:
		_from[striker.id] = striker.position
	match event.kind:
		SimEvent.Kind.BLOW:
			return _broken_by_start(simulation, striker, striker.stats.blow, "blow after cooldown")
		SimEvent.Kind.HEAVY:
			var used := striker.stats.heavy
			return _broken_by_start(simulation, striker, used, "charged after cooldown")
		SimEvent.Kind.SPIN:
			return _broken_by_spin(simulation, striker, event.damage)
		SimEvent.Kind.QUAKE:
			var quake := striker.stats.command("earthquake") as QuakeSkill
			return _broken_by_start(simulation, striker, quake.attack, "one quake on a tick")
	return _broken_by_hit(simulation, event, before)


func _broken_by_hit(
	simulation: Simulation, event: SimEvent, before: Dictionary[int, Vector2]
) -> String:
	var striker := simulation.actor(event.actor)
	if _hit[striker.id].has(event.target):
		return "a blow hits each once"
	_hit[striker.id][event.target] = true
	# Actors act in id order: a target with a higher id had not moved yet.
	var at := before[event.target]
	if event.target < event.actor:
		at = simulation.actor(event.target).position
	var from := _from[striker.id]
	if from.distance_to(at) > _farthest(striker, _used[striker.id]):
		return "hit within reach"
	return "" if simulation.sees(from, at) else "no blow through a wall"


func _broken_by_start(
	simulation: Simulation, striker: SimActor, used: AttackStats, rule: String, sooner := 0
) -> String:
	var before_it := used.prepare_ticks + used.hold_ticks
	var wait := maxi(FightAttacks.cooldown(striker, used) - sooner, 1) + before_it
	var now := simulation.tick_count
	if now - _last.get([striker.id, used], -wait) < wait:
		return rule
	_last[[striker.id, used]] = now
	_ticks[striker.id] = now
	_used[striker.id] = used
	_hit[striker.id] = {}
	return ""


## Only its first hit waits for the cooldown: the others follow it.
func _broken_by_spin(simulation: Simulation, striker: SimActor, number: int) -> String:
	var used := (striker.stats.command("spin") as SpinSkill).attack
	if number == 1:
		var sooner: int = _swings.get(striker.id, 0) * striker.stats.hit_refund_ticks
		_swings[striker.id] = 0
		return _broken_by_start(simulation, striker, used, "spin after cooldown", sooner)
	_ticks[striker.id] = simulation.tick_count
	_used[striker.id] = used
	_hit[striker.id] = {}
	return ""


## Meters from the striker that a hit can be: a line also reaches its corners, and may have pushed
## its target already.
static func _farthest(striker: SimActor, used: AttackStats) -> float:
	var reach := FightAttacks.reach(striker, used)
	var corner := Vector2(reach, used.line_width / 2.0).length()
	return corner + used.push + Simulation.ARRIVAL_TOLERANCE
