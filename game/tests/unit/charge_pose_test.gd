extends GdUnitTestSuite
## The body of each class draws its weapon back while a charged attack is held.

const HERO := "res://features/hero/hero.tscn"
const SWORD: Weapon = preload("res://features/weapons/sword.tres")


func test_every_class_raises_its_weapon_while_it_charges() -> void:
	for look: String in ["warrior", "archer", "mage"]:
		var world: World = auto_free(World.new())
		world.start(Rect2(-8, -8, 16, 16))
		var stats: ActorStats = load("res://features/hero/hero.tres").duplicate()
		SWORD.arm(stats)
		var id := world.simulation.add_actor(stats, Vector2.ZERO)
		var hero: Hero = auto_free(load(HERO).instantiate())
		add_child(hero)
		hero.follow(world, id)
		hero.dress(load("res://features/hero/looks/%s.tres" % look))
		hero.refresh()
		var path := "Pose/ArmRight" if look == "warrior" else "ClassPose/ArmRight"
		var arm: Node3D = hero.get_node(path)
		var rest := arm.basis

		world.send(SimCommand.heavy(id))
		for tick in HeavyRules.TAP_TICKS - 1:
			world.step()
		hero.refresh()
		assert_bool(arm.basis.is_equal_approx(rest)).is_true()

		for tick in stats.heavy.hold_ticks:
			world.step()
		hero.refresh()
		assert_bool(arm.basis.is_equal_approx(rest)).is_false()
