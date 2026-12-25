extends GdUnitTestSuite

const SCENE := "res://features/prototype/prototype.tscn"
const END_SCENE := "res://tests/scenes/prototype_end.tscn"
## Meters from the center of an actor to the farthest point of its body: the front of the hero.
const BODY_REACH := 0.77

var _locale: String


# The texts checked here are the English ones, also on a computer in another language.
func before_test() -> void:
	_locale = TranslationServer.get_locale()
	TranslationServer.set_locale("en")


func after_test() -> void:
	TranslationServer.set_locale(_locale)


func test_shows_the_health_of_both_from_the_start() -> void:
	var scene := scene_runner(SCENE).scene()
	await get_tree().process_frame

	assert_str(scene.get_node("Hud/HeroHealth").text).is_equal("Hero 100 / 100")
	assert_str(scene.get_node("Hud/EnemyHealth").text).is_equal("Enemy 30 / 30")
	assert_bool(scene.get_node("Hud/End").visible).is_false()


func test_bodies_stop_before_the_walls() -> void:
	var scene := scene_runner(SCENE).scene()
	var world: World = scene.get_node("World")
	var room: Room = scene.get_node("Room")

	var far := world.simulation.add_actor(load("res://features/hero/hero.tres"), Vector2(99, 99))

	var corner := world.simulation.actor(far).position + Vector2.ONE * BODY_REACH
	assert_float(corner.x).is_less_equal(room.bounds.end.x)
	assert_float(corner.y).is_less_equal(room.bounds.end.y)


func test_a_tap_on_the_enemy_wins_and_one_tap_restarts() -> void:
	var scene := scene_runner(SCENE).scene()
	var world: World = scene.get_node("World")
	var camera: IsoCamera = scene.get_node("IsoCamera")
	var enemy: Enemy = scene.get_node("Enemy")
	var end: Button = scene.get_node("Hud/End")
	await get_tree().process_frame
	var first := world.simulation

	var on_enemy := camera.unproject_position(enemy.position + Vector3.UP * 0.5)
	PointerInput.click(camera.get_viewport(), on_enemy)
	for i in 240:
		await get_tree().physics_frame
	await get_tree().process_frame

	assert_bool(end.visible).is_true()
	assert_str(end.text).starts_with("You won")
	assert_bool(enemy.visible).is_false()

	(scene.get_node("Hud") as FightHud).advance(FightHud.DEAF_SECONDS)
	PointerInput.click(camera.get_viewport(), end.get_global_rect().get_center())
	await get_tree().process_frame

	assert_object(world.simulation).is_not_same(first)
	assert_bool(end.visible).is_false()
	assert_bool(enemy.visible).is_true()
	assert_str(scene.get_node("Hud/EnemyHealth").text).is_equal("Enemy 30 / 30")


func test_the_end_test_scene_shows_the_message() -> void:
	var scene := scene_runner(END_SCENE).scene()
	await get_tree().process_frame

	assert_bool(scene.get_node("Hud/End").visible).is_true()
