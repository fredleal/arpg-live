class_name TrialRobot
extends RefCounted
## Plays the companion prototype: dodges and attacks as `CarefulRobot` does, strikes all around to
## finish a mark or to hit several, and takes a power-up at random.

const HABITS: RobotHabits = preload("res://features/simulate/careful_habits.tres")

var _player := CarefulRobot.new(HABITS)
var _cards: Rng


func _init(seed_value: int) -> void:
	# Its own source, so that the choices change nothing of what the run draws.
	_cards = Rng.new(seed_value)


func commands(simulation: Simulation) -> Array[SimCommand]:
	var offered := simulation.power_ups.offered
	if not offered.is_empty():
		var card := offered[_cards.range_int(0, offered.size() - 1)]
		return [SimCommand.choose(Outcome.HERO, card)]
	if _strikes(simulation):
		return [SimCommand.blow(Outcome.HERO)]
	return _player.commands(simulation)


func _strikes(simulation: Simulation) -> bool:
	if not CommandRules.why_ignored(simulation, SimCommand.blow(Outcome.HERO)).is_empty():
		return false
	var hero := simulation.actor(Outcome.HERO)
	var reached := BlowRules.reached(simulation, hero)
	var finishes := func(each: SimActor) -> bool:
		var state := each.elements
		if simulation.tick_count >= state.mark_until:
			return false
		return simulation.reactions.find(state.mark, hero.stats.blow.element) != null
	return reached.size() >= DungeonRobot.BLOW_AT or reached.any(finishes)
