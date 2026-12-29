class_name RandomKinds
extends RefCounted
## For `Robot`: the kinds of enemy of a random fight. A kind sets what makes it that kind, with
## random numbers, so that the rules of each are checked with more than the numbers of the game.

const PLAIN := "enemy"
const ALL: Array[String] = [PLAIN, "archer", "brute", "healer", "charger", "boss"]
## Arrows that a volley shoots at once.
const DIRECTIONS: Array[int] = [1, 2, 4, 8]
## Meters from a boss to each side of its room, at most.
const ROOM_SIDE := 8.0


## Turns random `stats` into those of a drawn kind, and gives them its name.
static func draw(stats: ActorStats, rng: Rng) -> void:
	var kind := ALL[rng.range_int(0, ALL.size() - 1)]
	stats.resource_name = kind
	if kind == "archer":
		_shoots(stats, rng)
	elif kind == "brute":
		_prepares(stats.attack, rng)
	elif kind == "healer":
		_heals(stats, rng)
	elif kind == "charger":
		_charges(stats.attack, rng)
	elif kind == "boss":
		_rules(stats, rng)


## The kinds that the enemies of this fight have, each once.
static func of(simulation: Simulation) -> Array[String]:
	var found: Array[String] = []
	for each: SimActor in simulation.actors():
		var kind := each.stats.resource_name
		if kind in ALL and kind not in found:
			found.append(kind)
	return found


## Keeps each boss in a room around where it stands, which its prey may leave.
static func keep_bosses_in(simulation: Simulation, rng: Rng) -> void:
	for each: SimActor in simulation.actors():
		if each.stats.volley != null:
			var low := Vector2(rng.range_float(1, ROOM_SIDE), rng.range_float(1, ROOM_SIDE))
			var high := Vector2(rng.range_float(1, ROOM_SIDE), rng.range_float(1, ROOM_SIDE))
			var room := Rect2(each.position - low, low + high)
			simulation.keep_in(each.id, room)


static func _shoots(stats: ActorStats, rng: Rng) -> void:
	stats.attack.reach = rng.range_float(3, 10)
	stats.attack.arrow_speed = rng.range_float(4, 20)
	stats.keep_distance = rng.range_float(1, 5)


static func _prepares(attack: AttackStats, rng: Rng) -> void:
	attack.prepare_ticks = rng.range_int(1, 60)


## Half of the healers can also shoot when alone, the others only keep away.
static func _heals(stats: ActorStats, rng: Rng) -> void:
	stats.heal = AttackStats.new()
	stats.heal.healing = rng.range_int(1, 20)
	stats.heal.reach = rng.range_float(1, 8)
	stats.heal.cooldown_ticks = rng.range_int(0, 80)
	stats.heal.prepare_ticks = rng.range_int(1, 60)
	_shoots(stats, rng)
	if rng.range_int(0, 1) == 0:
		stats.attack = AttackStats.new()


static func _charges(attack: AttackStats, rng: Rng) -> void:
	_prepares(attack, rng)
	attack.reach = rng.range_float(2, 8)
	attack.charge_speed = rng.range_float(4, 15)
	attack.stun_ticks = rng.range_int(0, 90)


## A boss slams and shoots all around, and is faster once hurt.
static func _rules(stats: ActorStats, rng: Rng) -> void:
	_prepares(stats.attack, rng)
	stats.volley = stats.attack.duplicate()
	stats.volley.reach = rng.range_float(3, 10)
	stats.volley.arrow_speed = rng.range_float(4, 20)
	stats.volley.directions = DIRECTIONS[rng.range_int(0, DIRECTIONS.size() - 1)]
	stats.haste = rng.range_float(1, 2)
	_changes(stats.volley_ability(), stats.attack)


## At half of its health it stops for a while and then has a ring too. It draws no number of its
## own, so that the fights of a seed without a boss that changes stay as they were.
static func _changes(ability: VolleyAbility, slam: AttackStats) -> void:
	ability.turn_ticks = 60 + slam.prepare_ticks
	ability.turned = slam.duplicate()
	ability.turned.reach = ability.attack.reach
	ability.turned.inner_reach = minf(slam.reach, ability.attack.reach / 2)
