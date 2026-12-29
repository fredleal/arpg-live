class_name SimActor
extends RefCounted
## One actor of the simulation and the order it is following.

enum Order { NONE, MOVE, ATTACK, TAKE, OPEN }
## What a hunter knows of its prey behind walls: it sees it, or walks to where it last saw it.
enum Memory { NONE, SEES, SEEKS }

var id: int
## On the ground plane, in meters: x and y are the world's x and z.
var position: Vector2:
	set(value):
		position = value
		if on_moved.is_valid():
			on_moved.call(self)
var on_moved: Callable  # Called with the actor after `position` is set (`NearBodies`).
var home: Vector2  # Where it started.
## It never leaves this area (`Simulation.keep_in`). Without a size it goes anywhere.
var room: Rect2
var stats: ActorStats
var health: Health
var order := Order.NONE
var order_point: Vector2  # Destination of a move order.
var order_target: int  # An actor, item or chest id, by the order: attack, take or open.
var chosen: int  # The enemy that its attack on the move takes first, or 0 (`StrideRules`).
## The corners still to pass on the way around walls, and the tile the way leads to (`FloorRoutes`).
var route: Array[Vector2] = []
var route_tile: Vector2i
## The side it goes around a body on (`BodyRules`): 1 or -1, 2 after turning back, 0 when straight.
var turn: int
## Actor id this one attacks on its own while it can detect it. 0 means it only obeys commands.
var prey: int
var memory := Memory.NONE
## Where the prey was when it was last seen. Only with a memory.
var seen_at: Vector2
var invincible := false  # Takes hits without losing health, by a developer command.
var shield: int  # Takes damage before the health does (`HealerRules`).
var changed_until: int  # The first tick after its change at half health, or 0 (`BossRules`).
var left_at: Vector2i  # The tick its prey left its room, and its health then (`BossRules`).
var guard: Guard  # Its last parry, or null before the first one.
## A developer command added it: no scene set it up, so no scene draws it.
var added := false
## The first tick it acts on: above 0 only for one that arrived during the run (`ArrivalRules`).
var first_tick: int
var last_attack_tick: int
var dash: Dash  # Its last dash, or null before the first one.
var blow_strike: int  # The tick the blow being prepared lands, or 0 when none is.
var blow_at: Vector2  # Where the spell being cast lands (`SpellRules`).
var blow_ready: int  # The first tick on which the next blow is allowed.
var quick_ready: int  # The first tick on which the next quick one is allowed (`QuickRules`).
var snared_until: int  # The first tick on which it moves again after a trap (`SnareSkill`).
var held_since: int  # The tick it raised its weapon (`HeavyRules`), or 0.
var heavy_ready: int  # The first tick on which it may raise it again.
var slowed_until: int  # The first tick on which it is no longer slow (`ZoneRules`).
var slow_percent: int  # Percent of its speed that the slow takes.
var spin_start: int  # The tick its spin began (`SpinSkill`), or 0.
var ready_at: Dictionary[String, int] = {}  # Ticks by name (`CommandAbility`).
var open_skills := 4  # The slots above this one are locked.
var filled: int  # Defeats that the skill without a clock has (`SkillRules`).
var refunded_tick: int  # The last tick a hit took time off the cooldowns.
var attack: AttackStats  # The one it uses now. Only a boss and a healer change it.
var prepared: AttackStats  # The last attack it prepared, or null.
var aim := Vector2.RIGHT  # Toward the target when the preparation began.
var preparing: int  # Actor id of the attack being prepared, or 0.
var strike_tick: int  # The tick the prepared attack lands, or misses.
var charge: Charge  # Its aim, run or stun as a charger, or null.
var worn: Dictionary[Item.Kind, Item] = {}  # At most one item of each kind.
## What changes its numbers: what is worn, and what was added during the run.
var modifiers := Modifiers.new()
var elements := ElementState.new()
## How many potions it carries, and of which one (`Potions`).
var potions: int
var potion: Item


