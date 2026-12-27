class_name HeroOutfit
extends RefCounted
## Puts one look on a drawn hero: its body, what its arms hold and the color of its armor.

const MARKS: Array[Mesh] = [
	preload("res://features/hero/looks/magic_mark.tres"),
	preload("res://features/hero/looks/rare_mark.tres"),
]
## The palette color of the clothes, which an armor changes.
const CLOTHES := 0

## The copy of each body with each color of armor. It is kept, as the copies of `Glow` are.
static var _tinted: Dictionary[Array, Mesh] = {}

## Null draws the hero of `hero.tscn` with a stick, or a sword once it wears a weapon.
var look: HeroLook
## The body that is drawn now.
var pose: BodyPose

var _hero: Hero
var _bare_body: Mesh
var _bare_left: Mesh
## The weapon arm with the weapon of the class: of its own body, or the sword of `hero.tscn`.
var _own_arm: Mesh


func _init(hero: Hero, worn_look: HeroLook) -> void:
	_hero = hero
	look = worn_look
	pose = hero.get_node("Pose")
	if look and look.pose:
		pose.visible = false
		pose = look.pose.instantiate()
		pose.name = "ClassPose"
		hero.add_child(pose)
	_bare_body = _part("Body").mesh
	_bare_left = _part("ArmLeft").mesh
	if look and look.other_arm:
		_part("ArmLeft").mesh = look.other_arm
	if look:
		_own_arm = _part(look.weapon_arm).mesh if look.pose else hero.sword_arm
		# Also without an actor, as on the choice of class.
		_part(look.weapon_arm).mesh = _own_arm
		_add_mark()


## Takes this look off again, before another one is put on.
func undress() -> void:
	var own: BodyPose = _hero.get_node("Pose")
	if pose != own:
		# Freed at the end of the frame: until then it must not have the name of the next one.
		pose.name = "TakenOff"
		pose.visible = false
		pose.queue_free()
		own.visible = true
		return
	_change(_part("Body"), _bare_body)
	_change(_part("ArmLeft"), _bare_left)
	var mark := _part("ArmRight").get_node_or_null("Mark") as Node3D
	if mark:
		mark.visible = false


## Shows what the actor wears.
func wear(actor: SimActor) -> void:
	var weapon: Item = actor.worn.get(Item.Kind.WEAPON)
	if look == null:
		_change(_part("ArmRight"), _hero.sword_arm if weapon else _hero.stick_arm)
		return
	_change(_part(look.weapon_arm), look.arm_with(weapon, _own_arm))
	_mark(weapon.bonuses.size() if weapon else 0)
	var armor: Item = actor.worn.get(Item.Kind.ARMOR)
	var body := _bare_body if armor == null else _tint(_bare_body, look.armor_color(armor))
	_change(_part("Body"), body)


func _part(part: String) -> MeshInstance3D:
	return pose.get_node(part)


## Another mesh, which glows if the last one did.
func _change(part: MeshInstance3D, mesh: Mesh) -> void:
	if part.mesh == mesh:
		return
	# A flash would later put the material of the old mesh back.
	pose.flash.show_on(pose, -1)
	var glows := part.get_surface_override_material(0) != null
	part.set_surface_override_material(0, null)
	part.mesh = mesh
	if glows:
		Glow.on(pose)


## The mark of the weapon arm. It is there from the start, so that finding a weapon adds no node.
func _add_mark() -> void:
	var arm := _part(look.weapon_arm)
	if arm.has_node("Mark"):
		return
	var mark := MeshInstance3D.new()
	mark.name = "Mark"
	mark.mesh = MARKS[0]
	mark.visible = false
	arm.add_child(mark)


## A magic weapon has one mark and a rare one a larger mark: the number of bonuses is the rarity.
func _mark(rarity: int) -> void:
	var mark: MeshInstance3D = _part(look.weapon_arm).get_node("Mark")
	mark.position = look.mark_at
	mark.visible = rarity > 0
	if rarity > 0:
		_change(mark, MARKS[mini(rarity, MARKS.size()) - 1])


static func _tint(body: Mesh, color: Color) -> Mesh:
	var key := [body, color]
	if not _tinted.has(key):
		var copy: PrimitiveMesh = body.duplicate()
		var material: StandardMaterial3D = copy.material.duplicate()
		var colors: PackedColorArray = material.albedo_texture.gradient.colors.duplicate()
		colors[CLOTHES] = color
		material.albedo_texture = Palette.recolored(material.albedo_texture, colors)
		copy.material = material
		_tinted[key] = copy
	return _tinted[key]
