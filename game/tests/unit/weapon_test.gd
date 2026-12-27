extends GdUnitTestSuite
## Weapons and the arc of the sword: what no scenario shows, and how it does against a group.

const SCENE := "res://tests/scenes/sword.tscn"
const COMPANION_SCENE := "res://tests/scenes/companion.tscn"
const SWORD: Weapon = preload("res://features/weapons/sword.tres")
const STAFF: Weapon = preload("res://features/weapons/staff.tres")
const HERO: ActorStats = preload("res://features/hero/hero.tres")
## Ticks within which a fight of the tests below is over.
const LIMIT := 40 * Simulation.TICKS_PER_SECOND


func test_the_weapons_are_the_staff_and_the_sword_which_arms_an_actor() -> void:
	var stats: ActorStats = HERO.duplicate()

	SWORD.arm(stats)

	assert_array(Weapons.all()).contains_exactly([STAFF, SWORD])
	assert_int(stats.max_health).is_equal(HERO.max_health)
	assert_object(stats.attack).is_same(SWORD.attack)
	assert_object(stats.blow).is_same(SWORD.strong)


func test_the_edges_of_the_arc_are_inside() -> void:
	var at_60_degrees := Vector2(0.5, 0.8660254) * 2.0

	assert_bool(ArcRules.is_inside(at_60_degrees, Vector2.RIGHT, 120)).is_true()
	assert_bool(ArcRules.is_inside(at_60_degrees, Vector2.RIGHT, 90)).is_false()
	assert_bool(ArcRules.is_inside(Vector2(0, 1), Vector2.RIGHT, 180)).is_true()


func test_a_recording_and_a_snapshot_keep_the_arc() -> void:
	var simulation := _fight(3, SWORD.attack)
	var data := Recording.of_start(simulation)
	var check := DataCheck.new()

	var replayed := Recording.replay(data.merged({"ticks": 0}), check)
	var restored := Snapshot.restore(Snapshot.take(simulation))

	assert_array(check.errors).is_empty()
	assert_int(replayed.actor(1).attack.arc_degrees).is_equal(120)
	assert_int(restored.actor(1).attack.arc_degrees).is_equal(120)


# gdlint: disable=unused-argument
func test_an_arc_that_cannot_be_is_refused(
	key: String, value: Variant, test_parameters := [["arc_degrees", 100], ["arrow_speed", 5]]
) -> void:
	var data := ActorData.attack_data(SWORD.attack)
	data[key] = value
	var check := DataCheck.new()

	ActorData.read_attack(data, "actor", "attack", check)

	assert_array(check.errors).is_not_empty()


## The measure behind the numbers of the sword: enemies of the prototype in front, and the hero
## stands and fights until they are dead. The attack of before hits one of them at a time.
func test_the_sword_beats_a_group_in_front(enemies: int, test_parameters := [[3], [4]]) -> void:
	var sword := _fought(_fight(enemies, SWORD.attack))
	var before := _fought(_fight(enemies, HERO.attack))

	print("%d enemies, sword: %s, before: %s" % [enemies, sword, before])
	assert_int(sword["left"]).is_equal(0)
	assert_int(sword["ticks"] * 2).is_less(before["ticks"])
	assert_int(sword["lost"] * 2).is_less(before["lost"])
	assert_int(sword["lost"] * 10).is_less(Trial.HERO_HEALTH)


# gdlint: enable=unused-argument
func test_the_test_scene_opens_on_a_swing_with_its_arc_in_view() -> void:
	var runner := scene_runner(SCENE)
	await runner.simulate_frames(2)

	var effects: CombatEffects = runner.scene().get_node("CombatEffects")

	assert_int(effects.arcs.shown()).is_equal(1)


func test_the_prototype_asks_for_the_weapon_only_with_more_than_one() -> void:
	var game := scene_runner(COMPANION_SCENE).scene()
	game.weapons = [SWORD] as Array[Weapon]
	game.choose_weapon()
	await get_tree().process_frame
	assert_object(game.find_child("Sword", true, false)).is_null()
	assert_object(game.find_child("Fairy", true, false)).is_not_null()

	game.weapons = [SWORD, SWORD.duplicate()] as Array[Weapon]
	game.choose_weapon()
	await get_tree().process_frame

	assert_object(game.find_child("Fairy", true, false)).is_null()
	(game.find_child("Sword", true, false) as Button).pressed.emit()
	await get_tree().process_frame
	assert_object(game.find_child("Fairy", true, false)).is_not_null()


## A hero with that attack in the room of the prototype, and common enemies side by side before it.
func _fight(enemies: int, attack: AttackStats) -> Simulation:
	var simulation := Simulation.new(1, Trial.bounds())
	Trial.set_up(simulation, preload("res://features/companion/fairy.tres"), 0)
	# Without the companion and the waves, only the attack counts.
	simulation.companion = null
	simulation.waves = WaveRun.new()
	var hero := simulation.actor(1)
	hero.attack = attack
	hero.stats.attack = attack
	var kind := Trial._enemy(preload("res://features/enemy/enemy.tres"))
	for index in enemies:
		var aside := (index - (enemies - 1) / 2.0) * 0.8
		var id := simulation.add_actor(kind, hero.position + Vector2(2.0, aside))
		simulation.hunt(id, 1)
	return simulation


## Attacks the nearest enemy until none is left.
func _fought(simulation: Simulation) -> Dictionary:
	var hero := simulation.actor(1)
	while simulation.tick_count < LIMIT and not simulation.targets_of(1).is_empty():
		var commands: Array[SimCommand] = []
		if hero.order != SimActor.Order.ATTACK:
			var near := PowerUpRules.nearest(simulation.targets_of(1), hero.position, [])
			commands.append(SimCommand.attack(1, near.id))
		simulation.step(commands)
	var lost := hero.health.maximum - hero.health.current
	return {"ticks": simulation.tick_count, "lost": lost, "left": simulation.targets_of(1).size()}
