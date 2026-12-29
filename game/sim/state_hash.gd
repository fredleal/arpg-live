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
		var exit := [millimeters(at.x), millimeters(at.y), millimeters(simulation.exit_radius)]
		lines += "exit %d %d %d\n" % exit
	for each: SimActor in simulation.actors():
		var values := [each.id, millimeters(each.position.x), millimeters(each.position.y)]
		lines += "actor %d %d %d %d\n" % (values + [each.health.current])
	for each: SimActor in simulation.actors():
		if each.memory != SimActor.Memory.NONE:
			lines += _memory_line(each)
	lines += _targets(simulation) + _charges(simulation) + _potions(simulation)
	lines += _abilities(simulation) + _bar(simulation)
	var items := _items(simulation) + _chests(simulation) + _companion(simulation)
	var skills := ElementHash.lines(simulation) + MarkRules.hashed(simulation)
	skills += _power_ups(simulation)
	lines += skills + items + _arrows(simulation)
	lines += _zones(simulation)
	var rules := RewardRules.hashed(simulation) + RunEventRules.hashed(simulation)
	rules += GoldRules.hashed(simulation)
	rules += BossRules.hashed(simulation)
	return lines + _waves(simulation) + rules + _turns(simulation)


## SHA-256 of `text`, as 64 lowercase hexadecimal digits.
static func of(simulation: Simulation) -> String:
	return text(simulation).sha256_text()


## Nothing in a run without a companion, for the same reason as `_items`.
static func _companion(simulation: Simulation) -> String:
	var companion := simulation.companion
	if companion == null:
		return ""
	var at := [millimeters(companion.position.x), millimeters(companion.position.y)]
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
			var to := [millimeters(each.charge.end.x), millimeters(each.charge.end.y)]
			lines += "runs %d %d %d\n" % ([each.id] + to)
		elif ChargerRules.busy(each):
			lines += "stunned %d %d\n" % [each.id, each.charge.stun_until]
	return lines


static func _memory_line(hunter: SimActor) -> String:
	var word := "sees" if hunter.memory == SimActor.Memory.SEES else "seeks"
	var at := [millimeters(hunter.seen_at.x), millimeters(hunter.seen_at.y)]
	return "%s %d %d %d\n" % ([word, hunter.id] + at)


## Nothing for an actor without potions, for the same reason as `_items`.
static func _potions(simulation: Simulation) -> String:
	var lines := ""
	for each: SimActor in simulation.actors():
		if each.potions > 0:
			lines += "potions %d %d\n" % [each.id, each.potions]
	return lines


## The dashes of all actors, and then the rest actor by actor, by rank. Each ability says nothing
## when it has nothing under way or cooling down, so that other runs keep their hash.
static func _abilities(simulation: Simulation) -> String:
	var lines := ""
	for dashes: bool in [true, false]:
		for each: SimActor in simulation.actors():
			for ability: CommandAbility in each.stats.commands():
				if (ability.rank() == 0) == dashes:
					lines += ability.hash_lines(simulation, each)
	return lines


## The charge and the locks of the skills. Nothing while empty and all open, as for `_items`.
static func _bar(simulation: Simulation) -> String:
	var lines := ""
	for each: SimActor in simulation.actors():
		if each.filled > 0:
			lines += "filled %d %d\n" % [each.id, each.filled]
		if each.open_skills < each.stats.skills.size():
			lines += "open %d %d\n" % [each.id, each.open_skills]
		if simulation.tick_count < each.snared_until:
			lines += "snared %d %d\n" % [each.id, each.snared_until]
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
			var place := [millimeters(at.x), millimeters(at.y), warning["due"]]
			lines += "warning %d %d %d\n" % place
	return lines


## Nothing in a run without items, so that its hash is the one it had before there were any.
static func _items(simulation: Simulation) -> String:
	var lines := ""
	for each: SimActor in simulation.actors():
		for item: Item in each.worn_items():
			lines += "worn %d %s" % [each.id, ItemHash.lines(item)]
	for found: FloorItem in simulation.floor_items:
		var values := [millimeters(found.position.x), millimeters(found.position.y)]
		lines += "item %d %d %s" % (values + [ItemHash.lines(found.item)])
	return lines


## Nothing in a run without chests, for the same reason.
static func _chests(simulation: Simulation) -> String:
	var lines := ""
	for chest: Chest in simulation.chests:
		var values := [chest.id, millimeters(chest.position.x), millimeters(chest.position.y)]
		lines += "chest %d %d %d %d\n" % (values + [int(chest.opened)])
	return lines


## Nothing in a run without zones or slows, for the same reason as `_items`.
static func _zones(simulation: Simulation) -> String:
	var lines := ""
	for zone: Zone in simulation.zones:
		var values := [zone.kind, zone.owner, millimeters(zone.at.x), millimeters(zone.at.y)]
		lines += "zone %d %d %d %d %d\n" % (values + [zone.until])
	for each: SimActor in simulation.actors():
		if simulation.tick_count < each.slowed_until:
			lines += "slowed %d %d %d\n" % [each.id, each.slowed_until, each.slow_percent]
	return lines


static func _arrows(simulation: Simulation) -> String:
	var lines := ""
	for arrow: Arrow in simulation.arrows:
		var at := [millimeters(arrow.position.x), millimeters(arrow.position.y)]
		var to := [millimeters(arrow.end.x), millimeters(arrow.end.y)]
		lines += "arrow %d %d %d %d %d\n" % ([arrow.shooter] + at + to)
		for id: int in arrow.struck:
			lines += "through %d\n" % id
	return lines


## Nothing in a run without turns, for the same reason as `_items`.
static func _turns(simulation: Simulation) -> String:
	if simulation.close_attackers == 0:
		return ""
	var lines := "turns %d\n" % simulation.close_attackers
	for each: SimActor in simulation.actors():
		if each.preparing != 0:
			var aim := [millimeters(each.aim.x), millimeters(each.aim.y)]
			lines += (
				"prepares %d %d %d %d %d\n" % ([each.id, each.preparing, each.strike_tick] + aim)
			)
		if PrepareRules.recovers(each, simulation.tick_count):
			lines += "recovers %d %d\n" % [each.id, each.last_attack_tick]
	return lines


static func millimeters(meters: float) -> int:
	return roundi(meters * 1000.0)
