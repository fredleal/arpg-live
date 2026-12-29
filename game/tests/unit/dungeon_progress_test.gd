extends GdUnitTestSuite
## What goes on from one dungeon to the next, and when it is saved.

const SWORD: Item = preload("res://features/loot/rusty_sword.tres")

var _path: String


func before_test() -> void:
	_path = create_temp_dir("dungeon_progress").path_join("player.json")
	DirAccess.remove_absolute(_path)


func test_the_first_visit_starts_at_the_default_dungeon() -> void:
	var progress := DungeonProgress.open("", _path)

	assert_int(progress.seed_value).is_equal(DungeonRun.DEFAULT_SEED)
	assert_array(progress.worn).is_empty()


func test_the_first_dungeon_is_the_one_asked_for_until_something_is_kept() -> void:
	assert_int(DungeonProgress.open("", _path, 7).seed_value).is_equal(7)
	DungeonProgress.open("", _path, 7).skip()

	assert_int(DungeonProgress.open("", _path, 7).seed_value).is_equal(8)


func test_going_back_to_a_dungeon_is_there_after_a_reload() -> void:
	var progress := DungeonProgress.open("", _path, 7)
	progress.skip()

	progress.go_back(7)

	assert_int(progress.seed_value).is_equal(7)
	assert_int(DungeonProgress.open("", _path).seed_value).is_equal(7)


func test_every_class_begins_in_a_dungeon_of_its_own() -> void:
	var seeds := {}
	for hero_class: HeroClass in HeroClasses.playable():
		seeds[hero_class.first_seed] = true

	assert_int(seeds.size()).is_equal(HeroClasses.playable().size())


func test_a_win_is_there_after_a_reload() -> void:
	DungeonProgress.open("", _path).win(_hero_with_sword())

	var reloaded := DungeonProgress.open("?scene=dungeon_game", _path)

	assert_int(reloaded.seed_value).is_equal(2)
	assert_str(reloaded.worn[0].title).is_equal(SWORD.title)
	assert_int(PlayerSave.load_file(_path).dungeons_won).is_equal(1)


func test_a_new_hero_is_dressed_with_the_kept_items_at_full_health() -> void:
	var world: World = auto_free(World.new())
	var coat: Item = load("res://features/loot/padded_coat.tres")

	var hero_id := DungeonDescent.new(1).enter(world, [coat])

	var hero := world.simulation.actor(hero_id)
	assert_int(hero.health.current).is_equal(hero.health.maximum)
	assert_int(hero.health.maximum).is_greater(DungeonRun.HERO_STATS.max_health)


func test_a_seed_in_the_address_neither_reads_nor_writes_the_saved_progress() -> void:
	DungeonProgress.open("", _path).win(_hero_with_sword())
	var saved := FileAccess.get_file_as_string(_path)

	var progress := DungeonProgress.open("?seed=9", _path)
	assert_int(progress.seed_value).is_equal(9)
	assert_array(progress.worn).is_empty()
	progress.win(_hero_with_sword())

	assert_int(progress.seed_value).is_equal(10)
	assert_str(FileAccess.get_file_as_string(_path)).is_equal(saved)


func _hero_with_sword() -> SimActor:
	var hero := SimActor.new(1, DungeonRun.HERO_STATS, Vector2.ZERO)
	hero.wear(SWORD)
	return hero
