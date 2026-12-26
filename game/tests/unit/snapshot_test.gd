extends GdUnitTestSuite
## A run that is restored from its snapshot goes on as the one it was taken from (ADR 0052).

const SCENARIOS := "res://tests/scenarios"
const RECORDINGS := "res://tests/recordings"

## What the snapshots of the recorded runs have held, so that none of it goes untested.
var _held: Dictionary[String, bool] = {}


func test_every_scenario_and_recording_goes_on_the_same_from_its_middle() -> void:
	_check_folder(SCENARIOS)
	_check_folder(RECORDINGS)

	var all := ["arrows", "burn", "companion", "mark", "offer", "power_up", "waves", "warnings"]
	assert_array(_held.keys()).contains(all)


# gdlint: disable=unused-argument
func test_a_fight_on_each_floor_goes_on_the_same(
	floor_number: int, test_parameters := [[1], [2], [3]]
) -> void:
	var world: World = auto_free(World.new())
	var descent := DungeonDescent.new(5)
	descent.rules.floor_number = floor_number
	var hero := descent.enter(world, [])
	var simulation := world.simulation
	simulation.actor(hero).invincible = true
	var order: Array[SimCommand] = [SimCommand.attack(hero, simulation.actors()[1].id)]
	simulation.step(order)
	for tick in 400:
		simulation.step()
	var hurt := func(each: SimActor) -> bool: return each.health.current < each.health.maximum
	assert_bool(simulation.actors().any(hurt)).is_true()

	var restored := Snapshot.restore(Snapshot.take(simulation))

	for tick in 300:
		simulation.step()
		restored.step()
	_assert_same(restored, simulation, "floor %d" % floor_number)


# gdlint: enable=unused-argument


func test_floors_are_as_many_as_the_test_covers() -> void:
	assert_int(DungeonDescent.FLOORS.count()).is_equal(3)


func test_broken_data_gives_no_run() -> void:
	var good := Snapshot.take(Simulation.new(1, Rect2(0, 0, 5, 5)))
	var changed := good.duplicate()
	changed[changed.size() - 1] ^= 1

	for data: PackedByteArray in [PackedByteArray(), good.slice(0, 40), changed]:
		assert_object(Snapshot.restore(data)).is_null()


## A new `var` in a class of the rules must be saved, or be named as one that is not state.
func test_every_variable_of_the_rules_is_in_the_snapshot() -> void:
	var missing := PackedStringArray()
	for file in DirAccess.get_files_at("res://sim"):
		if file.ends_with(".gd"):
			missing.append_array(SnapshotFields.unlisted(load("res://sim/" + file)))

	assert_array(Array(missing)).is_empty()


func _check_folder(folder: String) -> void:
	for file in DirAccess.get_files_at(folder):
		if file.ends_with(".json"):
			_check_file(folder.path_join(file))


## Takes a snapshot at a third and at two thirds of the run, and runs each of them to the end.
func _check_file(path: String) -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	for part: int in [1, 2]:
		var check := DataCheck.new()
		var run := RunData.read(data, check)
		assert_array(Array(check.errors)).override_failure_message(path).is_empty()
		var ticks := int(data["ticks"])
		for tick in ticks * part / 3:
			run.advance()
		_note(run.simulation)
		var other := RunData.read(data, DataCheck.new())
		other.simulation = Snapshot.restore(Snapshot.take(run.simulation))
		_assert_same(other.simulation, run.simulation, path)
		for tick in ticks - ticks * part / 3:
			run.advance()
			other.advance()
		_assert_same(other.simulation, run.simulation, path)


func _note(simulation: Simulation) -> void:
	var marked := func(each: SimActor) -> bool: return each.elements.mark != 0
	var burning := func(each: SimActor) -> bool: return each.elements.burn != null
	var found := {
		"arrows": not simulation.arrows.is_empty(),
		"burn": simulation.actors().any(burning),
		"companion": simulation.companion != null,
		"mark": simulation.actors().any(marked),
		"offer": not simulation.power_ups.offered.is_empty(),
		"power_up": not simulation.power_ups.taken.is_empty(),
	}
	for arena: Arena in simulation.waves.arenas:
		found["waves"] = found.get("waves", false) or arena.stage == Arena.Stage.SHUT
		found["warnings"] = found.get("warnings", false) or not arena.warnings.is_empty()
	for what: String in found:
		if found[what]:
			_held[what] = true


## The hash, and all that the snapshot holds, which is more than the hash does.
func _assert_same(restored: Simulation, original: Simulation, where: String) -> void:
	assert_str(StateHash.text(restored)).override_failure_message(where).is_equal(
		StateHash.text(original)
	)
	var same := Snapshot.take(restored) == Snapshot.take(original)
	assert_bool(same).override_failure_message("state differs: " + where).is_true()
