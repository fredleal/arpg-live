extends Node3D
## One item of each kind on the floor, a common, a magic and a rare one, a worn weapon to compare
## with, an enemy and a destination mark. It starts paused: tap an item to walk to it and take it.

const HERO_STATS: ActorStats = preload("res://features/hero/hero.tres")
const ENEMY_STATS: ActorStats = preload("res://features/enemy/enemy.tres")
const SWORD: Item = preload("res://features/loot/rusty_sword.tres")
const COAT: Item = preload("res://features/loot/padded_coat.tres")
const CHARM: Item = preload("res://features/loot/swift_charm.tres")
## Far enough that the hero drops all the items without moving.
const REACH := 6.0
const BLADE_PLACE := Vector2(1, -1)
## Each is [item, place, bonuses]: at the top of the screen, at the left and at the right.
const ON_FLOOR: Array = [
	[SWORD, Vector2(-3.8, -3.8), {}],
	[COAT, Vector2(-0.5, 5.5), {Item.Stat.ARMOR: 2}],
	[CHARM, Vector2(4.2, -1.8), {Item.Stat.ATTACK_SPEED: 10, Item.Stat.REACH: 20}],
]
const ENEMY_PLACE := Vector2(2.5, 2.5)
const WALK_TO := Vector2(0.5, -4)
## Longer than the attack cooldown, and than the walk to the blade and back.
const ORDER_TICKS := 40

var _hero_id: int

@onready var _world: World = $World
@onready var _room: Room = $Room
@onready var _hero: Hero = $Hero
@onready var _marker: DestinationMarker = $DestinationMarker
@onready var _orders: HeroOrders = $HeroOrders
@onready var _loot: LootView = $LootView


func _ready() -> void:
	_world.start(_room.bounds)
	var hero_stats: ActorStats = HERO_STATS.duplicate(true)
	hero_stats.attack.reach = REACH
	var simulation := _world.simulation
	_hero_id = simulation.add_actor(hero_stats, Vector2.ZERO)
	var blade := simulation.add_actor(_carrier(_blade()), BLADE_PLACE)
	var carriers: Array = ON_FLOOR.map(
		func(each: Array) -> int:
			var item := _with_bonuses(each[0], each[2])
			return simulation.add_actor(_carrier(item), each[1])
	)
	Enemy.add_to(self, _world, simulation.add_actor(_bystander(), ENEMY_PLACE))
	_orders.world = _world
	_orders.actor_id = _hero_id
	_wear(blade)
	for id: int in carriers:
		_order(SimCommand.attack(_hero_id, id))
	# One tick of the walk, so that the mark shows where the hero goes.
	_world.send(SimCommand.move(_hero_id, WALK_TO))
	_world.step()
	_world.paused = true
	_hero.follow(_world, _hero_id)
	_marker.follow(_world, _hero_id)
	_loot.follow(_world, _hero_id)


func _unhandled_input(event: InputEvent) -> void:
	if AnyPress.is_new(event):
		_world.paused = false


func _with_bonuses(base: Item, bonuses: Dictionary) -> Item:
	var item: Item = base.duplicate()
	# A new dictionary: the copy shares the one of the resource.
	var own: Dictionary[Item.Stat, int] = {}
	own.assign(bonuses)
	item.bonuses = own
	return item


## A better weapon than the one on the floor. Only this scene has it.
func _blade() -> Item:
	var blade := Item.new()
	blade.title = "Sharp blade"
	blade.damage = 7
	return blade


## An actor that stands, dies from one hit and drops this item.
func _carrier(item: Item) -> ActorStats:
	var entry := DropEntry.new()
	entry.item = item
	entry.weight = 1
	var table := DropTable.new()
	table.entries.append(entry)
	var stats := _bystander()
	stats.max_health = 1
	stats.drops = table
	return stats


func _bystander() -> ActorStats:
	var stats: ActorStats = ENEMY_STATS.duplicate()
	stats.speed = 0.0
	stats.detection = 0.0
	stats.drops = null
	return stats


func _wear(carrier_id: int) -> void:
	_order(SimCommand.attack(_hero_id, carrier_id))
	_order(SimCommand.move(_hero_id, BLADE_PLACE))
	_order(SimCommand.move(_hero_id, Vector2.ZERO))


func _order(command: SimCommand) -> void:
	_world.send(command)
	for tick in ORDER_TICKS:
		_world.step()
