extends GdUnitTestSuite
## What an enemy does comes from the list of abilities in its data.


func test_an_ability_of_one_class_and_one_resource_decides_what_an_enemy_does() -> void:
	var simulation := Simulation.new(1, Rect2(-20, -20, 40, 40))
	var hero := simulation.add_actor(_stats(), Vector2.ZERO)
	var coward := _stats()
	coward.abilities = [load("res://tests/abilities/flee.tres")]
	var enemy := simulation.add_actor(coward, Vector2(3, 0))
	simulation.hunt(enemy, hero)

	simulation.step()

	assert_float(simulation.actor(enemy).position.x).is_greater(3.0)


func test_without_abilities_an_enemy_goes_for_its_prey() -> void:
	var simulation := Simulation.new(1, Rect2(-20, -20, 40, 40))
	var hero := simulation.add_actor(_stats(), Vector2.ZERO)
	var enemy := simulation.add_actor(_stats(), Vector2(3, 0))
	simulation.hunt(enemy, hero)

	simulation.step()

	assert_float(simulation.actor(enemy).position.x).is_less(3.0)


func test_volley_and_heal_are_abilities_of_the_list() -> void:
	var stats := _stats()
	var volley := AttackStats.new()

	stats.volley = volley
	stats.heal = AttackStats.new()

	assert_int(stats.abilities.size()).is_equal(2)
	assert_object(stats.volley).is_same(volley)

	stats.volley = null

	assert_int(stats.abilities.size()).is_equal(1)
	assert_object(stats.volley).is_null()


func test_setting_an_ability_of_a_copy_leaves_the_original() -> void:
	var original := _stats()
	original.volley = AttackStats.new()
	var copy: ActorStats = original.duplicate()

	copy.volley = null

	assert_object(original.volley).is_not_null()


func test_a_deeper_floor_scales_an_ability_and_keeps_its_class() -> void:
	var own := load("res://tests/abilities/aimed_volley_ability.gd")
	var volley: VolleyAbility = own.new()
	volley.attack = AttackStats.new()
	volley.attack.damage = 10
	var stats := _stats()
	stats.abilities = [volley]

	var deeper := FloorRules.scaled(stats, 100, 200)

	assert_object(deeper.abilities[0].get_script()).is_same(own)
	assert_int(deeper.volley.damage).is_equal(20)
	assert_int(stats.volley.damage).is_equal(10)


func _stats() -> ActorStats:
	var stats := ActorStats.new()
	stats.speed = 3.0
	stats.max_health = 10
	stats.detection = 10.0
	stats.attack = AttackStats.new()
	stats.attack.damage = 1
	stats.attack.reach = 1.0
	return stats
