extends GdUnitTestSuite

## Every file in this folder is a rule of the game (docs/scenarios.md).
const FOLDER := "res://tests/scenarios"


func test_every_scenario_passes() -> void:
	var failures := "\n".join(ScenarioRunner.run_folder(FOLDER))

	assert_str(failures).override_failure_message(failures).is_empty()
