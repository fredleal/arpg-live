class_name FightAttacks
extends RefCounted
## For `FightCheck`: which attack of an actor a hit or a preparation is, also for a boss or a
## healer with two.

var _simulation: Simulation
## The attack of the weapon each actor wore before the tick, or null: it can pick one up after
## it has hit.
var _weapons: Dictionary[int, AttackStats] = {}
## The arrows that were in the air after the tick before.
var _arrows: Array[Arrow] = []
## For each archer: how many of its arrows left the air in this tick, so how many hits are theirs.
var _landed: Dictionary[int, int] = {}
## Who has hit whom in this tick, each as `Vector2i(actor, target)`.
var _struck: Dictionary[Vector2i, bool] = {}


func _init(simulation: Simulation) -> void:
	_simulation = simulation


func remember() -> void:
	_arrows = _simulation.arrows.duplicate()
	for each: SimActor in _simulation.actors():
		var weapon: Item = each.worn.get(Item.Kind.WEAPON)
		_weapons[each.id] = weapon.attack if weapon != null else null


func count_landed() -> void:
	_landed = {}
	_struck = {}
	for arrow: Arrow in _arrows:
		if arrow not in _simulation.arrows:
			_landed[arrow.shooter] = _landed.get(arrow.shooter, 0) + 1


## Whether this hit of the actor is one of an arrow. Arrows land before anyone strikes, so of an
## actor with a blow too, the first hits of a tick are those of the arrows that left the air.
func is_arrow(attacker: SimActor) -> bool:
	var volley := attacker.stats.volley
	if _basic_of(attacker).arrow_speed > 0.0 and (volley == null or volley.arrow_speed > 0.0):
		return true
	if _landed.get(attacker.id, 0) == 0:
		return false
	_landed[attacker.id] -= 1
	return true


## Whether this is the first hit of the actor on this target in this tick. A swing in an arc
## (`ArcRules`) hits several at once, and each only once.
func is_first_on(hit: SimEvent) -> bool:
	var pair := Vector2i(hit.actor, hit.target)
	var first := not _struck.has(pair)
	_struck[pair] = true
	return first


## Which attack of its kind it is using. Only its own act changes that, and before it strikes.
func used(attacker: SimActor) -> AttackStats:
	var boss := attacker.stats.volley_ability()
	var turned: AttackStats = null if boss == null else boss.turned
	for second: AttackStats in [attacker.stats.volley, turned, attacker.stats.heal]:
		if second != null and attacker.attack == second:
			return second
	return _basic_of(attacker)


func _basic_of(actor: SimActor) -> AttackStats:
	var worn: AttackStats = _weapons.get(actor.id)
	return worn if worn != null else actor.stats.attack


## Meters that the attack hits from. The bonuses are added up here and not by the rules, as for
## `cooldown`.
static func reach(actor: SimActor, attack: AttackStats) -> float:
	return attack.reach + _bonus(actor, Item.Stat.REACH) / 100.0


## Ticks between two of these attacks, which haste and an attack speed bonus shorten.
static func cooldown(actor: SimActor, attack: AttackStats) -> int:
	var faster := 1.0 + _bonus(actor, Item.Stat.ATTACK_SPEED) / 100.0
	return roundi(attack.cooldown_ticks / (maxf(actor.stats.haste, 1.0) * faster))


static func _bonus(actor: SimActor, stat: Item.Stat) -> float:
	var total := 0.0
	for item: Item in actor.worn.values():
		total += item.bonuses.get(stat, 0)
	return total


## Whether one of the actors `ids` trades places in this tick, also after what is being judged.
static func traded(simulation: Simulation, ids: Array[int]) -> bool:
	return simulation.events.any(
		func(event: SimEvent) -> bool:
			return event.kind == SimEvent.Kind.SWAP and (event.actor in ids or event.target in ids)
	)
