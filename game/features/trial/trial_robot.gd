class_name TrialRobot
extends RefCounted
## Plays the companion prototype: dodges and attacks as `CarefulRobot` does, strikes all around, or
## casts the spell of a staff, to finish a mark or to hit several, uses the quick ability the same
## way while the strong one is not wanted, and takes a power-up at random.

const HABITS: RobotHabits = preload("res://features/simulate/careful_habits.tres")

var _player := TrialWalker.new(HABITS)
var _cards: Rng


func _init(seed_value: int) -> void:
	# Its own source, so that the choices change nothing of what the run draws.
	_cards = Rng.new(seed_value)


func commands(simulation: Simulation) -> Array[SimCommand]:
	var offered := simulation.power_ups.offered
	if not offered.is_empty():
		var card := offered[_cards.range_int(0, offered.size() - 1)]
		return [SimCommand.choose(Outcome.HERO, card)]
	var strike := _strike(simulation)
	if strike != null:
		return [strike]
	if _wants_quick(simulation):
		return [SimCommand.quick(Outcome.HERO)]
	return _player.commands(simulation)


## The blow or the spell to send now, or null.
func _strike(simulation: Simulation) -> SimCommand:
	var blow := SimCommand.blow(Outcome.HERO)
	if not CommandRules.why_ignored(simulation, blow).is_empty():
		return null
	var hero := simulation.actor(Outcome.HERO)
	if SpellRules.is_spell(hero.stats.blow):
		return _spell(simulation, hero)
	var reached := BlowRules.reached(simulation, hero)
	var many := reached.size() >= DungeonRobot.BLOW_AT
	var bursts := not reached.is_empty() and _is_charged(simulation, hero)
	return blow if many or bursts or reached.any(_finishes.bind(simulation, hero)) else null


## Ready, and it would finish a mark or hit several.
func _wants_quick(simulation: Simulation) -> bool:
	if not CommandRules.why_ignored(simulation, SimCommand.quick(Outcome.HERO)).is_empty():
		return false
	var hero := simulation.actor(Outcome.HERO)
	var way := QuickRules.aim(simulation, hero)
	var reached := QuickRules.reached(simulation, hero, way)
	var finishes := reached.any(QuickRules.finishes.bind(simulation, hero.stats.quick))
	var bursts := not reached.is_empty() and _is_charged(simulation, hero)
	return finishes or bursts or reached.size() >= DungeonRobot.BLOW_AT


## Whether the burst is ready with a full shield, which is worth a strike on its own.
static func _is_charged(simulation: Simulation, hero: SimActor) -> bool:
	if not LightRules.is_ready(simulation, hero):
		return false
	return hero.shield >= (simulation.companion.stats as CompanionStats).shield_limit


## On a mark it can finish, else on the best group when that has several.
func _spell(simulation: Simulation, hero: SimActor) -> SimCommand:
	var used := hero.stats.blow
	var reach := hero.reach(used)
	for each: SimActor in BlowRules.enemies_near(simulation, hero, hero.position, reach):
		if _finishes(each, simulation, hero):
			return SimCommand.cast(Outcome.HERO, each.position)
	var point := SpellRules.best_point(simulation, hero, used)
	if point == Vector2.INF:
		return null
	var reached := SpellRules.group(simulation, hero, point, used).size()
	var many := reached >= DungeonRobot.BLOW_AT or _is_charged(simulation, hero)
	return SimCommand.blow(Outcome.HERO) if many else null


static func _finishes(each: SimActor, simulation: Simulation, hero: SimActor) -> bool:
	return QuickRules.finishes(each, simulation, hero.stats.blow)
