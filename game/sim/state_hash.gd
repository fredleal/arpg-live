class_name StateHash
extends RefCounted
## Sums up the state of a simulation, so that two runs can be compared, also across languages.
## The text that is hashed is described in `docs/recordings.md`.


static func text(simulation: Simulation) -> String:
	var lines := "tick %d\n" % simulation.tick_count
	# Only when there is one, so that runs without a class keep their hash.
	if not simulation.hero_class.is_empty():
		lines += "class %s\n" % simulation.hero_class
	if simulation.exit_radius > 0:
		var at := simulation.exit_point
		var exit := [_millimeters(at.x), _millimeters(at.y), _millimeters(simulation.exit_radius)]
		lines += "exit %d %d %d\n" % exit
	for each: SimActor in simulation.actors():
		var values := [each.id, _millimeters(each.position.x), _millimeters(each.position.y)]
		lines += "actor %d %d %d %d\n" % (values + [each.health.current])
	for each: SimActor in simulation.actors():
		if each.memory != SimActor.Memory.NONE:
			lines += _memory_line(each)
	lines += (
		_targets(simulation) + _charges(simulation) + _potions(simulation) + _dashes(simulation)
	)
	var items := _items(simulation) + _chests(simulation) + _companion(simulation)
	var skills := _blows(simulation) + ElementHash.lines(simulation) + _power_ups(simulation)
	lines += skills + items + _arrows(simulation)
	return lines + _waves(simulation) + RewardRules.hashed(simulation) + _turns(simulation)


## SHA-256 of `text`, as 64 lowercase hexadecimal digits.
static func of(simulation: Simulation) -> String:
	return text(simulation).sha256_text()


## Nothing in a run without a companion, for the same reason as `_items`.
static func _companion(simulation: Simulation) -> String:
	var companion := simulation.companion
	if companion == null:
		return ""
	var at := [_millimeters(companion.position.x), _millimeters(companion.position.y)]
	var lines := "companion %d %d %d\n" % (at + [companion.last_attack_tick])
	for each: SimActor in simulation.actors():
		if each.shield > 0:
			lines += "shield %d %d\n" % [each.id, each.shield]
	return lines


## Only for an actor that seeks and has chosen, so that other runs keep their hash.
static func _targets(simulation: Simulation) -> String:
	var lines := ""
	for each: SimActor in simulation.actors():
		if each.stats.seeks and each.prey != 0:
			lines += "chooses %d %d\n" % [each.id, each.prey]
		if each.chosen != 0:
			lines += "chosen %d %d\n" % [each.id, each.chosen]
	return lines


## Nothing in a run in which nobody runs or is stunned, for the same reason as `_items`.
static func _charges(simulation: Simulation) -> String:
	var lines := ""
	for each: SimActor in simulation.actors():
		if ChargerRules.runs(each):
			var to := [_millimeters(each.charge.end.x), _millimeters(each.charge.end.y)]
			lines += "runs %d %d %d\n" % ([each.id] + to)
		elif ChargerRules.busy(each):
			lines += "stunned %d %d\n" % [each.id, each.charge.stun_until]
	return lines


static func _memory_line(hunter: SimActor) -> String:
	var word := "sees" if hunter.memory == SimActor.Memory.SEES else "seeks"
	var at := [_millimeters(hunter.seen_at.x), _millimeters(hunter.seen_at.y)]
	return "%s %d %d %d\n" % ([word, hunter.id] + at)


## Nothing for an actor without potions, for the same reason as `_items`.
static func _potions(simulation: Simulation) -> String:
	var lines := ""
	for each: SimActor in simulation.actors():
		if each.potions > 0:
			lines += "potions %d %d\n" % [each.id, each.potions]
	return lines


## Only for a dash that is under way or cooling down, so that other runs keep their hash.
static func _dashes(simulation: Simulation) -> String:
	var lines := ""
	for each: SimActor in simulation.actors():
		var tick := simulation.tick_count
		if each.dash != null and (each.is_dashing(tick) or tick < each.dash.ready):
			lines += "dash %d %d %d\n" % [each.id, each.dash.end, each.dash.ready]
	return lines


