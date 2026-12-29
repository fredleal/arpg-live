class_name Simulation
extends RefCounted
## The game without its looks: commands in, one tick, state and events out. Actors act in order.

const TICKS_PER_SECOND := 60
## Meters. Absorbs float rounding, so that a move takes no extra tick to arrive.
const ARRIVAL_TOLERANCE := 0.0001

var tick_count: int = 0
var seed_value: int
var hero_class: String  # The name of the class of the hero, or "" in runs without one.
var bounds: Rect2  # The walkable area.
## The walls inside `bounds`, or null when all of it is floor. Set it before adding actors.
var floor_map: FloorMap
var exit_point: Vector2  # The hero's goal (`Outcome`).
var exit_radius: float  # 0 means there is no exit.
var exit_guard: int  # Actor id that keeps the exit shut while it lives, or 0 (`Outcome`).
var close_attackers: int  # Close attacks on one prey at once, 0 for any (`CloseTurns`).
var allows_developer: bool  # Whether developer commands are obeyed; else they are ignored.
var winner: int  # Actor id of who has won for good, or 0 (`Outcome.settle`).
var rng: Rng
var events: Array[SimEvent] = []  # What happened in the last tick.
var arrows: Array[Arrow] = []  # In the air, in the order they were shot.
## The commands the last tick ignored, each as `command` and `reason` (`CommandRules`).
var ignored: Array[Dictionary] = []
## What lies on the floor, in the order it got there.
var floor_items: Array[FloorItem] = []
var zones: Array[Zone] = []  # What skills left on the floor, in the order they did.
## Who has not died yet, and who of them is near a point.
var near := NearBodies.new()
## How many items have got to the floor: the id of the last one (`Loot.lay`).
var items_laid: int
## In the order of their ids.
var chests: Array[Chest] = []
var waves := WaveRun.new()
var reactions: ReactionTable  # Without it elements do nothing (`ElementRules`).
var companion: SimActor  # Not one of the actors (`CompanionRules`). Null without one.
var power_ups := PowerUpState.new()  # Empty without a deck (`PowerUpRules`).
var rewards := RoomRewards.new()  # Empty in most runs (`RewardRules`).
var run_events := RunEventState.new()  # Empty in most runs (`RunEventRules`).
var marks := MarkRun.new()  # Without a table in most runs (`MarkRules`).
var gold := GoldState.new()  # Without a table in most runs (`GoldRules`).
var beat_ticks: int  # Ticks of a beat, 0 in most runs. What is automatic starts only on one.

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
	var added := SimActor.new(id, stats, inside_bounds(position))
	added.position = PlaceRules.place(self, added, added.position)
	_actors[id] = added
	near.add(added)
	if floor_map != null:
		routes().prepare(added.position)
	return id


func add_chest(at: Vector2, guards: PackedInt32Array, drops: DropTable) -> void:
	chests.append(Chest.new(chests.size() + 1, inside_bounds(at), guards, drops))


## Returns null for an unknown id.
func actor(id: int) -> SimActor:
	return _actors.get(id)


## In the order they were added.
func actors() -> Array[SimActor]:
	return _actors.values()


## From now on the hunter gives itself its orders, so commands to it do not last.
func hunt(hunter_id: int, prey_id: int) -> void:
	_actors[hunter_id].prey = prey_id


## From now on the actor stays in `area`. A boss also goes home when its prey is not in it.
func keep_in(actor_id: int, area: Rect2) -> void:
	var kept := _actors[actor_id]
	kept.room = area
	kept.position = kept.position.clamp(area.position, area.end)
	kept.home = kept.position


## Advances exactly one tick.
func step(commands: Array[SimCommand] = []) -> void:
	events = []
	ignored = []
	if PowerUpRules.stands_still(self, commands):
		return
	tick_count += 1
	if _routes != null:
		_routes.new_tick()
	for command: SimCommand in commands:
		_obey(command)
	ArrowRules.fly(self)
	ZoneRules.act(self)
	CompanionRules.act(self)
	for each: SimActor in near.living:
		if not each.health.is_dead() and each.first_tick <= tick_count:
			TargetRules.choose(self, each)
			_act(each)
	GuardRules.settle(self)
	WaveRules.step(self)
	RewardRules.step(self)
	RunEventRules.step(self)
	Loot.pick_up(self)
	MarkRules.pick_up(self)
	Outcome.settle(self)
	PowerUpRules.after_tick(self)


## The actors this one can attack: the living others that are not its allies, in the order added.
func targets_of(attacker_id: int) -> Array[SimActor]:
	return AttackRules.targets_of(self, actor(attacker_id))


## Whether an attack or a warning may start on this tick.
func is_on_beat() -> bool:
	return beat_ticks <= 0 or tick_count % beat_ticks == 0


## The nearest point of the walkable area.
func inside_bounds(point: Vector2) -> Vector2:
	if floor_map != null:
		return floor_map.nearest(point)
	return point.clamp(bounds.position, bounds.end)


## Whether no wall is between the two points.
func sees(from: Vector2, to: Vector2) -> bool:
	return floor_map == null or FloorSight.is_clear(floor_map, from, to)


## The ways around walls. Null when all of the bounds is floor. A door changes the floor.
func routes() -> FloorRoutes:
	if floor_map != null and (_routes == null or not _routes.is_of(floor_map)):
		_routes = FloorRoutes.new(floor_map)
	return _routes


## Ends every order about an actor without health left: `step` calls it, and developer commands.
func die(dead: SimActor) -> void:
	dead.halt()
	dead.dash = null
	near.remove(dead)
	for each: SimActor in near.living:
		if each.preparing == dead.id:
			each.preparing = 0
		if each.chosen == dead.id:
			each.chosen = 0
		if each.order == SimActor.Order.ATTACK and each.order_target == dead.id:
			each.order = SimActor.Order.NONE
	var death := SimEvent.new(SimEvent.Kind.DEATH, dead.id)
	death.at = dead.position
	events.append(death)
	SkillRules.count_defeat(self, dead)
	Loot.drop(self, dead)


func _obey(command: SimCommand) -> void:
	var reason := CommandRules.why_ignored(self, command)
	if not reason.is_empty():
		ignored.append({"command": command, "reason": reason})
		return
	if not (PowerUpRules.obeys(self, command) or Potions.obeys(self, command)):
		OrderRules.obey(self, command)


## What one living actor does in one tick.
func _act(each: SimActor) -> void:
	if ElementRules.suffer(self, each):
		each.held_since = 0
		return
	if tick_count < each.snared_until:
		return
	for ability: CommandAbility in each.stats.commands():
		if ability.goes_on(self, each):
			return
	var left := BossRules.is_left(self, each)
	if left:
		BossRules.go_home(each)
	if PrepareRules.holds(self, each):
		PrepareRules.finish(self, each)
		return
	if each.prey != 0 and not left:
		HuntRules.decide(self, each)
	OrderRules.follow(self, each)
	StrideRules.attack(self, each)
	each.stay_in_room()
