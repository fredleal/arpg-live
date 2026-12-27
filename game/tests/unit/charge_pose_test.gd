extends GdUnitTestSuite
## The body of each class draws its weapon back while a charged attack is held.

const HERO := "res://features/hero/hero.tscn"
const SWORD: Weapon = preload("res://features/weapons/sword.tres")
const FOE: ActorStats = preload("res://features/enemy/enemy.tres")

var _world: World
var _stats: ActorStats
var _hero: Hero
var _id: int


func before_test() -> void:
	_world = auto_free(World.new())
	_world.start(Rect2(-8, -8, 16, 16))
	_stats = load("res://features/hero/hero.tres").duplicate()
	SWORD.arm(_stats)
	_id = _world.simulation.add_actor(_stats, Vector2.ZERO)
	_hero = auto_free(load(HERO).instantiate())
	add_child(_hero)
	_hero.follow(_world, _id)


func test_every_class_raises_its_weapon_arm_while_it_charges() -> void:
	for name: String in ["warrior", "archer", "mage"]:
		before_test()
		var look: HeroLook = load("res://features/hero/looks/%s.tres" % name)
		var body := "Pose/" if look.pose == null else "ClassPose/"
		_hero.dress(look)
		_hero.refresh()
		var arm: Node3D = _hero.get_node(body + look.weapon_arm)
		var rest := arm.basis

		_world.send(SimCommand.heavy(_id))
		_step(HeavyRules.TAP_TICKS - 1)
		assert_bool(arm.basis.is_equal_approx(rest)).is_true()

		_step(_stats.heavy.hold_ticks)
		assert_bool(arm.basis.is_equal_approx(rest)).is_false()


func test_the_body_draws_back_from_where_it_looks_not_from_whom_it_hit_last() -> void:
	_hero.dress(load("res://features/hero/looks/archer.tres"))
	_hero.refresh()
	var still: ActorStats = FOE.duplicate()
	still.attack = null
	still.speed = 0.0
	var foe := _world.simulation.add_actor(still, Vector2(1.2, 0))
	_world.send(SimCommand.attack(_id, foe))
	_step(2)

	_world.send(SimCommand.heavy(_id))
	_world.send(SimCommand.move(_id, Vector2(-6, 0)))
	# Long enough to be drawn back in full and to have turned the way it walks.
	_step(_stats.heavy.hold_ticks * 2)

	var pose: BodyPose = _hero.get_node("ClassPose")
	var back := (_hero.basis * pose.position) * Vector3(1, 0, 1)
	var ahead := Vector3(pose.looks().x, 0, pose.looks().y)
	assert_vector(pose.looks()).is_equal_approx(Vector2.LEFT, Vector2.ONE * 0.01)
	assert_float(back.normalized().dot(ahead)).is_less(-0.9)


func _step(ticks: int) -> void:
	for tick in ticks:
		_world.step()
		_hero.refresh()
