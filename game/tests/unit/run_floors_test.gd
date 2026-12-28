extends GdUnitTestSuite
## The floors of a run: how each differs is data, and all come from the seed of the run.

const RULES: DungeonRules = preload("res://features/dungeon/dungeon.tres")
const FLOORS: RunFloors = preload("res://features/dungeon/floors.tres")


func test_there_are_three_floors_and_only_the_last_has_a_boss() -> void:
	assert_int(FLOORS.count()).is_equal(3)
	assert_object(FLOORS.rules(RULES, 1).boss).is_null()
	assert_object(FLOORS.rules(RULES, 2).boss).is_null()
	assert_object(FLOORS.rules(RULES, 3).boss).is_not_null()


func test_each_floor_has_numbers_that_a_dungeon_can_be_made_of() -> void:
	for floor_number in range(1, 4):
		assert_str(FLOORS.rules(RULES, floor_number).problem()).is_empty()


func test_each_floor_is_harder_than_the_one_before() -> void:
	for floor_number in range(2, 4):
		var before := FLOORS.floors[floor_number - 2]
		var here := FLOORS.floors[floor_number - 1]
		assert_int(here.health_percent).is_greater(before.health_percent)
		assert_int(here.damage_percent).is_greater(before.damage_percent)
		assert_int(here.mix.most()).is_greater_equal(before.mix.most())


## A hero at full health always survives the first mistake, also the one with the least health.
func test_no_blow_takes_more_than_four_fifths_of_a_hero() -> void:
	var least := INF
	for each: HeroClass in HeroClasses.playable():
		least = minf(least, each.armed_stats().max_health)
	for floor_number in range(1, 4):
		var rules := FLOORS.rules(RULES, floor_number)
		var kinds: Array[ActorStats] = [rules.enemy, rules.healer, rules.boss, rules.mix.crowd]
		kinds.append(rules.elite)
		kinds.append_array(rules.more_enemies)
		for each: ActorStats in kinds:
			var hardest := 0 if each == null else each.attack.damage
			assert_float(hardest / least).is_less_equal(0.8)


func test_health_and_damage_are_scaled_on_a_copy_that_keeps_its_kind() -> void:
	var weak := FloorRules.scaled(RULES.enemy, 50, 50)

	assert_int(weak.max_health).is_equal(roundi(RULES.enemy.max_health / 2.0))
	assert_int(weak.attack.damage).is_equal(roundi(RULES.enemy.attack.damage / 2.0))
	assert_int(RULES.enemy.max_health).is_greater(weak.max_health)
	assert_str(RunTally.kind_of(SimActor.new(2, weak, Vector2.ZERO))).is_equal("enemy")


func test_the_same_seed_gives_the_same_floors_and_each_floor_differs() -> void:
	var texts := PackedStringArray()
	for floor_number in range(1, 4):
		texts.append(FLOORS.dungeon(RULES, 7, floor_number).text())
		assert_str(FLOORS.dungeon(RULES, 7, floor_number).text()).is_equal(texts[-1])

	assert_str(texts[0]).is_not_equal(texts[1])
	assert_str(texts[1]).is_not_equal(texts[2])
	assert_str(FLOORS.dungeon(RULES, 8, 1).text()).is_not_equal(texts[0])


func test_the_floors_of_many_seeds_have_no_faults() -> void:
	for seed_value in range(1, 51):
		for floor_number in range(1, 4):
			var rules := FLOORS.rules(RULES, floor_number)
			var dungeon := FLOORS.dungeon(RULES, seed_value, floor_number)
			assert_array(DungeonFaults.of(rules, dungeon)).is_empty()
