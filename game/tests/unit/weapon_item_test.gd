extends GdUnitTestSuite
## A worn weapon with an attack of its own changes the basic attack, and the run keeps it.

const HERO_STATS: ActorStats = preload("res://features/hero/hero.tres")
const AXE: Item = preload("res://features/loot/weapons/crescent_axe.tres")
const CLASS_SWORD: Weapon = preload("res://features/weapons/sword.tres")
const SWORD: Item = preload("res://features/loot/rusty_sword.tres")

var _words := ItemText.new()


func test_the_worn_weapon_gives_its_attack_and_the_next_one_takes_it_back() -> void:
	var hero := _hero()

	hero.wear(AXE)
	assert_object(hero.attack).is_same(AXE.attack)
	hero.wear(SWORD)
	assert_object(hero.attack).is_same(hero.stats.attack)


func test_the_attack_is_in_the_hash_the_recording_the_snapshot_and_the_save() -> void:
	var simulation := Simulation.new(1, Rect2(0, 0, 4, 4))
	var id := simulation.add_actor(HERO_STATS, Vector2.ONE)
	Loot.give(simulation.actor(id), AXE)

	var replayed := Recording.replay(_recording(simulation), DataCheck.new())
	var restored := Snapshot.restore(Snapshot.take(simulation))
	var saved := LootData.read_worn(LootData.write_worn([AXE]), "worn", DataCheck.new())

	assert_str(StateHash.text(simulation)).contains("attack ")
	assert_str(StateHash.of(replayed)).is_equal(StateHash.of(simulation))
	assert_str(StateHash.of(restored)).is_equal(StateHash.of(simulation))
	assert_int(saved[0].attack.arc_degrees).is_equal(AXE.attack.arc_degrees)


func test_an_old_save_with_a_weapon_opens() -> void:
	var path := "user://old_weapon_save.json"
	var text := '{"version": 5, "worn": [{"name": "Rusty sword", "kind": "weapon", "damage": 4}]}'
	FileAccess.open(path, FileAccess.WRITE).store_string(text)

	var save := PlayerSave.load_file(path)

	assert_str(save.set_aside).is_empty()
	assert_object(save.worn[0].attack).is_null()
	DirAccess.remove_absolute(path)


func test_the_comparison_shows_each_change_with_its_sign_and_colour() -> void:
	var text := _words.comparison(AXE, SWORD, HERO_STATS.attack)

	assert_str(text).contains("[color=#%s]+" % ItemText.BETTER_COLOR.to_html(false))
	assert_str(text).contains("[color=#%s]-" % ItemText.WORSE_COLOR.to_html(false))
	assert_str(_plain(text)).starts_with("Mixed: ")
	assert_str(_plain(text)).contains("° arc")


func test_the_comparison_tells_of_a_lost_lunge_and_of_arrow_speed() -> void:
	var bow: Item = load("res://features/loot/weapons/thorn_bow.tres")

	var axe := _plain(_words.comparison(AXE, SWORD, CLASS_SWORD.attack))
	var arrows := _plain(_words.comparison(bow, null, AttackStats.new()))

	assert_str(axe).contains("lunge")
	assert_str(arrows).contains("+14 arrow speed")


func test_a_weapon_that_changes_the_attack_is_compared_with_the_attack_of_the_class() -> void:
	var verdict := ItemText.verdict(AXE, null, HERO_STATS.attack)

	assert_int(verdict).is_equal(ItemText.Verdict.MIXED)
	assert_str(_words.adds(AXE)).is_equal("changes the attack")


func _hero() -> SimActor:
	var simulation := Simulation.new(1, Rect2(0, 0, 4, 4))
	return simulation.actor(simulation.add_actor(HERO_STATS, Vector2.ONE))


func _recording(simulation: Simulation) -> Dictionary:
	var data := Recording.of_start(simulation)
	data["ticks"] = 0
	return data


func _plain(text: String) -> String:
	var tags := RegEx.create_from_string("\\[[^\\]]*\\]")
	return tags.sub(text, "", true)
