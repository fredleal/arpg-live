class_name StateHash
extends RefCounted
## Sums up the state of a simulation, so that two runs can be compared, also across languages.
## The text that is hashed is described in `docs/recordings.md`.


static func text(simulation: Simulation) -> String:
	var lines := "tick %d\n" % simulation.tick_count
	for each: SimActor in simulation.actors():
		var values := [each.id, _millimeters(each.position.x), _millimeters(each.position.y)]
		lines += "actor %d %d %d %d\n" % (values + [each.health.current])
	return lines


## SHA-256 of `text`, as 64 lowercase hexadecimal digits.
static func of(simulation: Simulation) -> String:
	return text(simulation).sha256_text()


static func _millimeters(meters: float) -> int:
	return roundi(meters * 1000.0)