## The name of an order as text shows it, such as "move".
static func order_name(of_order: Order) -> String:
	var found: String = Order.find_key(of_order)
	return found.to_lower()


func _init(actor_id: int, actor_stats: ActorStats, start: Vector2) -> void:
	id = actor_id
	stats = actor_stats
	position = start
	home = start
	attack = stats.attack
	health = Health.new(stats.max_health)
	# The first attack does not wait.
	last_attack_tick = -stats.first_wait()


## Whether a dash is under way on that tick.
func is_dashing(tick: int) -> bool:
	return dash != null and tick <= dash.end


## Drops the order and all done for it: the walk, the search, the preparation and the charge.
func halt() -> void:
	order = Order.NONE
	memory = Memory.NONE
	preparing = 0
	blow_strike = 0
	held_since = 0
	spin_start = 0
	charge = null
	route.clear()
	turn = 0


## Whether it may be at `at`: the edge of its room counts, and without a room it goes anywhere.
func is_in_room(at: Vector2) -> bool:
	return not room.has_area() or room.grow(Simulation.ARRIVAL_TOLERANCE).has_point(at)


## Brings it back into its room. Without one it goes anywhere.
func stay_in_room() -> void:
	if room.has_area():
		position = position.clamp(room.position, room.end)


## Meters per second, with its modifiers.
func speed() -> float:
	if modifiers.is_empty():
		return stats.speed * haste()
	return maxf(modifiers.apply(Item.Stat.SPEED, stats.speed), 0.0) * haste()


## Whether it has a haste and less than half of its health.
func is_enraged() -> bool:
	return stats.haste > 0.0 and health.current * 2 < health.maximum


func haste() -> float:
	return stats.haste if is_enraged() else 1.0


## Ticks from the last attack until `attack` is allowed.
func cooldown() -> int:
	return cooldown_of(attack)


## Ticks from one use of `used` to the next, with haste and its modifiers.
func cooldown_of(used: AttackStats) -> int:
	var faster := modifiers.apply(Item.Stat.ATTACK_SPEED, 1.0, 100.0)
	return roundi(used.cooldown_ticks / (haste() * faster))


## Meters that `used` hits from, with its modifiers.
func reach(used: AttackStats) -> float:
	return modifiers.apply(Item.Stat.REACH, used.reach)


## Of one hit of `used`, with its modifiers.
func damage(used: AttackStats) -> int:
	if modifiers.is_empty():
		return used.damage
	return maxi(int(modifiers.apply(Item.Stat.DAMAGE, used.damage)), 0)


## What is left of a hit of `amount` after the armor: a hit that does anything does at least 1.
func taken(amount: int) -> int:
	if amount <= 0:
		return amount
	return maxi(amount - int(modifiers.apply(Item.Stat.ARMOR, 0.0)), 1)


func add_modifier(modifier: Modifier) -> void:
	modifiers.add(modifier)
	_update_maximum_health()


## Takes away one that `add_modifier` was given.
func take_modifier(modifier: Modifier) -> void:
	modifiers.take(modifier)
	_update_maximum_health()


## Returns what it wore of that kind, or null.
func wear(item: Item) -> Item:
	var old: Item = worn.get(item.kind)
	worn[item.kind] = item
	attack = Item.basic_attack(self) if item.kind == Item.Kind.WEAPON else attack
	modifiers.set_items(worn.values())
	_update_maximum_health()
	return old


## In the order of the kinds.
func worn_items() -> Array[Item]:
	var items: Array[Item] = []
	for kind: Item.Kind in Item.Kind.values():
		if worn.has(kind):
			items.append(worn[kind])
	return items


func _update_maximum_health() -> void:
	var maximum := int(modifiers.apply(Item.Stat.HEALTH, stats.max_health))
	health.set_maximum(maxi(maximum, 1))
