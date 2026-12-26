extends GdUnitTestSuite
## What changes a number of an actor: worn items and modifiers added during a run.


func test_additions_come_before_multiplications_whatever_the_order_of_the_list() -> void:
	var actor := _actor()

	actor.add_modifier(_multiply(Item.Stat.DAMAGE, 2.0))
	actor.add_modifier(_add(Item.Stat.DAMAGE, 3.0))

	assert_int(actor.damage(actor.attack)).is_equal(26)


func test_a_modifier_is_added_and_taken_during_a_run() -> void:
	var actor := _actor()
	var faster := _multiply(Item.Stat.SPEED, 1.5)

	actor.add_modifier(faster)
	assert_float(actor.speed()).is_equal_approx(6.0, 0.001)
	actor.take_modifier(faster)

	assert_float(actor.speed()).is_equal_approx(4.0, 0.001)


func test_every_number_takes_modifiers() -> void:
	var actor := _actor()

	actor.add_modifier(_add(Item.Stat.ATTACK_SPEED, 100.0))
	actor.add_modifier(_add(Item.Stat.REACH, 0.5))
	actor.add_modifier(_add(Item.Stat.ARMOR, 4.0))

	assert_int(actor.cooldown()).is_equal(15)
	assert_float(actor.reach(actor.attack)).is_equal_approx(1.5, 0.001)
	assert_int(actor.taken(10)).is_equal(6)


func test_a_health_modifier_changes_the_maximum_and_keeps_the_damage_taken() -> void:
	var actor := _actor()
	var tough := _add(Item.Stat.HEALTH, 50.0)
	actor.health.apply_damage(30)

	actor.add_modifier(tough)
	assert_int(actor.health.maximum).is_equal(150)
	assert_int(actor.health.current).is_equal(120)
	actor.take_modifier(tough)

	assert_int(actor.health.current).is_equal(70)


func test_taking_a_modifier_leaves_what_the_items_add() -> void:
	var actor := _actor()
	var sword := Item.new()
	sword.kind = Item.Kind.WEAPON
	sword.damage = 5
	var strong := _add(Item.Stat.DAMAGE, 1.0)
	actor.add_modifier(strong)
	actor.wear(sword)
	assert_int(actor.damage(actor.attack)).is_equal(16)

	actor.take_modifier(strong)

	assert_int(actor.damage(actor.attack)).is_equal(15)


func test_an_item_that_was_swapped_out_adds_nothing() -> void:
	var actor := _actor()
	var sword := Item.new()
	sword.damage = 5
	var stick := Item.new()
	stick.damage = 1

	actor.wear(sword)
	actor.wear(stick)

	assert_int(actor.damage(actor.attack)).is_equal(11)


func _actor() -> SimActor:
	var stats := ActorStats.new()
	stats.max_health = 100
	stats.speed = 4.0
	stats.attack = AttackStats.new()
	stats.attack.damage = 10
	stats.attack.reach = 1.0
	stats.attack.cooldown_ticks = 30
	return SimActor.new(1, stats, Vector2.ZERO)


func _add(stat: Item.Stat, amount: float) -> Modifier:
	return Modifier.new(stat, amount)


func _multiply(stat: Item.Stat, amount: float) -> Modifier:
	return Modifier.new(stat, amount, Modifier.Kind.MULTIPLY)
