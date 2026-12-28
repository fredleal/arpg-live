extends GdUnitTestSuite
## A weak enemy of the crowd is drawn smaller and flies back when it falls (#347).

const GRUNT: BodyMoves = preload("res://features/enemy/enemy_moves.tres")
const RUNT: BodyMoves = preload("res://features/runt/runt_moves.tres")


func test_it_is_smaller_than_the_others() -> void:
	var size := RUNT.pose(BodyMoment.new()).basis.get_scale()

	assert_float(size.y).is_less(GRUNT.pose(BodyMoment.new()).basis.get_scale().y * 0.9)


func test_it_flies_back_as_it_falls() -> void:
	var moment := BodyMoment.new()
	moment.death_age = RUNT.die_ticks

	assert_float(RUNT.pose(moment).origin.z).is_greater(1.0)
	moment.death_age = GRUNT.die_ticks
	assert_float(GRUNT.pose(moment).origin.z).is_equal(0.0)


func test_its_body_is_that_of_the_runt() -> void:
	var world: World = auto_free(World.new())
	world.start(Rect2(-20, -20, 40, 40))
	var stats: ActorStats = load("res://features/runt/runt.tres")
	var id := world.simulation.add_actor(stats, Vector2.ZERO)

	var body: Enemy = auto_free(Enemy.add_to(self, world, id))

	assert_object((body.get_node("Pose") as BodyPose).moves).is_same(RUNT)
