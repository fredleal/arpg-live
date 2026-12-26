class_name PowerUpRules
extends RefCounted
## Power-ups (ADR 0048): the offer of three, the choice, and what the cards do. A companion is the
## one of the run (`CompanionRules`) or any other actor on the side of the hero.

const HERO := 1
const OFFERED := 3


## Whether the run stands still for a choice.
static func is_waiting(simulation: Simulation) -> bool:
	return not simulation.power_ups.offered.is_empty()


## Why a command is ignored for the sake of a choice, or an empty text for the choice itself.
static func why_ignored(simulation: Simulation, command: SimCommand) -> String:
	if command.kind != SimCommand.Kind.CHOOSE:
		return CommandRules.CHOOSING
	return "" if _picks(command, simulation) else CommandRules.NOT_OFFERED


## Whether no tick goes by, because no command chooses. All of them are then ignored.
static func stands_still(simulation: Simulation, commands: Array[SimCommand]) -> bool:
	if not is_waiting(simulation) or commands.any(_picks.bind(simulation)):
		return false
	for command: SimCommand in commands:
		var reason := why_ignored(simulation, command)
		simulation.ignored.append({"command": command, "reason": reason})
	return true


## Takes the card of a `choose` command, which `CommandRules` has allowed.
static func obeys(simulation: Simulation, command: SimCommand) -> bool:
	if command.kind != SimCommand.Kind.CHOOSE:
		return false
	choose(simulation, command.target)
	return true


static func _picks(command: SimCommand, simulation: Simulation) -> bool:
	if command.kind != SimCommand.Kind.CHOOSE or command.actor != HERO:
		return false
	return simulation.power_ups.offered.has(command.target)


## At the end of a tick.
static func after_tick(simulation: Simulation) -> void:
	var deck := simulation.power_ups.deck
	if deck != null and deck.offer_ticks.has(simulation.tick_count):
		offer(simulation)


## A wave is over, and another one is to come.
static func wave_over(simulation: Simulation) -> void:
	var deck := simulation.power_ups.deck
	if deck != null and deck.after_waves:
		offer(simulation)


## Draws up to three of the cards not taken yet. A run that is over gets none.
static func offer(simulation: Simulation) -> void:
	var state := simulation.power_ups
	if state.deck == null or is_waiting(simulation) or simulation.actor(HERO) == null:
		return
	if Outcome.of(simulation, HERO) != Outcome.Result.ONGOING:
		return
	var left := range(1, state.deck.cards.size() + 1).filter(
		func(number: int) -> bool: return not state.taken.has(number)
	)
	while not left.is_empty() and state.offered.size() < OFFERED:
		state.offered.append(left.pop_at(simulation.rng.range_int(0, left.size() - 1)))


## `number` is one of those offered.
static func choose(simulation: Simulation, number: int) -> void:
	var state := simulation.power_ups
	state.taken.append(number)
	state.offered.clear()
	var card := state.deck.cards[number - 1]
	if card.effect == PowerUp.Effect.STAT:
		var kind := Modifier.Kind.MULTIPLY if card.multiply else Modifier.Kind.ADD
		simulation.actor(HERO).add_modifier(Modifier.new(card.stat, card.amount, kind))


## The taken card with that effect, or null.
static func card_of(simulation: Simulation, effect: PowerUp.Effect) -> PowerUp:
	for number: int in simulation.power_ups.taken:
		var card := simulation.power_ups.deck.cards[number - 1]
		if card.effect == effect:
			return card
	return null


static func is_companion(simulation: Simulation, actor: SimActor) -> bool:
	if actor == simulation.companion:
		return true
	var hero := simulation.actor(HERO)
	return hero != null and actor != hero and AttackRules.same_side(hero, actor)


## The element that an attack of `attacker` leaves as its mark.
static func element_of(
	simulation: Simulation, attacker: SimActor, element: ElementState.Element
) -> ElementState.Element:
	if element == ElementState.Element.NONE or card_of(simulation, PowerUp.Effect.KINDLE) == null:
		return element
	return ElementState.Element.FIRE if is_companion(simulation, attacker) else element


## Each reaction of a blow of the hero also goes off on one enemy near its target.
static func spread(
	simulation: Simulation, striker: SimActor, reacting: Dictionary[SimActor, Reaction]
) -> void:
	var card := card_of(simulation, PowerUp.Effect.SPREAD)
	if card == null or striker.id != HERO:
		return
	var reached: Array = reacting.keys()
	for target: SimActor in reacting:
		var near := BlowRules.enemies_near(simulation, striker, target.position, card.reach)
		var next := nearest(near, target.position, reached)
		if next != null:
			reached.append(next)
			ElementRules.set_off(simulation, striker, next, reacting[target])


## One step of a dash of the hero marks who it passes with the element of the companion.
static func leave_trail(simulation: Simulation, dasher: SimActor) -> void:
	var card := card_of(simulation, PowerUp.Effect.TRAIL)
	if card == null or dasher.id != HERO:
		return
	var element := _companion_element(simulation)
	for each: SimActor in BlowRules.enemies_near(simulation, dasher, dasher.position, card.reach):
		ElementRules.mark(simulation, each, element)


## The companion that attacked `first` also attacks the nearest other enemy it reaches.
static func second_strike(simulation: Simulation, attacker: SimActor, first: SimActor) -> void:
	if attacker.attack.healing > 0 or not is_companion(simulation, attacker):
		return
	var reach := attacker.reach(attacker.attack)
	var near := BlowRules.enemies_near(simulation, attacker, attacker.position, reach)
	var next := second_target(simulation, near, attacker.position, first)
	if next != null:
		StrikeRules.use(simulation, attacker, next)


## Of the first companion whose attack has one.
static func _companion_element(simulation: Simulation) -> ElementState.Element:
	var all := simulation.near.living.duplicate()
	if simulation.companion != null:
		all.push_front(simulation.companion)
	for each: SimActor in all:
		var attack := each.attack
		if is_companion(simulation, each) and attack.element != ElementState.Element.NONE:
			return element_of(simulation, each, attack.element)
	return ElementState.Element.NONE


## Whom the twin card adds to an attack on `first`: the nearest other one of `foes`, or null.
static func second_target(
	simulation: Simulation, foes: Array[SimActor], from: Vector2, first: SimActor
) -> SimActor:
	if card_of(simulation, PowerUp.Effect.TWIN) == null:
		return null
	return nearest(foes, from, [first])


## The nearest of `actors` to `from` that is not in `without`. The first in the list wins a tie.
## Returns null when there is none.
static func nearest(actors: Array[SimActor], from: Vector2, without: Array) -> SimActor:
	var best: SimActor = null
	for each: SimActor in actors:
		if without.has(each):
			continue
		if best == null or from.distance_to(each.position) < from.distance_to(best.position):
			best = each
	return best
