class_name FilmChoice
extends RefCounted
## Which parts of a run the film shows, and which of two runs makes the better film.


## One `{moment, floor, from, to}` in ticks for each cut whose moment is in `moments`, which has
## the floor and the tick of each as a `Vector2i`. In the order of the run, without repeats.
static func windows(cuts: Array, moments: Dictionary) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for cut: FilmCut in cuts:
		if moments.has(cut.moment):
			found.append(_window(cut, moments[cut.moment]))
	found.sort_custom(_earlier)
	for index in range(1, found.size()):
		var last := found[index - 1]
		if found[index]["floor"] == last["floor"]:
			found[index]["from"] = maxi(found[index]["from"], last["to"])
			found[index]["to"] = maxi(found[index]["to"], found[index]["from"])
	return found


static func seconds(shown: Array[Dictionary]) -> float:
	var ticks := 0
	for window in shown:
		ticks += window["to"] - window["from"]
	return float(ticks) / Simulation.TICKS_PER_SECOND


## The rule of the run: the larger group; then the less health left at the end; then the lower
## seed. A run is `{seed, group, health}`, and an empty one is none.
static func is_better(run: Dictionary, than: Dictionary) -> bool:
	if than.is_empty():
		return true
	if run["group"] != than["group"]:
		return run["group"] > than["group"]
	if run["health"] != than["health"]:
		return run["health"] < than["health"]
	return run["seed"] < than["seed"]


static func _window(cut: FilmCut, at: Vector2i) -> Dictionary:
	var from := at.y - roundi(cut.before * Simulation.TICKS_PER_SECOND)
	var to := at.y + roundi(cut.after * Simulation.TICKS_PER_SECOND)
	return {"moment": cut.moment, "floor": at.x, "from": maxi(from, 0), "to": to}


static func _earlier(one: Dictionary, other: Dictionary) -> bool:
	if one["floor"] != other["floor"]:
		return one["floor"] < other["floor"]
	return one["from"] < other["from"]
