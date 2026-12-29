class_name ActorStats
extends Resource
## The numbers of one kind of actor, so that a new actor is a `.tres` file.

## Meters per second.
@export var speed: float
@export var max_health: int
## Longest distance at which an actor that hunts notices its prey, in meters.
@export var detection: float
@export var attack: AttackStats
## What it can do besides its attack, such as `VolleyAbility` and `HealAbility`.
@export var abilities: Array[Ability]
## The skills of the bar, from slot 1 (ADR 0061). Each is used by its slot or its name.
@export var skills: Array[CommandAbility]
## Ticks that each swing of the basic attack that lands takes off the cooldowns of the skills.
@export var hit_refund_ticks: int
## How many skills are open on the first floor of the first run. Each floor below opens one more.
@export var skills_at_first: int
## Below half of its health it walks this many times as fast, and waits this much less from one
## attack to the next. 0 changes nothing.
@export var haste: float
## Meters around the position that other bodies keep out of (`BodyRules`). 0 is no body. A reach
## shorter than two radii never gets to its target.
@export var body_radius: float
## A hunter steps back from a prey that is closer than this, in meters. 0 never does.
@export var keep_distance: float
## Actors with the same side are friends (`AttackRules`). 0 is no side.
@export var side: int
## Chooses the nearest enemy it notices as its prey (`TargetRules`), instead of keeping one.
@export var seeks: bool
## Picks items up by walking over them.
@export var picks_up: bool
## What it drops when it dies, or null for nothing.
@export var drops: DropTable
## Only for an elite: how it looks and what it is called.
@export var mark: EliteMark

## The attack of its `VolleyAbility`, or null without one.
var volley: AttackStats:
	get:
		var found := volley_ability()
		return null if found == null else found.attack
	set(value):
		var made := VolleyAbility.new()
		made.attack = value
		_put(volley_ability(), made if value != null else null)

## The heal of its `HealAbility`, or null without one.
var heal: AttackStats:
	get:
		var found := _heal_ability()
		return null if found == null else found.heal
	set(value):
		var made := HealAbility.new()
		made.heal = value
		_put(_heal_ability(), made if value != null else null)

## The blow that hits every enemy around it (`BlowAbility`), or null without one.
var blow: AttackStats:
	get:
		var found := command("blow") as BlowAbility
		return null if found == null else found.attack
	set(value):
		var made := BlowAbility.new()
		made.attack = value
		_put(command("blow"), made if value != null else null)

## The second ability of its weapon (`QuickAbility`), or null without one.
var quick: AttackStats:
	get:
		var found := command("quick") as QuickAbility
		return null if found == null else found.attack
	set(value):
		var made := QuickAbility.new()
		made.attack = value
		_put(command("quick"), made if value != null else null)

## The charged attack of its weapon (`HeavyAbility`), or null without one.
var heavy: AttackStats:
	get:
		var found := command("heavy") as HeavyAbility
		return null if found == null else found.attack
	set(value):
		var made := HeavyAbility.new()
		made.attack = value
		_put(command("heavy"), made if value != null else null)

## Its way out (`DashAbility`), or null for the actors that cannot dash.
var dash: DashStats:
	get:
		var found := command("dash") as DashAbility
		return null if found == null else found.dash
	set(value):
		var made := DashAbility.new()
		made.dash = value
		_put(command("dash"), made if value != null else null)


## The ability on command of that name, or null.
func command(name: String) -> CommandAbility:
	for each: Ability in abilities:
		if each is CommandAbility and each.command_name() == name:
			return each
	for each: CommandAbility in skills:
		if each.command_name() == name:
			return each
	return null


## The ability that a `USE` or a `SKILL` command asks for, or null.
func used_by(command: SimCommand) -> CommandAbility:
	if command.kind != SimCommand.Kind.SKILL:
		return self.command(command.skill)
	var slot := command.target
	return skills[slot - 1] if slot >= 1 and slot <= skills.size() else null


## The abilities on command, by their rank.
func commands() -> Array[CommandAbility]:
	var found: Array[CommandAbility] = []
	if abilities.is_empty():
		return skills
	for rank in CommandAbility.RANKS:
		for each: Ability in abilities:
			if each is CommandAbility and each.rank() == rank:
				found.append(each)
	found.append_array(skills)
	return found


## The abilities that say how it hunts: all that are not used on command.
func ways() -> Array[Ability]:
	if abilities.is_empty():
		return abilities
	return abilities.filter(func(each: Ability) -> bool: return not each is CommandAbility)


## No attack at all, or one with every number at 0, which is how data writes "no attack".
func has_attack() -> bool:
	if attack == null:
		return false
	return attack.damage != 0 or attack.reach != 0 or attack.cooldown_ticks != 0


## Ticks that the first attack, and the first use of each ability, do not wait for: the longest.
func first_wait() -> int:
	var longest := 0 if attack == null else attack.cooldown_ticks
	for each: Ability in abilities:
		longest = maxi(longest, each.first_wait())
	return longest


## The ability that makes it a boss, or null.
func volley_ability() -> VolleyAbility:
	for each: Ability in abilities:
		if each is VolleyAbility:
			return each
	return null


func _heal_ability() -> HealAbility:
	for each: Ability in abilities:
		if each is HealAbility:
			return each
	return null


## Puts `made` where `old` is, or at the end without an `old`. A null `made` only takes `old` away.
## The list is a new one, so that a copy of these stats does not change its original.
func _put(old: Ability, made: Ability) -> void:
	var changed := abilities.duplicate()
	var at := changed.find(old) if old != null else changed.size()
	if old != null:
		changed.remove_at(at)
	if made != null:
		changed.insert(at, made)
	abilities = changed
