extends GdUnitTestSuite
## Each floor has one elite to find (#391).

const RULES: DungeonRules = preload("res://features/dungeon/dungeon.tres")
const FLOORS: RunFloors = preload("res://features/dungeon/floors.tres")
const SEEDS := 40


func _elites(rules: DungeonRules, dungeon: Dungeon) -> Array[ActorStats]:
	var found: Array[ActorStats] = []
	for room in dungeon.enemies.size():
		if rules.boss != null and room == dungeon.exit_room:
			continue
		for place in dungeon.enemies[room].size():
			var kind := rules.kind_in(dungeon, room, place)
			if kind.mark != null:
				found.append(kind)
	return found


func test_every_floor_has_exactly_one_elite_of_its_own() -> void:
	var titles: Array[String] = []
	for floor_number in range(1, FLOORS.count() + 1):
		var rules := FLOORS.rules(RULES, floor_number)
		for seed_value in range(1, SEEDS + 1):
			var dungeon := DungeonGenerator.generate(rules, seed_value)
			assert_int(_elites(rules, dungeon).size()).is_equal(1)
		titles.append(rules.elite.mark.title)

	assert_array(titles).contains_exactly(["FOE_GNAWER", "FOE_REDHORN", "FOE_GRAVEMAW"])


func test_the_seed_chooses_the_room_of_the_elite() -> void:
	var rules := FLOORS.rules(RULES, 2)
	var rooms: Dictionary[int, bool] = {}
	for seed_value in range(1, SEEDS + 1):
		var dungeon := DungeonGenerator.generate(rules, seed_value)
		var again := DungeonGenerator.generate(rules, seed_value)
		assert_int(again.elite_room).is_equal(dungeon.elite_room)
		assert_bool(dungeon.threats.has(dungeon.elite_room)).is_true()
		rooms[dungeon.elite_room] = true

	assert_int(rooms.size()).is_greater(1)


func test_an_elite_has_more_health_than_every_other_kind_but_the_boss() -> void:
	for floor_number in range(1, FLOORS.count() + 1):
		var rules := FLOORS.rules(RULES, floor_number)
		var others: Array[ActorStats] = rules.more_enemies.duplicate()
		others.append(rules.mix.crowd)
		for other: ActorStats in others:
			assert_int(rules.elite.max_health).is_greater(other.max_health)
		assert_float(rules.elite.mark.size).is_greater(1.0)


## Compared on its floor, where the ordinary ones of its kind are stronger than in their files.
func test_an_elite_strikes_harder_or_wider_than_its_kind() -> void:
	var kinds: Array[String] = ["enemy", "charger", "brute"]
	for floor_number in range(1, FLOORS.count() + 1):
		var rules := FLOORS.rules(RULES, floor_number)
		var own := rules.elite.attack
		var plain := _of_kind(rules, kinds[floor_number - 1]).attack
		assert_int(own.damage).is_greater_equal(plain.damage)
		assert_bool(own.damage > plain.damage or own.reach > plain.reach).is_true()


func _of_kind(rules: DungeonRules, kind: String) -> ActorStats:
	for each: ActorStats in [rules.enemy] + rules.more_enemies:
		if RunTally.kind_of(SimActor.new(2, each, Vector2.ZERO)) == kind:
			return each
	return null


func test_an_elite_always_drops_a_magic_or_rare_item() -> void:
	var table := ClassLoot.of("warrior").applied_to(FLOORS.rules(RULES, 1)).elite.drops
	var rng := Rng.new(1)
	for draw in 200:
		var item := table.draw(rng)
		assert_object(item).is_not_null()
		assert_int(item.kind).is_not_equal(Item.Kind.POTION)
		assert_int(item.bonuses.size()).is_greater(0)


func test_a_floor_without_an_elite_is_made_as_before() -> void:
	var rules := FLOORS.rules(RULES, 1)
	var without: DungeonRules = rules.duplicate()
	without.elite = null
	var dungeon := DungeonGenerator.generate(without, 1)

	assert_int(dungeon.elite_room).is_equal(-1)
	assert_str(dungeon.text()).is_equal(DungeonGenerator.generate(rules, 1).text())


func test_a_missing_elite_is_a_fault() -> void:
	var rules := FLOORS.rules(RULES, 1)
	var dungeon := DungeonGenerator.generate(rules, 1)
	dungeon.elite_room = -1

	assert_array(DungeonFaults.of(rules, dungeon)).contains(["the floor has no elite"])


func test_the_mark_of_an_elite_is_kept_in_a_recording() -> void:
	var elite := FLOORS.rules(RULES, 3).elite
	var data := ActorData.write(elite, Vector2.ZERO, 0)
	var check := DataCheck.new()
	var read := ActorData.read_stats(data, "actor", check)

	assert_array(check.errors).is_empty()
	assert_str(read.mark.title).is_equal(elite.mark.title)
	assert_float(read.mark.size).is_equal_approx(elite.mark.size, 0.001)
	assert_str(read.mark.tint.to_html()).is_equal(elite.mark.tint.to_html())


func test_the_body_of_an_elite_is_larger_and_has_its_name() -> void:
	var world: World = auto_free(World.new())
	add_child(world)
	world.start(Rect2(0, 0, 8, 8), 1)
	var elite := FLOORS.rules(RULES, 3).elite
	var id := world.simulation.add_actor(elite, Vector2(4, 4))
	var body := Enemy.add_to(world, world, id)

	Glow.on(body)
	body.refresh()

	assert_float(body.get_node("Pose").scale.y).is_equal_approx(elite.mark.size, 0.05)
	assert_str((body.get_node("EliteName") as Label3D).text).is_equal("FOE_GRAVEMAW")


## The stars say that it can be struck now, so its larger body must not hide them.
func test_the_stars_of_a_stunned_elite_are_as_high_as_it_is_large() -> void:
	var mark: EliteMark = FLOORS.rules(RULES, 2).elite.mark
	var body: Enemy = auto_free(load("res://features/charger/charger.tscn").instantiate())
	var stars: Node3D = body.get_node("StunMark")
	var expected := stars.position.y * mark.size

	EliteDress.on(body, mark)

	assert_float(stars.position.y).is_equal_approx(expected, 0.001)
	assert_float(stars.scale.x).is_equal_approx(mark.size, 0.001)
