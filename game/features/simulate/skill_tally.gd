class_name SkillTally
extends RefCounted
## Counts how often the hero used the chain and the spin, and how many enemies each use reached:
## the chain pulled them, the spin hit them.

## For each skill, `uses` and the `enemies` of all of them. Plain data.
var counts := {"chain": {"uses": 0, "enemies": 0}, "spin": {"uses": 0, "enemies": 0}}

var _hero_id: int
## Whom the spin under way has hit.
var _spun: Dictionary[int, bool] = {}


func _init(hero_id: int) -> void:
	_hero_id = hero_id


## Call it with the events of each tick.
func add_tick(events: Array[SimEvent]) -> void:
	var doing := ""
	for event: SimEvent in events:
		if event.actor != _hero_id:
			continue
		if event.kind == SimEvent.Kind.CHAIN:
			doing = "chain"
			counts[doing]["uses"] += 1
		elif event.kind == SimEvent.Kind.SPIN:
			doing = "spin"
			if event.damage == 1:
				counts[doing]["uses"] += 1
				_spun.clear()
		elif doing == "chain" and event.kind == SimEvent.Kind.YANK:
			counts[doing]["enemies"] += 1
		elif doing == "spin" and event.kind == SimEvent.Kind.HIT and not _spun.has(event.target):
			_spun[event.target] = true
			counts[doing]["enemies"] += 1


## Adds the `counts` of another one.
func add(more: Dictionary) -> void:
	for skill: String in more:
		for key: String in more[skill]:
			counts[skill][key] += more[skill][key]


## The counts, with the enemies of a use on average.
func summary() -> Dictionary:
	var sums := counts.duplicate(true)
	for skill: String in sums:
		var uses: int = sums[skill]["uses"]
		var average: float = sums[skill]["enemies"] / float(maxi(uses, 1))
		sums[skill]["enemies_per_use"] = snappedf(average, 0.01)
	return sums
