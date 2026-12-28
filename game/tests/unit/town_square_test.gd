extends GdUnitTestSuite
## The square of the town: who stands in it, how the door is reached and who is near.


func test_the_hero_stands_alone_in_the_square_with_what_it_wears() -> void:
	var coat: Item = load("res://features/loot/padded_coat.tres")
	var simulation := TownSquare.make(auto_free(World.new()), HeroClasses.named("mage"), [coat])

	assert_int(simulation.actors().size()).is_equal(1)
	var hero := simulation.actor(Outcome.HERO)
	assert_object(hero.worn.get(Item.Kind.ARMOR)).is_same(coat)
	assert_str(simulation.hero_class).is_equal("mage")
	assert_bool(simulation.floor_map.is_floor(hero.position)).is_true()


func test_the_hero_has_no_skill_and_no_blow_in_the_square() -> void:
	for id: String in ["warrior", "archer", "mage"]:
		var simulation := TownSquare.make(auto_free(World.new()), HeroClasses.named(id), [])
		var stats := simulation.actor(Outcome.HERO).stats

		assert_array(stats.skills).is_empty()
		assert_object(stats.heavy).is_null()
		assert_object(stats.blow).is_null()
		assert_object(stats.quick).is_null()


func test_the_door_is_less_than_five_seconds_away() -> void:
	var world: World = auto_free(World.new())
	var simulation := TownSquare.make(world, HeroClasses.named("warrior"), [])
	world.send(SimCommand.move(Outcome.HERO, TownSquare.DOOR))
	var ticks := 0

	while not TownSquare.is_at_door(simulation.actor(Outcome.HERO).position) and ticks < 300:
		world.step()
		ticks += 1

	assert_int(ticks).is_less(300)


func test_the_hero_does_not_begin_at_the_door_or_at_a_villager() -> void:
	assert_bool(TownSquare.is_at_door(TownSquare.START)).is_false()
	assert_int(TownSquare.villager_near(TownSquare.START)).is_equal(-1)


func test_each_villager_is_near_only_from_close_by() -> void:
	for index in TownSquare.VILLAGERS.size():
		var at := TownSquare.VILLAGERS[index]

		assert_int(TownSquare.villager_near(at + Vector2(1, 0))).is_equal(index)
	assert_int(TownSquare.villager_near(TownSquare.DOOR)).is_equal(-1)
