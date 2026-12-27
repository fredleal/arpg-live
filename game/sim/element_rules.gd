class_name ElementRules
extends RefCounted
## Elements that react (ADR 0047): a hit leaves a mark, a finishing ability with an element uses
## it up and sets off the reaction of the two, and this is what the reactions do.


## A newer mark replaces the older one. Without a table elements do nothing.
static func mark(simulation: Simulation, target: SimActor, element: ElementState.Element) -> void:
	if simulation.reactions == null or element == ElementState.Element.NONE:
		return
	target.elements.mark = element
	target.elements.mark_until = simulation.tick_count + simulation.reactions.mark_ticks


## The reaction that a finisher of `element` would set off on the mark of `target`, or null.
static func reaction_to(
	simulation: Simulation, target: SimActor, element: ElementState.Element
) -> Reaction:
	var state := target.elements
	if simulation.reactions == null or simulation.tick_count >= state.mark_until:
		return null
	return simulation.reactions.find(state.mark, element)


## Uses up the mark of `target` for a finisher of `element`, and returns their reaction, or null.
static func take_mark(
	simulation: Simulation, target: SimActor, element: ElementState.Element
) -> Reaction:
	var found := reaction_to(simulation, target, element)
	if found != null:
		target.elements.mark_until = 0
	return found


static func set_off(
	simulation: Simulation, striker: SimActor, target: SimActor, reaction: Reaction
) -> void:
	var event := SimEvent.new(SimEvent.Kind.REACTION, striker.id, target.id)
	event.reaction = reaction
	simulation.events.append(event)
	match reaction.effect:
		Reaction.Effect.FREEZE, Reaction.Effect.STUN:
			_hold(simulation, target, reaction)
		Reaction.Effect.BLIND:
			for each: SimActor in _around(simulation, striker, target, reaction):
				blind(simulation, each, reaction)
		Reaction.Effect.JUMP, Reaction.Effect.EXPLODE:
			_burst(simulation, striker, target, reaction)
		Reaction.Effect.BURN:
			_ignite(simulation, striker, target, reaction)


static func is_blind(simulation: Simulation, actor: SimActor) -> bool:
	return simulation.tick_count < actor.elements.blind_until


## Whether it is frozen or stunned by a reaction.
static func is_held(simulation: Simulation, actor: SimActor) -> bool:
	var tick := simulation.tick_count
	return tick < actor.elements.frozen_until or tick < actor.elements.shocked_until


## The turn of an actor as far as reactions decide it: a burn bites, and true is returned when
## that was all it does. A held actor does nothing, and a blind one only ends its walk,
## dash or run.
static func suffer(simulation: Simulation, actor: SimActor) -> bool:
	# Every actor passes here on every tick, so a run without elements leaves at once.
	# A stun of a skill holds also without them.
	if simulation.reactions == null:
		return is_held(simulation, actor)
	_bite(simulation, actor)
	if actor.health.is_dead() or is_held(simulation, actor):
		return true
	var committed := ChargerRules.busy(actor) or actor.is_dashing(simulation.tick_count)
	if committed or not is_blind(simulation, actor):
		return false
	if actor.order == SimActor.Order.MOVE:
		Walking.follow(simulation, actor)
		actor.stay_in_room()
	return true


static func _hold(simulation: Simulation, target: SimActor, reaction: Reaction) -> void:
	var until := _until(simulation, target, reaction, is_held(simulation, target))
	if until == 0:
		return
	if reaction.effect == Reaction.Effect.FREEZE:
		target.elements.frozen_until = maxi(target.elements.frozen_until, until)
	else:
		target.elements.shocked_until = maxi(target.elements.shocked_until, until)
	seize(simulation, target)


## Ends what the target was doing, when something begins to hold it.
static func seize(simulation: Simulation, target: SimActor) -> void:
	_interrupt(target)
	# The dash ends, and its cooldown stays.
	if target.dash != null:
		target.dash.end = mini(target.dash.end, simulation.tick_count - 1)
	if ChargerRules.runs(target):
		target.charge = null
		target.position = PlaceRules.place(simulation, target, target.position)


static func blind(simulation: Simulation, target: SimActor, reaction: Reaction) -> void:
	var until := _until(simulation, target, reaction, is_blind(simulation, target))
	if until != 0:
		target.elements.blind_until = maxi(target.elements.blind_until, until)
		_interrupt(target)


## The tick it ends. 0, which is nothing, during the break after the last one. A boss also gets
## no more than the limit, and nothing while it lasts.
static func _until(
	simulation: Simulation, target: SimActor, reaction: Reaction, already: bool
) -> int:
	if is_steadying(simulation, target):
		return 0
	if target.stats.volley == null:
		return simulation.tick_count + reaction.ticks
	if already:
		return 0
	return simulation.tick_count + mini(reaction.ticks, simulation.reactions.boss_limit_ticks)


## Whether what held or blinded it last is still on, or ended within the break of the table.
static func is_steadying(simulation: Simulation, target: SimActor) -> bool:
	var pause := simulation.reactions.hold_break_ticks
	return pause > 0 and simulation.tick_count < steady_until(simulation, target)


## The first tick on which it can be held or blinded again, or 0 without a break.
static func steady_until(simulation: Simulation, target: SimActor) -> int:
	var state := target.elements
	var last := maxi(maxi(state.frozen_until, state.shocked_until), state.blind_until)
	return 0 if last == 0 else last + simulation.reactions.hold_break_ticks


## Gives up what is being prepared. A charger that runs or is stunned goes on.
static func _interrupt(target: SimActor) -> void:
	target.preparing = 0
	target.blow_strike = 0
	if target.charge != null and target.charge.phase == Charge.Phase.AIM:
		target.charge = null


static func _burst(
	simulation: Simulation, striker: SimActor, target: SimActor, reaction: Reaction
) -> void:
	for each: SimActor in _around(simulation, striker, target, reaction):
		var spared := each == target and reaction.effect == Reaction.Effect.JUMP
		if not spared and not each.is_dashing(simulation.tick_count):
			StrikeRules.hurt(simulation, striker.id, each, reaction.damage)


## The enemies of the striker that a reaction on `target` gets to.
static func _around(
	simulation: Simulation, striker: SimActor, target: SimActor, reaction: Reaction
) -> Array[SimActor]:
	return BlowRules.enemies_near(simulation, striker, target.position, reaction.reach)


static func _ignite(
	simulation: Simulation, striker: SimActor, target: SimActor, reaction: Reaction
) -> void:
	var state := target.elements
	# A burn that ends before its first bite is none.
	state.burn = reaction if reaction.every_ticks <= reaction.ticks else null
	state.burn_by = striker.id
	state.burn_next = simulation.tick_count + reaction.every_ticks
	state.burn_until = simulation.tick_count + reaction.ticks


## A burn bites also while the actor dashes.
static func _bite(simulation: Simulation, actor: SimActor) -> void:
	var state := actor.elements
	if state.burn == null or simulation.tick_count < state.burn_next:
		return
	var damage := state.burn.damage
	state.burn_next += state.burn.every_ticks
	if state.burn_next > state.burn_until:
		state.burn = null
	StrikeRules.hurt(simulation, state.burn_by, actor, damage)
