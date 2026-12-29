extends GdUnitTestSuite
## The events that the seed draws for a run, and the bell.

const BELL: RunEvent = preload("res://features/events/bell.tres")
const DECK: RunEventDeck = DungeonDescent.EVENTS


func test_the_same_seed_draws_the_same_events() -> void:
	var deck := _six()

	for seed_value in 50:
		assert_str(_told(deck, seed_value)).is_equal(_told(deck, seed_value))


func test_a_thousand_seeds_draw_two_or_three_of_six_events() -> void:
	var deck := _six()
	var drawn: Dictionary[String, int] = {}
	var sizes: Dictionary[int, int] = {}

	for seed_value in 1000:
		var plan := deck.draw(seed_value, 3)
		sizes[plan.size()] = sizes.get(plan.size(), 0) + 1
		for event: RunEvent in plan:
			drawn[event.id] = drawn.get(event.id, 0) + 1
			assert_array(event.floors).contains([plan[event]])

	print("events per run %s, runs with each event %s" % [sizes, drawn])
	assert_array(sizes.keys()).contains_exactly_in_any_order([2, 3])
	assert_int(drawn.size()).is_equal(6)


func test_a_floor_that_the_run_does_not_have_gets_no_event() -> void:
	assert_dict(DECK.draw(1, 1)).is_empty()


func test_the_draw_leaves_the_dungeon_of_a_seed_as_it_was() -> void:
	var plain := Descent.new(7, DungeonDescent.RULES, DungeonDescent.FLOORS)
	var with_events := _descent(7)

	assert_str(with_events.dungeon().text()).is_equal(plain.dungeon().text())


func test_the_bell_waits_in_a_room_that_is_not_the_first() -> void:
	for seed_value in 20:
		var world: World = auto_free(World.new())
		var descent := _descent(seed_value)
		var dungeon := descent.dungeon()
		_enter(world, descent, dungeon)
		var state := _state_of_the_bell(world, descent, seed_value)

		assert_array(state.rooms).has_size(1)
		assert_bool(state.rooms[0] != Rect2(dungeon.rooms[0])).is_true()


func test_two_events_of_a_floor_wait_in_two_rooms() -> void:
	var deck := _six()
	deck.draw_min = 6
	deck.draw_max = 6
	for event: RunEvent in deck.events:
		event.floors = [1]
	var world: World = auto_free(World.new())
	var descent := _descent(3)
	descent.deck = deck
	_enter(world, descent, descent.dungeon())

	var rooms := world.simulation.run_events.rooms
	for index in rooms.size():
		assert_int(rooms.count(rooms[index])).is_equal(1)
	assert_array(rooms).is_not_empty()


func test_the_floor_below_the_bell_has_a_third_more_enemies_and_half_more_gold() -> void:
	var quiet := _second_floor(false)
	var rung := _second_floor(true)
	var enemies := quiet.actors().size() - 1

	assert_int(rung.actors().size() - 1).is_between(
		enemies + enemies / 3 - 2, enemies + enemies / 3 + 1
	)
	assert_int(rung.gold.more_percent).is_equal(50)
	assert_int(quiet.gold.more_percent).is_equal(0)


func test_the_address_can_force_an_event() -> void:
	var descent := DungeonDescent.new(1, null, "?event=bell")

	assert_str(descent.rules.forced).is_equal("bell")
	assert_array(descent.rules.plan().keys()).contains_exactly([BELL])


func test_a_forced_event_that_does_not_exist_changes_nothing() -> void:
	var forced := _descent(1)
	forced.forced = "nothing"

	assert_dict(forced.plan()).is_equal(_descent(1).plan())


func test_a_waiting_event_is_in_the_hash_the_recording_and_the_snapshot() -> void:
	var world: World = auto_free(World.new())
	var descent := _descent(1)
	descent.forced = "bell"
	_enter(world, descent, descent.dungeon())
	var run := world.simulation
	var data := Recording.of_start(run)
	data["ticks"] = 0
	var check := DataCheck.new()

	var replayed := Recording.replay(data, check)

	assert_array(Array(check.errors)).is_empty()
	assert_str(StateHash.text(run)).contains("waits bell")
	assert_str(StateHash.of(replayed)).is_equal(StateHash.of(run))
	assert_str(StateHash.of(Snapshot.restore(Snapshot.take(run)))).is_equal(StateHash.of(run))


func _six() -> RunEventDeck:
	var deck := RunEventDeck.new()
	deck.draw_min = 2
	deck.draw_max = 3
	for number in 6:
		var event := RunEvent.new()
		event.id = "event_%d" % number
		event.floors = [1, 2]
		deck.events.append(event)
	return deck


func _told(deck: RunEventDeck, seed_value: int) -> String:
	var plan := deck.draw(seed_value, 3)
	return str(plan.keys().map(func(e: RunEvent) -> String: return "%s %d" % [e.id, plan[e]]))


func _descent(seed_value: int) -> Descent:
	var descent := Descent.new(seed_value, DungeonDescent.RULES, DungeonDescent.FLOORS)
	descent.deck = DECK
	return descent


## Returns the id of the hero.
func _enter(world: World, descent: Descent, dungeon: Dungeon) -> int:
	var rules := descent.rules()
	var id := DungeonRun.start(world, dungeon, rules, 1)
	descent.enter(world.simulation, id, [])
	return id


## The bell may wait on the second floor: goes down to it.
func _state_of_the_bell(world: World, descent: Descent, seed_value: int) -> RunEventState:
	if descent.plan()[BELL] == 2:
		descent.go_down(world.simulation, Outcome.HERO)
		_enter(world, descent, descent.dungeon())
	(
		assert_array(world.simulation.run_events.waiting)
		. override_failure_message("seed %d" % seed_value)
		. contains_exactly([BELL])
	)
	return world.simulation.run_events


func _second_floor(rung: bool) -> Simulation:
	var world: World = auto_free(World.new())
	var descent := Descent.new(5, DungeonDescent.RULES, DungeonDescent.FLOORS)
	descent.gold = GoldData.TABLE
	_enter(world, descent, descent.dungeon())
	if rung:
		world.simulation.run_events.rang.append(BELL)
	descent.go_down(world.simulation, Outcome.HERO)
	_enter(world, descent, descent.dungeon())
	return world.simulation
