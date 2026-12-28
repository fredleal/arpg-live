class_name ElementHash
extends RefCounted
## For `StateHash`: the lines of what the elements have left on the actors.


## Only for living actors and for what has not run out, so that runs without elements keep their
## hash.
static func lines(simulation: Simulation) -> String:
	var found := ""
	for each: SimActor in simulation.actors():
		if not each.health.is_dead():
			found += _element_lines(each, simulation.tick_count) + _steady_line(simulation, each)
		if not each.health.is_dead() and simulation.tick_count < each.elements.stun_free_at:
			found += "steadfast %d %d\n" % [each.id, each.elements.stun_free_at]
	return found


## Only during the break after a hold or a blindness, and only with a table that has one.
static func _steady_line(simulation: Simulation, actor: SimActor) -> String:
	if simulation.reactions == null or not ElementRules.is_steadying(simulation, actor):
		return ""
	return "steady %d %d\n" % [actor.id, ElementRules.steady_until(simulation, actor)]


static func _element_lines(actor: SimActor, tick: int) -> String:
	var state := actor.elements
	var lines := ""
	if tick < state.mark_until:
		var element: String = ElementState.Element.find_key(state.mark)
		lines += "mark %d %s %d\n" % [actor.id, element.to_lower(), state.mark_until]
	var lasting := {"frozen": state.frozen_until, "shocked": state.shocked_until}
	lasting["blind"] = state.blind_until
	for word: String in lasting:
		if tick < lasting[word]:
			lines += "%s %d %d\n" % [word, actor.id, lasting[word]]
	if state.burn != null:
		var values := [actor.id, state.burn.damage, state.burn.every_ticks, state.burn_next]
		lines += "burn %d %d %d %d %d %d\n" % (values + [state.burn_until, state.burn_by])
	return lines
