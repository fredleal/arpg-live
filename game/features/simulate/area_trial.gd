class_name AreaTrial
extends RefCounted
## A crowd in an open room that a class fights with a robot, to count how many enemies each area
## hit reaches and how long the hero stands still (issue #350).

const ENEMY: ActorStats = preload("res://features/enemy/enemy.tres")
const ROOM := Rect2(0, 0, 24, 24)
const CROWD := 10
const WAVES := 4
const LIMIT := 120 * Simulation.TICKS_PER_SECOND

var simulation: Simulation
var ticks := 0
var still := 0
## The enemies each cast reached, by the name of its event.
var casts: Dictionary[String, Array] = {}

var _hero: SimActor
var _robot: Callable
## By the attack of a cast, the enemies its latest one has reached.
var _open: Dictionary[AttackStats, Dictionary] = {}


func _init(hero_class: HeroClass, robot: Callable, seed_value: int) -> void:
	simulation = Simulation.new(seed_value, ROOM)
	_robot = robot
	simulation.close_attackers = DungeonDescent.RULES.close_attackers
	# Where a robot goes that sees no enemy.
	simulation.exit_point = ROOM.get_center()
	var id := simulation.add_actor(hero_class.armed_stats(), ROOM.get_center())
	_hero = simulation.actor(id)


## Fights all waves, or until the hero dies.
func run() -> void:
	for wave in WAVES:
		_add_crowd()
		while ticks < LIMIT and not _hero.health.is_dead() and _foes() > 0:
			_step()


func standing_share() -> float:
	return float(still) / maxi(ticks, 1)


## Over every cast of every area hit.
func average_reached() -> float:
	var all: Array = []
	for each: Array in casts.values():
		all.append_array(each)
	var sum := 0
	for cast: Dictionary in all:
		sum += cast.size()
	return float(sum) / maxi(all.size(), 1)


## One line for each kind of area hit: its casts and the enemies each reached on average.
func lines() -> PackedStringArray:
	var found := PackedStringArray()
	for kind: String in casts:
		var sum := 0
		for cast: Dictionary in casts[kind]:
			sum += cast.size()
		var values := [kind, casts[kind].size(), float(sum) / casts[kind].size()]
		found.append("%s: %d casts, %.1f enemies each" % values)
	return found


func _add_crowd() -> void:
	# The crowd knows where the hero is, wherever it walks.
	var eager: ActorStats = ENEMY.duplicate()
	eager.detection = ROOM.size.length()
	for index in CROWD:
		var at := Vector2(simulation.rng.range_int(2, 21), simulation.rng.range_int(2, 4))
		var id := simulation.add_actor(eager, at)
		simulation.hunt(id, _hero.id)


func _foes() -> int:
	return simulation.targets_of(_hero.id).size()


func _step() -> void:
	var from := _hero.position
	var commands: Array[SimCommand] = _robot.call(simulation)
	simulation.step(commands)
	ticks += 1
	still += int(_hero.position == from)
	for event: SimEvent in simulation.events:
		if event.actor == _hero.id:
			_count(event)


func _count(event: SimEvent) -> void:
	var used := _cast_attack(event.kind)
	if used != null:
		var reached := {}
		for each: SimActor in simulation.actors():
			if event.kind == SimEvent.Kind.SNARE and each.snared_until > simulation.tick_count:
				reached[each.id] = true
		_open[used] = reached
		var name := str(SimEvent.Kind.find_key(event.kind)).to_lower()
		if not casts.has(name):
			casts[name] = []
		casts[name].append(reached)
	elif event.kind == SimEvent.Kind.HIT and _open.has(event.used):
		_open[event.used][event.target] = true


## The attack that a cast of this kind of event hits with, or null for an event that is no cast.
func _cast_attack(kind: SimEvent.Kind) -> AttackStats:
	if kind == SimEvent.Kind.BLOW:
		return _hero.stats.blow
	if kind == SimEvent.Kind.HEAVY:
		return _hero.stats.heavy
	for skill: CommandAbility in _hero.stats.skills:
		if _casts(skill, kind):
			return (skill as TitledSkill).attack
	return null


## Whether an event of this kind is a cast of `skill`. Only the skills of the archer are counted.
static func _casts(skill: CommandAbility, kind: SimEvent.Kind) -> bool:
	if skill is SnareSkill:
		return kind == SimEvent.Kind.SNARE
	if skill is RainSkill:
		return kind == SimEvent.Kind.RAIN
	var shot := skill as ShotSkill
	if shot == null:
		return false
	return kind == (SimEvent.Kind.VOLLEY if shot.leap == null else SimEvent.Kind.LEAP)
