extends GdUnitTestSuite
## The look of each class: its body, the weapon in its hand and the armor it wears.

const HERO := "res://features/hero/hero.tscn"
const STATS: ActorStats = preload("res://features/hero/hero.tres")
const WARRIOR: HeroLook = preload("res://features/hero/looks/warrior.tres")
const ARCHER: HeroLook = preload("res://features/hero/looks/archer.tres")
const MAGE: HeroLook = preload("res://features/hero/looks/mage.tres")
const RUSTY: Item = preload("res://features/loot/rusty_sword.tres")
const KEEN: Item = preload("res://features/chest/keen_blade.tres")
const PADDED: Item = preload("res://features/loot/padded_coat.tres")
const PLATED: Item = preload("res://features/chest/plated_coat.tres")

var _world: World
var _id: int
var _hero: Hero


func before_test() -> void:
	_world = auto_free(World.new())
	_world.start(Rect2(-8, -8, 16, 16))
	_id = _world.simulation.add_actor(STATS, Vector2(1, 2))
	_hero = auto_free(load(HERO).instantiate())
	add_child(_hero)
	_hero.follow(_world, _id)


## A body that was taken off is freed with the next frame.
func after_test() -> void:
	await get_tree().process_frame


func test_the_warrior_keeps_its_body_and_gets_a_shield() -> void:
	var bare := _mesh("Pose/ArmLeft")

	_dress(WARRIOR)

	assert_object(_mesh("Pose/ArmLeft")).is_not_same(bare)
	assert_object(_mesh("Pose/ArmRight")).is_same(_hero.sword_arm)


func test_a_hero_without_a_look_is_drawn_as_before() -> void:
	var bare := _mesh("Pose/ArmLeft")
	_dress(WARRIOR)

	_dress(null)

	assert_object(_mesh("Pose/ArmLeft")).is_same(bare)
	assert_object(_mesh("Pose/ArmRight")).is_same(_hero.stick_arm)


func test_the_archer_and_the_mage_have_bodies_of_their_own() -> void:
	for look: HeroLook in [ARCHER, MAGE]:
		_dress(look)

		assert_bool((_hero.get_node("Pose") as Node3D).visible).is_false()
		var own: Node = auto_free(look.pose.instantiate())
		var drawn := own.get_node(look.weapon_arm) as MeshInstance3D
		assert_object(_mesh(_part(look))).is_same(drawn.mesh)

	assert_int(_hero.find_children("ClassPose*", "", false, false).size()).is_equal(1)
	_dress(null)
	assert_bool((_hero.get_node("Pose") as Node3D).visible).is_true()


func test_each_worn_weapon_is_another_one_in_the_hand() -> void:
	for look: HeroLook in [WARRIOR, ARCHER, MAGE]:
		_dress(look)
		var meshes := [_mesh(_part(look))]
		for item: Item in [RUSTY, KEEN]:
			_wear(item)
			meshes.append(_mesh(_part(look)))
		_world.simulation.actor(_id).worn.clear()
		_hero.refresh()

		assert_object(meshes[1]).is_not_same(meshes[0])
		assert_object(meshes[2]).is_not_same(meshes[0])
	_dress(WARRIOR)
	_wear(RUSTY)
	var rusty := _mesh("Pose/ArmRight")
	_wear(KEEN)
	assert_object(_mesh("Pose/ArmRight")).is_not_same(rusty)


func test_a_rare_weapon_has_a_mark_of_another_shape_than_a_magic_one() -> void:
	_dress(ARCHER)
	_wear(RUSTY)
	var path := _part(ARCHER) + "/Mark"
	var common: Node3D = _hero.get_node_or_null(path)
	assert_bool(common != null and common.visible).is_false()

	_wear(_rarity(RUSTY, 1))
	var magic := _mesh(path)
	_wear(_rarity(RUSTY, 2))

	assert_bool((_hero.get_node(path) as Node3D).visible).is_true()
	assert_object(_mesh(path)).is_not_same(magic)
	_wear(RUSTY)
	assert_bool((_hero.get_node(path) as Node3D).visible).is_false()


