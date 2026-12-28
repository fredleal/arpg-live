class_name AreaCount
extends RefCounted
## How many enemies each area hit of the hero reaches on average, by what made it.

## Hits and enemies reached, by what made them.
var hits: Dictionary[String, int] = {}
var reached: Dictionary[String, int] = {}


## Call it after every tick. A hit of an area reaches those hurt right after its event.
func count(simulation: Simulation) -> void:
	var of := ""
	var found: Dictionary[int, bool] = {}
	for event: SimEvent in simulation.events:
		if event.actor != Outcome.HERO:
			continue
		if event.kind == SimEvent.Kind.HIT:
			found[event.target] = true
			continue
		var next := _name(event)
		if not next.is_empty():
			_add(of, found.size())
			of = next
			found = {}
			if next == "vortex":
				_add("vortex", simulation.zones.back().pulls.size())
				of = ""
	_add(of, found.size())


## The average over all area hits.
func average() -> float:
	var all := 0
	var enemies := 0
	for name: String in hits:
		all += hits[name]
		enemies += reached[name]
	return enemies / float(maxi(all, 1))


static func _name(event: SimEvent) -> String:
	if event.kind == SimEvent.Kind.BURST:
		return "bolt"
	if event.kind != SimEvent.Kind.SPELL:
		return ""
	var names: Array = SimEvent.Spell.keys()
	var name: String = names[event.target]
	return "" if name in ["BLINK", "METEOR"] else name.to_lower()


## One that reaches nobody, such as ground that burns with no one on it, is no hit.
func _add(name: String, enemies: int) -> void:
	if name.is_empty() or enemies == 0:
		return
	hits[name] = hits.get(name, 0) + 1
	reached[name] = reached.get(name, 0) + enemies
