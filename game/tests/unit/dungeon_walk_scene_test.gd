extends GdUnitTestSuite

const WALK := "res://tests/scenes/dungeon_walk.tscn"
const FIGHT := "res://tests/scenes/dungeon_fight.tscn"
const RULES: DungeonRules = preload("res://features/dungeon/dungeon.tres")


func test_shows_the_seed_the_exit_and_every_enemy() -> void:
	var scene := scene_runner(WALK)
	await scene.simulate_frames(2)

	var world: World = scene.find_child("World")
	var exit: ExitMarker = scene.find_child("ExitMarker")
	var at := DungeonDescent.FLOORS.dungeon(RULES, DungeonRun.DEFAULT_SEED, 1).exit
	assert_str((scene.find_child("Seed", true, false) as Label).text).contains("Seed 1")
	assert_bool(exit.visible).is_true()
	assert_vector(exit.position).is_equal(Vector3(at.x, 0, at.y))
	var bodies: Node = scene.find_child("Bodies", false)
	assert_int(bodies.get_child_count()).is_equal(world.simulation.actors().size() - 1)


func test_a_situation_of_another_seed_opens_its_dungeon() -> void:
	var other: World = auto_free(World.new())
	var dungeon := DungeonGenerator.generate(RULES, 5)
	DungeonRun.start(other, dungeon, RULES, 5)
	other.record()
	var scene := scene_runner(WALK)
	await scene.simulate_frames(2)
	var world: World = scene.find_child("World")

	assert_array(world.open(other.recording())).is_empty()
	await scene.simulate_frames(2)

	var exit: ExitMarker = scene.find_child("ExitMarker")
	assert_str((scene.find_child("Seed", true, false) as Label).text).contains("Seed 5")
	assert_vector(exit.position).is_equal(Vector3(dungeon.exit.x, 0, dungeon.exit.y))
	var bodies: Node = scene.find_child("Bodies", false)
	assert_int(bodies.get_child_count()).is_equal(other.simulation.actors().size() - 1)


func test_the_fight_scene_opens_paused_in_a_fight() -> void:
	var scene := scene_runner(FIGHT)
	await scene.simulate_frames(2)

	var world: World = scene.find_child("World")
	var hurt := world.simulation.actors().filter(
		func(actor: SimActor) -> bool: return actor.health.current < actor.health.maximum
	)
	assert_bool(world.paused).is_true()
	assert_array(hurt).is_not_empty()
	assert_int(world.simulation.actor(1).health.current).is_greater(0)
