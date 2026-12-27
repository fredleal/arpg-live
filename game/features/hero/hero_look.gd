class_name HeroLook
extends Resource
## How the hero of one class is drawn, so that a class has its own shape as data.

## A body of its own, with a `BodyPose` at its root. Empty keeps the body of `hero.tscn`.
@export var pose: PackedScene
## The arm that holds the weapon: `ArmRight` or `ArmLeft`.
@export var weapon_arm := "ArmRight"
## The other arm, if it carries something, such as a shield.
@export var other_arm: Mesh
## The weapon arm with the weapon of the class. Empty keeps the sword of `hero.tscn`.
@export var held: Mesh
## The weapon arm with a worn weapon, by the title of the item.
@export var found: Dictionary[String, Mesh] = {}
## The weapon arm with any other worn weapon.
@export var worn: Mesh
## Where on the weapon arm the mark of a magic or rare weapon is.
@export var mark_at: Vector3
## The color of the clothes with a worn armor, by the title of the item, and with any other one.
@export var armor_colors: Dictionary[String, Color] = {}
@export var other_armor: Color


## The mesh of the weapon arm that holds `weapon`, or `sword` where the class has none of its own.
func arm_with(weapon: Item, sword: Mesh) -> Mesh:
	var own := held if held else sword
	if weapon == null:
		return own
	return found.get(weapon.title, worn if worn else own)


func armor_color(armor: Item) -> Color:
	return armor_colors.get(armor.title, other_armor)
