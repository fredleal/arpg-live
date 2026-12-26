class_name ScenarioCompanion
## What a scenario expects of the companion: where it is.


static func differences(expected: Vector2, simulation: Simulation) -> PackedStringArray:
	var companion := simulation.companion
	if companion == null:
		return ["there is no companion"]
	if companion.position.distance_to(expected) <= ScenarioExpectation.TOLERANCE:
		return []
	return ["companion: expected %s, got %s" % [expected, companion.position]]
