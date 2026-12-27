extends GdUnitTestSuite
## The rules of going down the floors of a run, which the game and the robots share.

const RULES: DungeonRules = preload("res://features/dungeon/dungeon.tres")
const FLOORS: RunFloors = preload("res://features/dungeon/floors.tres")
const POTION: Item = preload("res://features/potion/healing_potion.tres")
const ROOM := Rect2(0, 0, 8, 8)


func test_each_floor_draws_its_own_loot() -> void:
	var draws := PackedStringArray()
	for floor_number in range(1, 4):
		draws.append(_draws(_floor(floor_number).rng))

	assert_str(draws[0]).is_equal(_draws(Rng.new(7)))
	assert_str(draws[1]).is_not_equal(draws[0])
	assert_str(draws[2]).is_not_equal(draws[0])
	assert_str(draws[2]).is_not_equal(draws[1])


func test_a_recording_of_a_lower_floor_keeps_its_loot() -> void:
	var played := _floor(2)
	var data := Recording.of_start(played)
	data["ticks"] = 0

	var check := DataCheck.new()
	var replayed := Recording.replay(data, check)

	assert_array(check.errors).is_empty()
	assert_int(replayed.seed_value).is_equal(7)
	assert_str(_draws(replayed.rng)).is_equal(_draws(played.rng))
	assert_bool(Recording.of_start(_floor(1)).has("loot_seed")).is_false()


func test_a_copied_situation_of_a_lower_floor_keeps_its_loot() -> void:
	var played := _floor(3)
	var recording := Recording.of_start(played)
	recording["ticks"] = 0
	var text := Situation.write(recording, played, {})

	var read := Situation.read(text, DataCheck.new())

	assert_that(int(read["recording"]["loot_seed"])).is_equal(recording["loot_seed"])


func test_only_a_won_floor_with_one_below_leads_down() -> void:
	var descent := Descent.new(7, RULES, FLOORS)
	var won := Simulation.new(7, ROOM)
	won.add_actor(DungeonRun.HERO_STATS, Vector2(1, 1))

	assert_bool(descent.leads_down(won, 1)).is_true()
	descent.floor_number = 3
	assert_bool(descent.leads_down(won, 1)).is_false()


func test_going_down_takes_the_next_floor_and_what_the_hero_wears() -> void:
	var descent := Descent.new(7, RULES, FLOORS)
	var simulation := Simulation.new(7, ROOM)
	var hero_id := simulation.add_actor(DungeonRun.HERO_STATS, Vector2(1, 1))
	var coat: Item = load("res://features/loot/padded_coat.tres")
	descent.enter(simulation, hero_id, [coat])

	var worn := descent.go_down(simulation, hero_id)

	assert_int(descent.floor_number).is_equal(2)
	assert_array(worn).contains_exactly([coat])


func test_going_down_takes_the_potions_the_hero_carries() -> void:
	var descent := Descent.new(7, RULES, FLOORS)
	var simulation := Simulation.new(7, ROOM)
	var hero_id := simulation.add_actor(DungeonRun.HERO_STATS, Vector2(1, 1))
	Potions.take(simulation.actor(hero_id), POTION)
	Potions.take(simulation.actor(hero_id), POTION)
	var below := Simulation.new(7, ROOM)
	below.add_actor(DungeonRun.HERO_STATS, Vector2(1, 1))

	descent.enter(below, hero_id, descent.go_down(simulation, hero_id))

	assert_int(below.actor(hero_id).potions).is_equal(2)
	assert_object(below.actor(hero_id).potion).is_same(POTION)


func test_a_recording_of_a_lower_floor_keeps_its_potions() -> void:
	var played := _floor(2)
	Potions.take(played.actor(1), POTION)
	Potions.take(played.actor(1), POTION)
	played.actor(1).health.apply_damage(50)
	var data := Recording.of_start(played)
	data["ticks"] = 0

	var check := DataCheck.new()
	var replayed := Recording.replay(data, check)

	assert_array(check.errors).is_empty()
	assert_int(replayed.actor(1).potions).is_equal(2)
	assert_int(replayed.actor(1).potion.heals).is_equal(POTION.heals)


func test_a_run_cannot_start_with_more_potions_than_can_be_carried() -> void:
	var played := _floor(2)
	Potions.take(played.actor(1), POTION)
	var data := Recording.of_start(played)
	data["ticks"] = 0
	var carried: Array = data["actors"][0]["carries"]
	for index in POTION.carry:
		carried.append(carried[0])

	var check := DataCheck.new()
	Recording.replay(data, check)

	assert_array(check.errors).is_not_empty()


func test_without_floors_there_is_one_dungeon_of_the_shared_rules() -> void:
	var descent := Descent.new(7, RULES, null)

	assert_bool(descent.is_last()).is_true()
	assert_object(descent.rules()).is_same(RULES)
	assert_str(descent.dungeon().text()).is_equal(DungeonGenerator.generate(RULES, 7).text())


func _floor(floor_number: int) -> Simulation:
	var descent := Descent.new(7, RULES, FLOORS)
	descent.floor_number = floor_number
	var simulation := Simulation.new(7, ROOM)
	var hero_id := simulation.add_actor(DungeonRun.HERO_STATS, Vector2(1, 1))
	descent.enter(simulation, hero_id, [])
	return simulation


## Draws from a copy of where `rng` is now: call it once for each.
func _draws(rng: Rng) -> String:
	var values := PackedStringArray()
	for index in 8:
		values.append(str(rng.range_int(0, 1000)))
	return " ".join(values)
