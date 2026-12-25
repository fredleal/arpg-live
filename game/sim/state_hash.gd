class_name StateHash
extends RefCounted
## Sums up the state of a simulation, so that two runs can be compared, also across languages.
## The text that is hashed is described in `docs/recordings.md`.


static func text(simulation: Simulation) -> String:
	var lines := "tick %d\n" % simulation.tick_count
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
	return lines


## SHA-256 of `text`, as 64 lowercase hexadecimal digits.
static func of(simulation: Simulation) -> String:
	return text(simulation).sha256_text()


static func _memory_line(hunter: SimActor) -> String:
	var word := "sees" if hunter.memory == SimActor.Memory.SEES else "seeks"
	var at := [_millimeters(hunter.seen_at.x), _millimeters(hunter.seen_at.y)]
	return "%s %d %d %d\n" % ([word, hunter.id] + at)


static func _millimeters(meters: float) -> int:
	return roundi(meters * 1000.0)
