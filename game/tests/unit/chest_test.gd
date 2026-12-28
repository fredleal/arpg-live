extends GdUnitTestSuite
## Chests of generated dungeons, in recordings, on the screen and on the small map.

const RULES: DungeonRules = preload("res://features/dungeon/dungeon.tres")
const CHEST_SCENE := "res://tests/scenes/chest.tscn"


func test_some_dungeons_have_chests_and_the_same_seed_places_the_same_ones() -> void:
	var with_chests := 0
	for seed_value in range(1, 101):
		var chests := DungeonGenerator.generate(RULES, seed_value).chests
		assert_dict(DungeonGenerator.generate(RULES, seed_value).chests).is_equal(chests)
		with_chests += int(not chests.is_empty())

	assert_int(with_chests).is_between(20, 99)


func test_a_chest_on_the_way_to_the_exit_is_a_fault() -> void:
	var dungeon := DungeonGenerator.generate(RULES, 1)
	dungeon.chests[0] = dungeon.start

	assert_array(DungeonFaults.of(RULES, dungeon)).contains(["a chest is on the way to the exit"])


func test_chest_drops_are_never_nothing_and_better_than_enemy_drops() -> void:
	var enemy_drops: DropTable = load("res://features/loot/enemy_drops.tres")

	assert_int(RULES.chest_drops.nothing).is_equal(0)
	for better: DropEntry in RULES.chest_drops.entries:
		for worse: DropEntry in enemy_drops.entries.filter(
			func(each: DropEntry) -> bool: return each.item.kind == better.item.kind
		):
			var verdict := ItemText.verdict(better.item, worse.item)
			assert_int(verdict).is_equal(ItemText.Verdict.BETTER)


func test_a_recording_keeps_the_chests() -> void:
	var path := "res://tests/recordings/chest_open.json"
	var data := Recording.load_file(path)
	var check := DataCheck.new()
	var written := Recording.of_start(Recording.read(data, check).simulation)

	assert_array(check.errors).is_empty()
	assert_array(written["chests"][0]["guards"]).is_equal([2])
	var replayed := Recording.replay(data, DataCheck.new())
	assert_bool(replayed.chests[0].opened).is_true()
	assert_array(replayed.actor(1).worn_items()).has_size(1)


func test_an_opened_chest_and_an_unknown_one_are_ignored() -> void:
	var simulation := Recording.replay(
		Recording.load_file("res://tests/recordings/chest_open.json"), DataCheck.new()
	)

	var open := CommandRules.why_ignored(simulation, SimCommand.open(1, 1))
	var unknown := CommandRules.why_ignored(simulation, SimCommand.open(1, 2))

	assert_str(open).is_equal(CommandRules.OPEN_CHEST)
	assert_str(unknown).is_equal(CommandRules.UNKNOWN_CHEST)


func test_a_shut_chest_says_why_and_the_map_shows_it() -> void:
	var runner := scene_runner(CHEST_SCENE)
	await runner.simulate_frames(3)

	var view: ChestView = runner.scene().get_node("ChestView")
	var marker: ChestMarker = view.get_child(0)
	var map: Minimap = runner.scene().get_node("Minimap")

	assert_str(marker.text()).starts_with("Shut: enemies left")
	assert_int(map.chests_shown()).is_greater_equal(1)


func test_the_attack_button_opens_a_free_chest_in_reach() -> void:
	var runner := scene_runner(CHEST_SCENE)
	await runner.simulate_frames(3)
	var world: World = runner.scene().get_node("World")
	var chest: Chest = world.simulation.chests[0]
	for id: int in chest.guards:
		world.simulation.actor(id).health.apply_damage(1000)
	var action: ActionMove = runner.scene().get_node("ActionMove")

	action.strike(&"key")
	world.step()
	world.step()

	assert_bool(chest.opened).is_true()
