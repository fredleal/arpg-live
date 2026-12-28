class_name GroupHit
extends RefCounted
## Tells from the events of one tick how many enemies one hit of the hero reached, for what is seen
## and heard of it. A hit comes with a swing, a blow, a quick one, a charged one, a spin, an
## earthquake or a burst: burns that bite many in the same tick are not one hit.

const GROUP: GroupHitData = preload("res://core/group_hit.tres")
const CRUSH: GroupHitData = preload("res://core/crush_hit.tres")
const STRIKES: Array[SimEvent.Kind] = [
	SimEvent.Kind.SWING,
	SimEvent.Kind.BLOW,
	SimEvent.Kind.QUICK,
	SimEvent.Kind.BURST,
	SimEvent.Kind.HEAVY,
	SimEvent.Kind.SPELL,
	SimEvent.Kind.SPIN,
	SimEvent.Kind.QUAKE,
]


## Null when it reached too few for a group.
static func data_for(events: Array[SimEvent], hero_id: int) -> GroupHitData:
	var count := reached(events, hero_id)
	if count >= CRUSH.enemies:
		return CRUSH
	return GROUP if count >= GROUP.enemies else null


## The enemies that lost health to the hero.
static func reached(events: Array[SimEvent], hero_id: int) -> int:
	var struck := false
	var targets: Dictionary[int, bool] = {}
	for event: SimEvent in events:
		if event.actor != hero_id:
			continue
		# The bites of burning ground come again and again.
		if event.kind == SimEvent.Kind.SPELL and event.target == SimEvent.Spell.BURN:
			continue
		if event.kind in STRIKES:
			struck = true
		elif event.kind == SimEvent.Kind.HIT and event.damage > 0:
			targets[event.target] = true
	return targets.size() if struck else 0
