extends GdUnitTestSuite

const RULES: DungeonRules = preload("res://features/dungeon/dungeon.tres")


func test_a_variant_changes_one_number_of_one_kind_and_not_the_data() -> void:
	var health := RULES.enemy.max_health
	var damage := RULES.enemy.attack.damage

	var changed := BalanceTable.changed(RULES, 0, "damage", 1.25)

	assert_int(changed.enemy.attack.damage).is_equal(roundi(damage * 1.25))
	assert_int(changed.enemy.max_health).is_equal(health)
	assert_int(RULES.enemy.attack.damage).is_equal(damage)


func test_there_is_a_variant_for_each_number_of_each_kind() -> void:
	var rows := BalanceTable.variants(RULES)

	# As it is, then health and damage of each kind, down and up. A new enemy adds four rows.
	var others := RULES.more_enemies.size()
	assert_int(rows.size()).is_equal(1 + 4 * (1 + others + 1))
	assert_str(rows[1]["name"]).is_equal("enemy health -25%")
	assert_str(rows[1 + 4 * (1 + others)]["name"]).is_equal("healer health -25%")
