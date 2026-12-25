extends GdUnitTestSuite
## Potions beyond the scenarios: the reasons to ignore a drink, the state hash, the data and the
## robot of the dungeons.

const DROPS: DropTable = preload("res://features/loot/enemy_drops.tres")
const POTION: Item = preload("res://features/potion/healing_potion.tres")
const HERO_STATS: ActorStats = preload("res://features/hero/hero.tres")


func test_the_enemies_can_drop_the_potion() -> void:
	var items := DROPS.entries.map(func(entry: DropEntry) -> Item: return entry.item)
	assert_array(items).contains([POTION])
	assert_int(POTION.heals).is_greater(0)
	assert_int(POTION.carry).is_greater(0)


func test_a_dropped_potion_draws_no_rarity() -> void:
	# A table of its own: a duplicate would share the entries of the shipped one.
	var table := DropTable.new()
	table.rarity = DROPS.rarity
	var entry := DropEntry.new()
	entry.item = POTION
	entry.weight = 1
	table.entries.append(entry)
	var rng := Rng.new(1)
	for draw in 100:
		assert_object(table.draw(rng)).is_same(POTION)


func test_a_drink_without_a_potion_or_with_full_health_is_ignored() -> void:
	var simulation := _with_hero()
	simulation.step([SimCommand.drink(1)])
	assert_str(simulation.ignored[0]["reason"]).is_equal(CommandRules.NO_POTION)
	Potions.take(simulation.actor(1), POTION)
	simulation.step([SimCommand.drink(1)])
	assert_str(simulation.ignored[0]["reason"]).is_equal(CommandRules.FULL_HEALTH)
	assert_int(simulation.actor(1).potions).is_equal(1)


func test_a_drink_keeps_the_order_of_the_hero() -> void:
	var simulation := _with_hero()
	var hero := simulation.actor(1)
	Potions.take(hero, POTION)
	hero.health.apply_damage(50)
	simulation.step([SimCommand.move(1, Vector2(5, 0))])
	simulation.step([SimCommand.drink(1)])
	assert_int(hero.order).is_equal(SimActor.Order.MOVE)
	assert_int(hero.health.current).is_equal(50 + POTION.heals)


func test_the_hash_has_the_number_carried_only_above_zero() -> void:
	var simulation := _with_hero()
	assert_str(StateHash.text(simulation)).not_contains("potions")
	Potions.take(simulation.actor(1), POTION)
	assert_str(StateHash.text(simulation)).contains("potions 1 1\n")


func test_a_drink_is_written_and_read_back() -> void:
	var data := CommandData.write(SimCommand.drink(1))
	assert_dict(data).is_equal({"actor": 1, "drink": true})
	var check := DataCheck.new()
	assert_int(CommandData.read(data, "command", check).kind).is_equal(SimCommand.Kind.DRINK)
	assert_array(Array(check.errors)).is_empty()


func test_a_potion_that_heals_nothing_or_is_worn_is_refused() -> void:
	var potion := {"name": "Water", "kind": "potion", "carry": 1}
	var check := DataCheck.new()
	LootData.read_drops({"nothing": 0, "items": [potion.merged({"weight": 1})]}, "drops", check)
	assert_array(Array(check.errors)).is_not_empty()
	check = DataCheck.new()
	LootData.read_worn([potion.merged({"heals": 5})], "wears", check)
	assert_array(Array(check.errors)).is_not_empty()


func test_the_robot_drinks_below_a_third_of_its_health() -> void:
	var simulation := _with_hero()
	var hero := simulation.actor(1)
	Potions.take(hero, POTION)
	hero.health.apply_damage(hero.health.maximum * 2 / 3)
	assert_array(_drinks(simulation)).is_empty()
	hero.health.apply_damage(2)
	assert_array(_drinks(simulation)).has_size(1)


func test_the_button_covers_neither_the_minimap_nor_the_dash_button() -> void:
	var button: Control = _scene("potion/potion_button").get_node("Drink")
	var map: Control = _scene("minimap/minimap").get_node("Box")
	# Both hang from the bottom right corner.
	assert_float(button.offset_bottom).is_less(map.offset_top)
	var dash: Control = _scene("dash/dash").get_node("Layer/Button")
	assert_float(button.offset_bottom).is_less(dash.offset_top)


func _scene(named: String) -> Node:
	return auto_free(load("res://features/%s.tscn" % named).instantiate())


func _drinks(simulation: Simulation) -> Array:
	var drinks := func(command: SimCommand) -> bool: return command.kind == SimCommand.Kind.DRINK
	return DungeonRobot.commands(simulation).filter(drinks)


func _with_hero() -> Simulation:
	var simulation := Simulation.new(1, Rect2(-10, -10, 20, 20))
	simulation.add_actor(HERO_STATS, Vector2.ZERO)
	return simulation
