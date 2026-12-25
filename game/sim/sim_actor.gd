class_name SimActor
extends RefCounted
## One actor of the simulation and the order it is following.

enum Order { NONE, MOVE, ATTACK }
## What a hunter knows of its prey on a floor with walls: it sees it, or it is on its way to where
## it last saw it.
enum Memory { NONE, SEES, SEEKS }

var id: int
## On the ground plane, in meters: x and y are the world's x and z.
var position: Vector2
var stats: ActorStats
var health: Health
var order := Order.NONE
## Destination of a move order.
var order_point: Vector2
## Actor id of an attack order.
var order_target: int
## The corners still to pass on the way around walls, and the tile the way leads to (`FloorRoutes`).
var route: Array[Vector2] = []
var route_tile: Vector2i
## Which side it goes around a body on (`BodyRules`): 1 or -1, twice that after turning back, and 0
## while it walks straight.
var turn: int
## Actor id this one attacks on its own while it can detect it. 0 means it only obeys commands.
var prey: int
var memory := Memory.NONE
## Where the prey was when it was last seen. Only with a memory.
var seen_at: Vector2
## Takes hits without losing health. Only a developer command turns it on.
var invincible := false
## A developer command added it: no scene set it up, so no scene draws it.
var added := false
var last_attack_tick: int
## Actor id of the attack being prepared, or 0 when none is.
var preparing: int
## The tick the prepared attack lands, or misses.
var strike_tick: int
## At most one item of each kind.
var worn: Dictionary[Item.Kind, Item] = {}


## The name of an order as text shows it, such as "move".
static func order_name(of_order: Order) -> String:
	var found: String = Order.find_key(of_order)
	return found.to_lower()


func _init(actor_id: int, actor_stats: ActorStats, start: Vector2) -> void:
	id = actor_id
	stats = actor_stats
	position = start
	health = Health.new(stats.max_health)
	# The first attack does not wait.
	last_attack_tick = -stats.attack.cooldown_ticks if stats.attack else 0


## Meters per second, with what is worn.
func speed() -> float:
	if worn.is_empty():
		return stats.speed
	var total := stats.speed
	for item: Item in worn.values():
		total += item.speed
	return maxf(total, 0.0)


## Of one hit, with what is worn. Only for an actor with an attack.
func damage() -> int:
	if worn.is_empty():
		return stats.attack.damage
	var total := stats.attack.damage
	for item: Item in worn.values():
		total += item.damage
	return maxi(total, 0)


## Returns what it wore of that kind, or null.
func wear(item: Item) -> Item:
	var old: Item = worn.get(item.kind)
	worn[item.kind] = item
	var total := stats.max_health
	for each: Item in worn.values():
		total += each.max_health
	health.set_maximum(maxi(total, 1))
	return old


## In the order of the kinds.
func worn_items() -> Array[Item]:
	var items: Array[Item] = []
	for kind: Item.Kind in Item.Kind.values():
		if worn.has(kind):
			items.append(worn[kind])
	return items
