extends GdUnitTestSuite
## Rooms mix a crowd with a few threats, and after such a room comes a rest (#347).

const RULES: DungeonRules = preload("res://features/dungeon/dungeon.tres")
const FLOORS: RunFloors = preload("res://features/dungeon/floors.tres")
const SEEDS := 40


## The rooms that the mix rules, nearest to the start first.
func _walk(rules: DungeonRules, dungeon: Dungeon) -> Array[int]:
	return RoomPlan.walk(dungeon, dungeon.exit_room if rules.boss else -1)


func _weak(dungeon: Dungeon, room: int) -> int:
	return dungeon.enemies[room].size() - dungeon.threats.get(room, 0)


func test_the_first_room_of_the_first_floor_has_only_three_weak_enemies() -> void:
	var rules := FLOORS.rules(RULES, 1)
	for seed_value in range(1, SEEDS + 1):
		var dungeon := DungeonGenerator.generate(rules, seed_value)
		var first := _walk(rules, dungeon)[0]

		assert_int(dungeon.enemies[first].size()).is_equal(3)
		assert_int(dungeon.threats.get(first, 0)).is_equal(0)


func test_common_rooms_have_a_crowd_and_threats_and_rests_follow_them() -> void:
	for floor_number in range(1, FLOORS.count() + 1):
		var rules := FLOORS.rules(RULES, floor_number)
		var walk_from := 1 if rules.mix.opening > 0 else 0
		for seed_value in range(1, SEEDS + 1):
			var dungeon := DungeonGenerator.generate(rules, seed_value)
			var walk := _walk(rules, dungeon)
			for step in range(walk_from, walk.size()):
				var room := walk[step]
				var threats: int = dungeon.threats.get(room, 0)
				if (step - walk_from) % 2 == 0:
					assert_int(_weak(dungeon, room)).is_between(6, 10)
					assert_int(threats).is_between(1, 2)
				else:
					assert_int(threats).is_equal(0)
					assert_int(_weak(dungeon, room)).is_between(0, rules.mix.rest_max)


func test_a_room_is_filled_with_the_weak_kind_first_and_then_the_threats() -> void:
	var rules := FLOORS.rules(RULES, 3)
	var dungeon := DungeonGenerator.generate(rules, 1)
	var room := _walk(rules, dungeon)[0]
	var weak := _weak(dungeon, room)

	for place in dungeon.enemies[room].size():
		var kind := rules.kind_in(dungeon, room, place)
		assert_bool(kind == rules.mix.crowd).is_equal(place < weak)


func test_a_threat_is_never_a_lone_healer() -> void:
	var rules := FLOORS.rules(RULES, 3)
	for seed_value in range(1, SEEDS + 1):
		var dungeon := DungeonGenerator.generate(rules, seed_value)
		for room: int in dungeon.threats:
			var healers := 0
			for place in dungeon.enemies[room].size():
				healers += int(rules.kind_in(dungeon, room, place) == rules.healer)
			assert_int(healers).is_less(maxi(dungeon.threats[room], 1))


func test_a_weak_enemy_falls_to_one_or_two_hits_of_the_warrior() -> void:
	var hit := HeroClasses.named(HeroClasses.WARRIOR).armed_stats().attack.damage
	for floor_number in range(1, FLOORS.count() + 1):
		var weak := FLOORS.rules(RULES, floor_number).mix.crowd

		assert_int(weak.max_health).is_less_equal(2 * hit)
		assert_bool(CloseTurns.is_close(weak.attack)).is_true()


func test_each_class_has_its_own_weapons_in_the_drops_of_the_crowd() -> void:
	var rules := FLOORS.rules(RULES, 1)
	var weapons := ClassLoot.of(HeroClasses.WARRIOR)

	var changed := weapons.applied_to(rules)

	assert_object(changed.mix.crowd).is_not_same(rules.mix.crowd)
	assert_str(RunTally.kind_of(SimActor.new(2, changed.mix.crowd, Vector2.ZERO))).is_equal("runt")
