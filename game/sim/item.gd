class_name Item
extends Resource
## One thing an actor can wear, so that a new item is a `.tres` file.

## A potion is never worn: it is carried and drunk (`Potions`).
enum Kind { WEAPON, ARMOR, CHARM, POTION }
## What a bonus can add to, and all that a worn item can change.
enum Stat { DAMAGE, HEALTH, SPEED, ATTACK_SPEED, REACH, ARMOR }

## Bonuses of these are in centimeters, so that every amount is a whole number.
const IN_CENTIMETERS: Array[Stat] = [Stat.SPEED, Stat.REACH]
## Common, magic and rare: an item has at most this many.
const MAX_BONUSES := 2

@export var title: String
@export var kind: Kind
## What wearing it adds to the numbers of the actor. Negative numbers take away.
@export var damage: int
@export var max_health: int
## Meters per second.
@export var speed: float
## Only for a potion: the health that drinking it gives back.
@export var heals: int
## Only for a potion: the most that can be carried.
@export var carry: int
## Only for a weapon that changes the basic attack: the attack in place of the one of the class.
@export var attack: AttackStats
## Only for a rare weapon: what takes the place of the skill of the same name while it is worn.
@export var skill: CommandAbility
## What the draw added on top (`RarityRules`). Their number is the rarity.
@export var bonuses: Dictionary[Stat, int] = {}
## The dice of death cracked it: it works as before, and breaks when they draw it again.
@export var cracked: bool


static func stat_name(stat: Stat) -> String:
	var found: String = Stat.find_key(stat)
	return found.to_lower()


## The file name of its `skill`, which data and texts name it by, or empty without one.
func skill_name() -> String:
	return "" if skill == null else skill.resource_path.get_file().get_basename()


## The attack of an attack order of `actor`: the one of its worn weapon, or else its own.
static func basic_attack(actor: SimActor) -> AttackStats:
	var weapon: Item = actor.worn.get(Kind.WEAPON)
	return weapon.attack if weapon != null and weapon.attack != null else actor.stats.attack


## `own`, or what the worn weapon of `actor` puts in its place.
static func skill_of(actor: SimActor, own: CommandAbility) -> CommandAbility:
	var weapon: Item = actor.worn.get(Kind.WEAPON)
	var other := weapon.skill if weapon != null else null
	var same := other != null and own != null and other.command_name() == own.command_name()
	return other if same else own


## The own number and the bonus together: meters for speed and reach, percent for attack speed.
func total(stat: Stat) -> float:
	var added := float(bonuses.get(stat, 0))
	if stat in IN_CENTIMETERS:
		added /= 100.0
	match stat:
		Stat.DAMAGE:
			return damage + added
		Stat.HEALTH:
			return max_health + added
		Stat.SPEED:
			return speed + added
	return added
