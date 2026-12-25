extends GdUnitTestSuite
## `RunTally` counts a run from the events of the simulation.

const HERO: ActorStats = preload("res://features/hero/hero.tres")
const ENEMY: ActorStats = preload("res://features/enemy/enemy.tres")
const COAT: Item = preload("res://features/loot/padded_coat.tres")


func test_it_counts_hits_kills_by_kind_and_the_killer() -> void:
	var simulation := _simulation()
	var tally := RunTally.new(1)
	simulation.events = [
		SimEvent.new(SimEvent.Kind.HIT, 1, 2, 30),
		SimEvent.new(SimEvent.Kind.DEATH, 2),
		SimEvent.new(SimEvent.Kind.HIT, 3, 1, 5),
		SimEvent.new(SimEvent.Kind.FIND, 1, 1),
	]

	tally.add_tick(simulation)

	assert_int(tally.dealt).is_equal(30)
	assert_int(tally.taken).is_equal(5)
	assert_dict(tally.defeated).is_equal({"enemy": 1})
	assert_int(tally.found).is_equal(1)
	assert_str(tally.killer).is_empty()


func test_it_names_the_killer_and_stops_at_the_end_of_the_run() -> void:
	var simulation := _simulation()
	var tally := RunTally.new(1)
	simulation.tick_count = 90
	simulation.actor(1).health.apply_damage(100000)
	simulation.events = [
		SimEvent.new(SimEvent.Kind.HIT, 3, 1, 5),
		SimEvent.new(SimEvent.Kind.DEATH, 1),
	]
	tally.add_tick(simulation)
	simulation.tick_count = 91

	tally.add_tick(simulation)

	assert_str(tally.killer).is_equal("enemy")
	assert_int(tally.ticks).is_equal(90)
	assert_int(tally.taken).is_equal(5)
	assert_dict(tally.defeated).is_empty()


func test_an_item_counts_when_first_worn_and_not_when_taken_back() -> void:
	var simulation := _simulation()
	var tally := RunTally.new(1)
	var hero := simulation.actor(1)
	Loot.lay(simulation, COAT, hero.position)
	Loot.pick_up(simulation)
	tally.add_tick(simulation)
	var other: Item = COAT.duplicate()
	other.title = "Other coat"
	Loot.lay(simulation, other, hero.position)

	for wanted in [2, 3]:
		simulation.step([SimCommand.take(1, wanted)])
		tally.add_tick(simulation)

	assert_str(hero.worn[Item.Kind.ARMOR].title).is_equal("Padded coat")
	assert_int(tally.found).is_equal(2)


func _simulation() -> Simulation:
	var simulation := Simulation.new(1, Rect2(0, 0, 20, 20))
	simulation.add_actor(HERO, Vector2(2, 2))
	simulation.add_actor(ENEMY, Vector2(10, 10))
	simulation.add_actor(ENEMY, Vector2(15, 15))
	return simulation


## As in an opened situation, whose actors are read from data.
func test_an_actor_without_a_file_has_a_general_name() -> void:
	var actor := SimActor.new(1, ENEMY.duplicate(), Vector2.ZERO)

	assert_str(RunTally.kind_of(actor)).is_equal("unknown")
