extends GdUnitTestSuite
## Whoever is hit turns white for a moment, whatever its body is made of.

const HERO: PackedScene = preload("res://features/hero/hero.tscn")
const HERO_STATS: ActorStats = preload("res://features/hero/hero.tres")
const KINDS: Array[String] = ["enemy/enemy", "brute/brute", "archer/archer", "boss/boss"]


func test_every_mesh_of_every_kind_of_body_flashes_and_then_stops() -> void:
	var world: World = auto_free(World.new())
	world.allows_developer = true
	world.start(Rect2(-20, -20, 40, 40))
	var hero_id := world.simulation.add_actor(HERO_STATS, Vector2.ZERO)
	var hero: Hero = auto_free(HERO.instantiate())
	add_child(hero)
	hero.follow(world, hero_id)
	for kind in KINDS:
		var stats: ActorStats = load("res://features/%s.tres" % kind)
		var id := world.simulation.add_actor(stats, Vector2(1.4, 0))
		var enemy: Enemy = auto_free(Enemy.add_to(self, world, id))
		world.send(SimCommand.attack(hero_id, id))
		_step_until_hit(world, id)
		enemy.refresh()
		hero.refresh()
		assert_bool(_flashes(enemy.get_node("Pose"), true)).append_failure_message(kind).is_true()
		assert_bool(_flashes(hero.get_node("Pose"), false)).is_true()

		for tick in BodyFlash.TICKS:
			world.step()
		enemy.refresh()
		assert_bool(_flashes(enemy.get_node("Pose"), false)).append_failure_message(kind).is_true()
		world.send(SimCommand.kill(id))
		world.step()


func test_the_hero_flashes_when_it_is_hit_and_then_stops() -> void:
	var world: World = auto_free(World.new())
	world.start(Rect2(-20, -20, 40, 40))
	var hero_id := world.simulation.add_actor(HERO_STATS, Vector2.ZERO)
	var hero: Hero = auto_free(HERO.instantiate())
	add_child(hero)
	hero.follow(world, hero_id)
	var attacker := world.simulation.add_actor(HERO_STATS, Vector2(1, 0))
	world.send(SimCommand.attack(attacker, hero_id))

	_step_until_hit(world, hero_id)
	hero.refresh()

	assert_bool(_flashes(hero.get_node("Pose"), true)).is_true()
	for tick in BodyFlash.TICKS:
		world.step()
	hero.refresh()
	assert_bool(_flashes(hero.get_node("Pose"), false)).is_true()


func test_a_part_that_the_body_lost_meanwhile_does_not_break_it() -> void:
	var body: Node3D = auto_free(Node3D.new())
	var kept := MeshInstance3D.new()
	var lost := MeshInstance3D.new()
	body.add_child(kept)
	body.add_child(lost)
	var flash := BodyFlash.new()

	flash.show_on(body, 0)
	lost.free()
	flash.show_on(body, BodyFlash.TICKS)

	assert_object(kept.material_overlay).is_null()


func _step_until_hit(world: World, target: int) -> void:
	for tick in 200:
		world.step()
		for event in world.simulation.events:
			if event.kind == SimEvent.Kind.HIT and event.target == target:
				return


func _flashes(body: Node3D, expected: bool) -> bool:
	var parts := body.find_children("*", "MeshInstance3D", true, false)
	return (
		not parts.is_empty()
		and parts.all(
			func(part: MeshInstance3D) -> bool: return (part.material_overlay != null) == expected
		)
	)
