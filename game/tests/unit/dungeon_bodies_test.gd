extends GdUnitTestSuite
## The dungeon draws the enemies that arrive, and stops drawing the dead.

const STATS: ActorStats = preload("res://features/enemy/enemy.tres")

var _world: World
var _bodies: DungeonBodies
var _hero: int


func before_test() -> void:
	_world = auto_free(World.new())
	_world.paused = true
	add_child(_world)
	_world.start(Rect2(-20, -20, 40, 40))
	_hero = _world.simulation.add_actor(STATS, Vector2.ZERO)
	_bodies = auto_free(DungeonBodies.new())
	add_child(_bodies)
	_bodies.show_run(_world, _hero)


func test_an_enemy_that_arrives_gets_a_body_once() -> void:
	var id := ArrivalRules.arrive(_world.simulation, STATS, Vector2(3, 0), _hero)

	_bodies.refresh()
	_bodies.refresh()

	assert_int(_bodies.get_child_count()).is_equal(1)
	assert_int((_bodies.get_child(0) as Enemy).actor_id).is_equal(id)


func test_a_dead_enemy_is_not_drawn_after_its_death() -> void:
	var id := ArrivalRules.arrive(_world.simulation, STATS, Vector2(3, 0), _hero)
	_bodies.refresh()
	var body: Enemy = _bodies.get_child(0)
	var dead := _world.simulation.actor(id)
	_world.send(SimCommand.kill(id))
	_world.simulation.allows_developer = true
	_world.step()
	body.refresh()
	assert_bool(body.visible).is_true()

	for tick in (body.get_node("Pose") as BodyPose).moves.die_ticks:
		_world.step()
	body.refresh()

	assert_bool(dead.health.is_dead()).is_true()
	assert_bool(body.visible).is_false()


func test_a_situation_opens_in_a_run_in_which_an_enemy_has_arrived() -> void:
	_world.start(Rect2(-20, -20, 40, 40))
	_hero = _world.simulation.add_actor(STATS, Vector2.ZERO)
	_world.record()
	var recording := _world.recording()
	ArrivalRules.arrive(_world.simulation, STATS, Vector2(3, 0), _hero)

	assert_array(_world.open(recording)).is_empty()
