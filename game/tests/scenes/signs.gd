extends Node3D
## Every meaning that has a color, side by side and standing still, without any color: warnings,
## heal, fury, stun, hits, items, chests, the exit and the small map. Each is told apart by a
## shape or a word.

const HERO_STATS: ActorStats = preload("res://features/hero/hero.tres")
const BRUTE: ActorStats = preload("res://features/brute/brute.tres")
const BOSS: ActorStats = preload("res://features/boss/boss.tres")
const CHARGER: ActorStats = preload("res://features/charger/charger.tres")
const HEALER: ActorStats = preload("res://features/healer/healer.tres")
const ITEMS: Array[Item] = [
	preload("res://features/loot/rusty_sword.tres"),
	preload("res://features/chest/plated_coat.tres"),
	preload("res://features/chest/winged_charm.tres"),
	preload("res://features/potion/healing_potion.tres"),
]
const MARKER: PackedScene = preload("res://features/loot/item_marker.tscn")
const CHEST: PackedScene = preload("res://features/chest/chest_marker.tscn")
const EXIT: PackedScene = preload("res://features/dungeon/exit_marker.tscn")
## Meters across and down the screen from one place to the next.
const COLUMN := 7.0
const ROW := 7.0

## Shows the larger text of the options.
@export var large := false

## Rows to draw everything lower: upright, the small map would cover the top.
var _lower := 0.0

@onready var _world: World = $World
@onready var _camera: IsoCamera = $IsoCamera


func _ready() -> void:
	_world.start(Rect2(-40, -40, 80, 80))
	_world.simulation.floor_map = _open_floor()
	_world.paused = true
	var screen := get_viewport().get_visible_rect().size
	_lower = 1.0 if screen.y > screen.x else 0.0
	_add_warnings()
	_add_things()
	_add_numbers()
	_fill_map()
	TextSize.apply(get_tree(), large)


func _exit_tree() -> void:
	if large:
		TextSize.apply(get_tree(), false)


## A place on the floor, from where it is on the screen: the column and the row, from the middle.
func _place(column: float, row: float) -> Vector2:
	return (Vector2(1, -1) * column * COLUMN + Vector2.ONE * (row + _lower) * ROW) / sqrt(2)


func _open_floor() -> FloorMap:
	var rows := PackedStringArray()
	for row in 40:
		rows.append(".".repeat(40))
	return FloorMap.new(Vector2i(-20, -20), rows)


func _add_warnings() -> void:
	# The first actor is the hero: the small map looks from it.
	var hero := _add(HERO_STATS, _place(0, 0.2))
	_prepare(_add(BRUTE, _place(-1, -1.6)), hero)
	var volley := _add(BOSS, _place(0, -1.6))
	volley.attack = BOSS.volley
	_prepare(volley, hero)
	var fury := _add(BOSS, _place(1, -1.6))
	fury.health.apply_damage(fury.health.maximum - 1)
	fury.changed_until = 1
	_add_ring(hero)
	var charger := _add(CHARGER, _place(-1, -0.6))
	_prepare(charger, hero)
	charger.charge = Charge.new()
	charger.charge.end = charger.position + _place(0.6, 0) - _place(0, 0)
	var healer := _add(HEALER, _place(1, -0.6))
	healer.attack = HEALER.heal
	_prepare(healer, fury)
	var stunned := _add(CHARGER, _place(0, -0.6))
	stunned.charge = Charge.new()
	stunned.charge.phase = Charge.Phase.STUN
	for actor: SimActor in _world.simulation.actors().slice(1):
		Enemy.add_to(self, _world, actor.id)


## Smaller than in a fight, so that it does not cover the other signs.
func _add_ring(hero: SimActor) -> void:
	var boss := _add(BOSS, _place(0, -2.5))
	boss.attack = BOSS.volley_ability().turned.duplicate()
	boss.attack.reach = 2.4
	boss.attack.inner_reach = 1.1
	_prepare(boss, hero)


func _add(stats: ActorStats, at: Vector2) -> SimActor:
	return _world.simulation.actor(_world.simulation.add_actor(stats, at))


## Halfway through the preparation of its attack on `target`.
func _prepare(actor: SimActor, target: SimActor) -> void:
	actor.preparing = target.id
	actor.strike_tick = actor.attack.prepare_ticks / 2
	actor.aim = ArrowRules.toward(actor.position, target.position)


## Items of each rarity and a potion, a shut and an opened chest, and a shut and an open exit.
func _add_things() -> void:
	for index in ITEMS.size():
		_add_item(index, _rare(ITEMS[index], index))
	for index in 2:
		var simulation := _world.simulation
		simulation.add_chest(_place(-1.1 + index * 0.7, 0.8), PackedInt32Array(), DropTable.new())
		var chest: Chest = simulation.chests[index]
		chest.opened = index == 1
		var marker: ChestMarker = CHEST.instantiate()
		add_child(marker)
		marker.show_chest(chest, "")
		var exit: ExitMarker = EXIT.instantiate()
		exit.camera = _camera
		add_child(exit)
		exit.show_at(_place(0.4 + index * 0.7, 0.8))
		exit.show_shut(index == 0)


## Common, magic and rare: the first item as it is, the next with one bonus, then with two.
func _rare(item: Item, bonuses: int) -> Item:
	if item.kind == Item.Kind.POTION:
		return item
	var copy: Item = item.duplicate()
	var stats: Array[Item.Stat] = [Item.Stat.HEALTH, Item.Stat.ARMOR]
	for stat: Item.Stat in stats.slice(0, bonuses):
		copy.bonuses[stat] = 2
	return copy


func _add_item(index: int, item: Item) -> void:
	var at := _place(-0.8 + index % 2 * 1.6, 1.4 + floorf(index / 2.0) * 0.95)
	var found := FloorItem.new(index + 1, item, at)
	var marker: ItemMarker = MARKER.instantiate()
	add_child(marker)
	marker.show_item(found, ITEMS[index] if index == 1 else null)


## A hit on an enemy, one on the hero and a heal.
func _add_numbers() -> void:
	var numbers: DamageNumbers = $Numbers
	numbers.world = _world
	numbers.add(_place(-0.6, 0.2), 12, false, false)
	numbers.add(_place(0.3, 0.2), 7, true, false)
	numbers.add_heal(_place(0.8, 0.2), 5)


## The small map with its marks close to the hero, where they are all seen.
func _fill_map() -> void:
	var at := _world.simulation.actor(1).position
	_world.simulation.chests[0].position = at + Vector2(-5, 5)
	_world.simulation.chests[1].position = at + Vector2(5, 5)
	var map: Minimap = $Minimap
	map.follow(_world, 1)
	map.exit = at + Vector2(5, -5)
	map.refresh()