## As for dashes: only for a blow being prepared or cooling down, and where a spell will land.
static func _blows(simulation: Simulation) -> String:
	var lines := ""
	for each: SimActor in simulation.actors():
		if simulation.tick_count < each.quick_ready:
			lines += "quick %d %d\n" % [each.id, each.quick_ready]
		if each.blow_strike != 0 or simulation.tick_count < each.blow_ready:
			lines += "blow %d %d %d\n" % [each.id, each.blow_strike, each.blow_ready]
		if each.blow_strike != 0 and SpellRules.is_spell(each.stats.blow):
			var at := [_millimeters(each.blow_at.x), _millimeters(each.blow_at.y)]
			lines += "spell %d %d %d\n" % ([each.id] + at)
	return lines


## Nothing in a run without an offer, for the same reason as `_items`.
static func _power_ups(simulation: Simulation) -> String:
	var lines := ""
	for number: int in simulation.power_ups.offered:
		lines += "offered %d\n" % number
	for number: int in simulation.power_ups.taken:
		lines += "power %d\n" % number
	return lines


## Nothing in a run without rooms with waves, for the same reason as `_items`.
static func _waves(simulation: Simulation) -> String:
	var lines := ""
	for arena: Arena in simulation.waves.arenas:
		var values := [arena.stage, arena.wave, arena.next_wave_tick, arena.queue.size()]
		lines += "waves %d %d %d %d\n" % values
		for warning: Dictionary in arena.warnings:
			var at: Vector2 = warning["at"]
			var place := [_millimeters(at.x), _millimeters(at.y), warning["due"]]
			lines += "warning %d %d %d\n" % place
	return lines


## Nothing in a run without items, so that its hash is the one it had before there were any.
static func _items(simulation: Simulation) -> String:
	var lines := ""
	for each: SimActor in simulation.actors():
		for item: Item in each.worn_items():
			lines += "worn %d %s\n" % [each.id, _item(item)] + _bonuses(item)
	for found: FloorItem in simulation.floor_items:
		var values := [_millimeters(found.position.x), _millimeters(found.position.y)]
		lines += "item %d %d %s\n" % (values + [_item(found.item)]) + _bonuses(found.item)
	return lines


## Nothing in a run without chests, for the same reason.
static func _chests(simulation: Simulation) -> String:
	var lines := ""
	for chest: Chest in simulation.chests:
		var values := [chest.id, _millimeters(chest.position.x), _millimeters(chest.position.y)]
		lines += "chest %d %d %d %d\n" % (values + [int(chest.opened)])
	return lines


## The kind and then the name, which may have spaces.
static func _item(item: Item) -> String:
	var kind: String = Item.Kind.find_key(item.kind)
	return "%s %s" % [kind.to_lower(), item.title]


## One line for each, in the order of the kinds, after the line of the item.
static func _bonuses(item: Item) -> String:
	var lines := ""
	for stat: Item.Stat in Item.Stat.values():
		if item.bonuses.has(stat):
			lines += "bonus %s %d\n" % [Item.stat_name(stat), item.bonuses[stat]]
	return lines


static func _arrows(simulation: Simulation) -> String:
	var lines := ""
	for arrow: Arrow in simulation.arrows:
		var at := [_millimeters(arrow.position.x), _millimeters(arrow.position.y)]
		var to := [_millimeters(arrow.end.x), _millimeters(arrow.end.y)]
		lines += "arrow %d %d %d %d %d\n" % ([arrow.shooter] + at + to)
	return lines


## Nothing in a run without turns, for the same reason as `_items`.
static func _turns(simulation: Simulation) -> String:
	if simulation.close_attackers == 0:
		return ""
	var lines := "turns %d\n" % simulation.close_attackers
	for each: SimActor in simulation.actors():
		if each.preparing != 0:
			var aim := [_millimeters(each.aim.x), _millimeters(each.aim.y)]
			lines += (
				"prepares %d %d %d %d %d\n" % ([each.id, each.preparing, each.strike_tick] + aim)
			)
		if PrepareRules.recovers(each, simulation.tick_count):
			lines += "recovers %d %d\n" % [each.id, each.last_attack_tick]
	return lines


static func _millimeters(meters: float) -> int:
	return roundi(meters * 1000.0)
