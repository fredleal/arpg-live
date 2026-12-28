class_name HeroOrders
extends Node
## What a player can ask of the hero. Any input, such as a pointer or a gamepad, calls this.

## In meters. A destination is rounded to it: nobody sees less, and a copied situation is shorter.
const PRECISION := Vector2(0.01, 0.01)
## 150 ms: a press this long before an action can start is kept until it can.
const EARLY_TICKS := 9
## In meters. Enemies this close to one of them are its group, for an aim.
const AIM_RADIUS := 2.0
## The reasons to ignore a command that end by themselves.
const PASSING: Array[String] = [
	CommandRules.DASH_NOT_READY,
	CommandRules.BLOW_NOT_READY,
	CommandRules.QUICK_NOT_READY,
	CommandRules.SKILL_NOT_READY,
	CommandRules.HEAVY_NOT_READY,
	CommandRules.HELD,
]

var world: World
var actor_id: int
## How many orders were given, so that a device can tell whether another one spoke after it.
var given := 0

## The tick of the run when the last dash was asked for.
var _dash_tick := -1
## The command that waits to start, or null, the run it is for and the last tick it may start at.
var _early: SimCommand
var _early_run: Simulation
var _early_until := 0


func _process(_delta: float) -> void:
	if _early == null:
		return
	var run := world.simulation
	if run != _early_run or run.tick_count > _early_until or is_over():
		_early = null
	elif CommandRules.why_ignored(run, _early).is_empty():
		_send(_early)
		_early = null


func move_to(point: Vector2) -> void:
	given += 1
	world.send(SimCommand.move(actor_id, point.snapped(PRECISION)))


func attack(target_id: int) -> void:
	# An attack that only chooses whom to hit leaves the walk, and a held direction, as they are.
	var target := world.simulation.actor(target_id)
	if not StrideRules.only_chooses(world.simulation, hero(), target):
		given += 1
	world.send(SimCommand.attack(actor_id, target_id))


## Swaps the item with the worn one of its kind, and walks to it first.
func take(item_id: int) -> void:
	given += 1
	world.send(SimCommand.take(actor_id, item_id))


## Drinks a potion. It is no order: the hero goes on with what it does, and a held direction too.
func drink() -> void:
	world.send(SimCommand.drink(actor_id))


## Opens the chest, and walks to it first.
func open(chest_id: int) -> void:
	given += 1
	world.send(SimCommand.open(actor_id, chest_id))


## Not counted in `given`: a direction still held goes on after the dash.
func dash(way: Vector2) -> void:
	_ask(SimCommand.dash(actor_id, way.snapped(PRECISION)))


## Not counted in `given` either: what the hero was doing goes on after the blow.
func blow() -> void:
	_ask(SimCommand.blow(actor_id))


## As a blow: what the hero was doing goes on.
func quick() -> void:
	_ask(SimCommand.quick(actor_id))


## The skill in `slot` of the bar, from 1, toward `way` of the floor, or without one at the
## nearest group. What the hero was doing goes on.
func skill(slot: int, way := Vector2.ZERO) -> void:
	_ask(SimCommand.skill_at(actor_id, slot, _skill_aim(slot, way)))


## Raises the weapon of the charged attack. Not counted in `given`: a held direction goes on.
func raise() -> void:
	_ask(SimCommand.heavy(actor_id))


## Lets the charged attack go toward `way`.
func let_go(way: Vector2) -> void:
	# A weapon that still waits to be raised is not raised after the press is over.
	if _early != null and _early.skill == "heavy":
		_early = null
	world.send(SimCommand.let_go(actor_id, way.snapped(PRECISION)))


## A blow at an aim, which only a spell has.
func cast(point: Vector2) -> void:
	world.send(SimCommand.cast(actor_id, point.snapped(PRECISION)))


## Whether a dash is asked for or under way. A walk sent now would lead back where it began.
func is_dashing() -> bool:
	var tick := world.simulation.tick_count
	return _dash_tick == tick or hero().is_dashing(tick + 1)


func hero() -> SimActor:
	return world.simulation.actor(actor_id)


## Whether the run is over for the hero: it died or it won.
func is_over() -> bool:
	return hero().health.is_dead() or world.simulation.winner == actor_id


## The actors the hero can attack now.
func targets() -> Array[SimActor]:
	return world.simulation.targets_of(actor_id)


## The items on the floor that the hero can take.
func items() -> Array[FloorItem]:
	if not hero().stats.picks_up:
		return []
	return world.simulation.floor_items


## The chests that the hero can try to open.
func shut_chests() -> Array[Chest]:
	if not hero().stats.picks_up:
		return []
	return world.simulation.chests.filter(func(each: Chest) -> bool: return not each.opened)


func _ask(command: SimCommand) -> void:
	_early = null
	if PASSING.has(CommandRules.why_ignored(world.simulation, command)):
		_early = command
		_early_run = world.simulation
		_early_until = world.simulation.tick_count + EARLY_TICKS
	else:
		_send(command)


func _send(command: SimCommand) -> void:
	if command.skill == "dash":
		_dash_tick = world.simulation.tick_count
	world.send(command)


## Where a skill is aimed, or `Vector2.INF` for one without an aim or without anything to aim at.
func _skill_aim(slot: int, way: Vector2) -> Vector2:
	var skills := hero().stats.skills
	if slot > skills.size() or skills[slot - 1].aim_reach(hero()) <= 0.0:
		return Vector2.INF
	var reach := skills[slot - 1].aim_reach(hero())
	var found := Vector2.INF
	if not skills[slot - 1].goes_a_way():
		found = AimRules.point(world.simulation, hero(), way, reach, AIM_RADIUS)
	if found == Vector2.INF and way != Vector2.ZERO:
		found = hero().position + way.normalized() * reach
	return found if found == Vector2.INF else found.snapped(PRECISION)
