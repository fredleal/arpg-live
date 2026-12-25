class_name Simulation
extends RefCounted
## The game without its looks: takes commands, advances one tick, gives back state and events.
## Actors act in the order they were added.

const TICKS_PER_SECOND := 60
## Meters. Absorbs float rounding, so that a move does not take one extra tick to arrive.
const ARRIVAL_TOLERANCE := 0.0001

var tick_count: int = 0
var seed_value: int
## The walkable area.
var bounds: Rect2
## The walls inside `bounds`, or null when all of it is floor. Set it before adding actors.
var floor_map: FloorMap
## Whether developer commands are obeyed. Without it they are ignored.
var allows_developer: bool
var rng: Rng
## What happened in the last tick.
var events: Array[SimEvent] = []
## The commands the last tick ignored, each as `command` and `reason` (`CommandRules`).
var ignored: Array[Dictionary] = []
## What lies on the floor, in the order it got there.
var floor_items: Array[FloorItem] = []

var _actors: Dictionary[int, SimActor] = {}
var _routes: FloorRoutes


func _init(run_seed: int, walkable: Rect2, developer: bool = false) -> void:
	seed_value = run_seed
	rng = Rng.new(run_seed)
	bounds = walkable
	allows_developer = developer


## Returns the id of the new actor. Ids start at 1.
func add_actor(stats: ActorStats, position: Vector2) -> int:
	var id := _actors.size() + 1
	_actors[id] = SimActor.new(id, stats, inside_bounds(position))
	return id


## Returns null for an unknown id.
func actor(id: int) -> SimActor:
	return _actors.get(id)


## In the order they were added.
func actors() -> Array[SimActor]:
	return _actors.values()


## From now on the hunter gives itself its orders, so commands to it do not last.
func hunt(hunter_id: int, prey_id: int) -> void:
	_actors[hunter_id].prey = prey_id


## Advances exactly one tick.
func step(commands: Array[SimCommand] = []) -> void:
	tick_count += 1
	events = []
	ignored = []
	for command: SimCommand in commands:
		_obey(command)
	for each: SimActor in _actors.values():
		if each.health.is_dead():
			continue
		if each.preparing != 0:
			_finish_preparing(each)
			continue
		if each.prey != 0:
			_decide(each)
		if each.order == SimActor.Order.MOVE:
			Walking.step(self, each, each.order_point)
			if each.position == each.order_point:
				each.order = SimActor.Order.NONE
		elif each.order == SimActor.Order.ATTACK:
			_fight(each, _actors[each.order_target])
	Loot.pick_up(self)


## The actors this one can attack: the others that are alive, in the order they were added.
func targets_of(attacker_id: int) -> Array[SimActor]:
	var targets: Array[SimActor] = []
	for each: SimActor in _actors.values():
		if each.id != attacker_id and not each.health.is_dead():
			targets.append(each)
	return targets


## The nearest point of the walkable area.
func inside_bounds(point: Vector2) -> Vector2:
	if floor_map != null:
		return floor_map.nearest(point)
	return point.clamp(bounds.position, bounds.end)


## The ways around walls. Null when all of the bounds is floor.
func routes() -> FloorRoutes:
	if _routes == null and floor_map != null:
		_routes = FloorRoutes.new(floor_map)
	return _routes


## Ends every order about an actor that has no health left. `step` calls it, and developer commands.
func die(dead: SimActor) -> void:
	dead.order = SimActor.Order.NONE
	dead.preparing = 0
	for each: SimActor in _actors.values():
		if each.preparing == dead.id:
			each.preparing = 0
		if each.order == SimActor.Order.ATTACK and each.order_target == dead.id:
			each.order = SimActor.Order.NONE
	events.append(SimEvent.new(SimEvent.Kind.DEATH, dead.id))
	Loot.drop(self, dead)


func _obey(command: SimCommand) -> void:
	var reason := CommandRules.why_ignored(self, command)
	if not reason.is_empty():
		ignored.append({"command": command, "reason": reason})
		return
	if command.kind != SimCommand.Kind.ORDER:
		DeveloperCommands.apply(self, command)
		return
	var subject := actor(command.actor)
	if command.order == SimActor.Order.ATTACK:
		subject.order_target = command.target
	else:
		subject.order_point = Walking.destination(self, subject, command.point)
		subject.route.clear()
	subject.order = command.order


func _decide(hunter: SimActor) -> void:
	var prey := _actors[hunter.prey]
	var detected := (
		hunter.stats.has_attack()
		and not prey.health.is_dead()
		and AttackRules.is_in_reach(hunter.position, prey.position, hunter.stats.detection)
	)
	hunter.order = SimActor.Order.ATTACK if detected else SimActor.Order.NONE
	hunter.order_target = prey.id


func _fight(attacker: SimActor, target: SimActor) -> void:
	var attack := attacker.stats.attack
	if not AttackRules.is_in_reach(attacker.position, target.position, attack.reach):
		Walking.step(self, attacker, target.position)
	if not AttackRules.is_in_reach(attacker.position, target.position, attack.reach):
		return
	if not AttackRules.is_cooldown_over(
		attacker.last_attack_tick, tick_count, attack.cooldown_ticks
	):
		return
	if attack.prepare_ticks > 0:
		attacker.preparing = target.id
		attacker.strike_tick = tick_count + attack.prepare_ticks
		events.append(SimEvent.new(SimEvent.Kind.PREPARE, attacker.id, target.id))
		return
	_hit(attacker, target)


## The attacker stands until the strike tick. A target that left the reach by then is missed.
func _finish_preparing(attacker: SimActor) -> void:
	if tick_count < attacker.strike_tick:
		return
	var target := _actors[attacker.preparing]
	attacker.preparing = 0
	# The cooldown counts from here, hit or miss.
	attacker.last_attack_tick = tick_count
	if AttackRules.is_in_reach(attacker.position, target.position, attacker.stats.attack.reach):
		_hit(attacker, target)


func _hit(attacker: SimActor, target: SimActor) -> void:
	var attack := attacker.stats.attack
	attacker.last_attack_tick = tick_count
	var damage := 0 if target.invincible else attacker.damage()
	target.health.apply_damage(damage)
	events.append(SimEvent.new(SimEvent.Kind.HIT, attacker.id, target.id, damage))
	if target.health.is_dead():
		die(target)
