class_name LootView
extends Node3D
## Shows the loot of one world: the items on the floor, and always what the hero wears and what
## each worn item adds. It only draws.

const MARKER: PackedScene = preload("res://features/loot/item_marker.tscn")

var _world: World
var _hero_id := 0
var _words := ItemText.new()

@onready var _floor: Node3D = $Floor
@onready var _worn: Array[Node] = $Hud/Panel/Worn.get_children()


## Call it again when the world has a new run.
func follow(world: World, hero_id: int) -> void:
	_world = world
	_hero_id = hero_id
	NodePool.free_all(_floor.get_children())
	refresh()


func _process(_delta: float) -> void:
	refresh()


func refresh() -> void:
	if _world == null:
		return
	var hero := _world.simulation.actor(_hero_id)
	# A run that was opened may not have this actor.
	if hero == null:
		return
	_show_floor(hero)
	_show_worn(hero)


func _show_floor(hero: SimActor) -> void:
	var items := _world.simulation.floor_items
	while _floor.get_child_count() < items.size():
		_floor.add_child(MARKER.instantiate())
	for index in _floor.get_child_count():
		var marker: ItemMarker = _floor.get_child(index)
		marker.visible = index < items.size()
		if marker.visible:
			var worn: Item = hero.worn.get(items[index].item.kind)
			marker.show_item(items[index], worn, hero.stats.attack)


## One line for each kind, in the color of the rarity of what is worn.
func _show_worn(hero: SimActor) -> void:
	var kinds: Array[String] = [tr("KIND_WEAPON"), tr("KIND_ARMOR"), tr("KIND_CHARM")]
	# The kinds that can be worn: the ones with a name here.
	for kind in kinds.size():
		var item: Item = hero.worn.get(kind)
		var line: Label = _worn[kind]
		var worn := tr("NOTHING_WORN")
		if item != null:
			worn = "%s (%s)" % [_words.title(item), _words.adds(item)]
		line.text = "%s: %s" % [kinds[kind], worn]
		line.self_modulate = Color.WHITE if item == null else ItemText.color(item)