func test_armor_changes_the_color_of_the_body() -> void:
	for look: HeroLook in [null, WARRIOR, MAGE]:
		_dress(look)
		var body := "Pose/Body" if look == null or look.pose == null else "ClassPose/Body"
		var bare := _tunic(body)

		_wear(PADDED)
		var padded := _tunic(body)
		_wear(PLATED)

		assert_bool(padded != bare).is_equal(look != null)
		assert_bool(_tunic(body) != padded).is_equal(look != null)
		_world.simulation.actor(_id).worn.clear()
		_hero.refresh()
		assert_bool(_tunic(body) == bare).is_true()


func test_a_glowing_body_glows_in_the_color_of_its_armor() -> void:
	_dress(WARRIOR)
	Glow.on(_hero)

	_wear(PADDED)

	var body: MeshInstance3D = _hero.get_node("Pose/Body")
	var glow := body.get_surface_override_material(0) as StandardMaterial3D
	var own := body.mesh.surface_get_material(0) as StandardMaterial3D
	assert_object(glow.emission_texture).is_same(own.albedo_texture)


func _dress(look: HeroLook) -> void:
	_hero.dress(look)
	_hero.refresh()


func _wear(item: Item) -> void:
	_world.simulation.actor(_id).wear(item)
	_hero.refresh()


func _part(look: HeroLook) -> String:
	return ("Pose/" if look.pose == null else "ClassPose/") + look.weapon_arm


func _mesh(path: String) -> Mesh:
	return (_hero.get_node(path) as MeshInstance3D).mesh


func _rarity(base: Item, bonuses: int) -> Item:
	var item: Item = base.duplicate()
	item.bonuses = {Item.Stat.DAMAGE: 1, Item.Stat.HEALTH: 1}
	if bonuses == 1:
		item.bonuses.erase(Item.Stat.HEALTH)
	return item


## The first color of the palette of the body.
func _tunic(path: String) -> Color:
	var material := _mesh(path).surface_get_material(0) as StandardMaterial3D
	return (material.albedo_texture as GradientTexture1D).gradient.colors[0]


func test_in_the_classes_scene_every_attacker_looks_at_its_target() -> void:
	var scene: Node3D = auto_free(load("res://tests/scenes/classes.tscn").instantiate())
	add_child(scene)
	var world: World = scene.get_node("World")

	var attackers := 0
	for hero: Hero in scene.find_children("*", "Node3D", false, false).filter(
		func(node: Node) -> bool: return node is Hero
	):
		var actor := world.simulation.actor(hero.actor_id())
		if actor.order != SimActor.Order.ATTACK:
			continue
		attackers += 1
		var target := world.simulation.actor(actor.order_target).position
		var way := actor.position.direction_to(target)
		assert_vector(hero.looks()).is_equal_approx(way, Vector2.ONE * 0.01)
	assert_int(attackers).is_equal(3)


func test_a_rarer_weapon_found_during_a_flash_keeps_the_color_of_its_mark() -> void:
	var outfit := HeroOutfit.new(_hero, ARCHER)
	var actor := _world.simulation.actor(_id)
	actor.wear(_rarity(RUSTY, 1))
	outfit.wear(actor)
	var mark: MeshInstance3D = outfit.pose.get_node(ARCHER.weapon_arm + "/Mark")

	# As while the hero is hit: the flash is on before and after the weapon is put in the hand.
	outfit.pose.flash.show_on(outfit.pose, 0)
	actor.wear(_rarity(RUSTY, 2))
	outfit.wear(actor)
	outfit.pose.flash.show_on(outfit.pose, 1)
	outfit.pose.flash.show_on(outfit.pose, -1)

	assert_object(mark.get_surface_override_material(0)).is_null()
