class_name RobotEyes
extends RefCounted
## What the careful robot has noticed: only what a player can see on the screen, and only once it
## has been in view for the reaction time.

## The enemies, those of them that show a warning, the arrows and the items on the floor.
var enemies: Array[SimActor] = []
var warning: Array[SimActor] = []
var arrows: Array[Arrow] = []
var items: Array[FloorItem] = []
## Who is looking, and the tick of the last look.
var hero: SimActor
var tick := 0

var _habits: RobotHabits
## The tick each thing that is in view came into it.
var _since := {}
## The warnings it has reacted to: their areas stay on its mind until the strike.
var _known := {}
var _simulation: Simulation
var _from: Vector2


func _init(habits: RobotHabits) -> void:
	_habits = habits


func look(simulation: Simulation, looker: SimActor) -> void:
	hero = looker
	tick = simulation.tick_count
	_simulation = simulation
	_from = hero.position
	enemies = []
	warning = []
	arrows = []
	items = []
	_look_at_enemies(hero.id)
	for arrow: Arrow in simulation.arrows:
		if arrow.shooter != hero.id and _notices(arrow, arrow.position):
			arrows.append(arrow)
	for found: FloorItem in simulation.floor_items:
		if _notices(found, found.position):
			items.append(found)


func _look_at_enemies(hero_id: int) -> void:
	for each: SimActor in _simulation.targets_of(hero_id):
		if _notices(each, each.position):
			enemies.append(each)
		# A heal that is being prepared hits nobody. A charger that runs shows no preparation.
		var prepares := each.preparing != 0 and each.attack.healing == 0
		if not prepares and not ChargerRules.runs(each):
			continue
		# A warning is new each time, so it takes the reaction time again. The charge, or else the
		# tick of the strike, tells one warning from the next.
		var key: Variant = "%d at %d" % [each.id, each.strike_tick]
		if each.attack.charge_speed > 0.0:
			key = each.charge
		if _known.has(key) or _notices(key, each.position):
			_known[key] = true
			warning.append(each)


func _notices(thing: Variant, at: Vector2) -> bool:
	if _from.distance_to(at) > _habits.sight or not _simulation.sees(_from, at):
		# Out of view: when it comes back it takes the reaction time again.
		_since.erase(thing)
		return false
	var since: int = _since.get_or_add(thing, _simulation.tick_count)
	return _simulation.tick_count - since >= _habits.reaction_ticks
