class_name ScenarioFloor
extends RefCounted
## What a scenario expects on the floor: each item and where it lies, in the order it got there.


static func check_list(data: Dictionary, where: String, check: DataCheck) -> void:
	for value: Variant in check.list(data, "floor", where):
		var entry := check.object(value, where + " item", ["item", "position"])
		check.point(entry, "position", where)


## Empty when the floor is as expected.
static func differences(expected: Array, simulation: Simulation) -> PackedStringArray:
	var found := simulation.floor_items
	var same := found.size() == expected.size()
	for index in found.size() if same else 0:
		var point := Vector2(expected[index]["position"][0], expected[index]["position"][1])
		same = same and found[index].item.title == expected[index]["item"]
		same = same and found[index].position.distance_to(point) <= ScenarioExpectation.TOLERANCE
	if same:
		return []
	var lie := func(each: FloorItem) -> String: return "%s at %s" % [each.item.title, each.position]
	return ["floor: expected %s, got %s" % [expected, found.map(lie)]]
