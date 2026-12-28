extends GdUnitTestSuite
## Whoever is hit turns white for a moment, whatever its body is made of.

const HERO: PackedScene = preload("res://features/hero/hero.tscn")
const HERO_STATS: ActorStats = preload("res://features/hero/hero.tres")
const KINDS: Array[String] = [
	"enemy/enemy", "brute/brute", "archer/archer", "boss/boss", "runt/runt"
]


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


func test_a_flash_adds_no_layer_and_gives_the_body_its_material_back() -> void:
	var enemy := _body("enemy/enemy")
	Glow.on(enemy)
	var part: MeshInstance3D = enemy.get_node("Pose/Body")
	var worn := part.get_surface_override_material(0)
	var flash := BodyFlash.new()

	flash.show_on(enemy.get_node("Pose"), 0)
	flash.show_on(enemy.get_node("Pose"), 1)

	assert_object(part.material_overlay).is_null()
	assert_bool(_is_white(part.get_active_material(0))).is_true()
	flash.show_on(enemy.get_node("Pose"), BodyFlash.TICKS)
	assert_object(part.get_surface_override_material(0)).is_same(worn)


func test_bodies_of_one_kind_share_the_white_material() -> void:
	var parts: Array[Material] = []
	for count in 2:
		var pose: Node3D = _body("enemy/enemy").get_node("Pose")
		BodyFlash.new().show_on(pose, 0)
		parts.append((pose.get_node("Body") as MeshInstance3D).get_active_material(0))

	assert_object(parts[0]).is_same(parts[1])


## The enraged boss wears a material over its whole mesh, which hides any other of the mesh.
func test_a_part_with_a_look_over_its_whole_mesh_flashes_too() -> void:
	var boss := _body("boss/boss")
	var part: MeshInstance3D = boss.get_node("Pose/Body")
	var flash := BodyFlash.new()
	flash.show_on(boss.get_node("Pose"), 0)

	part.material_override = StandardMaterial3D.new()
	flash.show_on(boss.get_node("Pose"), 1)

	assert_object(part.material_overlay).is_same(BodyFlash.WHITE)
	flash.show_on(boss.get_node("Pose"), BodyFlash.TICKS)
	assert_object(part.material_overlay).is_null()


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


func _body(kind: String) -> Node3D:
	var body: Node3D = auto_free(
		(load("res://features/%s.tscn" % kind) as PackedScene).instantiate()
	)
	add_child(body)
	return body


## Mostly white: also the darkest of its colors.
func _is_white(material: Material) -> bool:
	var standard := material as StandardMaterial3D
	var colors := PackedColorArray([standard.albedo_color])
	var palette := standard.albedo_texture as GradientTexture1D
	if palette:
		colors = palette.gradient.colors
	return (
		standard.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED
		and Array(colors).all(func(color: Color) -> bool: return color.get_luminance() > 0.75)
	)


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
		and parts.all(func(part: MeshInstance3D) -> bool: return _is_lit(part) == expected)
	)


func _is_lit(part: MeshInstance3D) -> bool:
	return part.material_overlay != null or _is_white(part.get_active_material(0))
