class_name ItemMarker
extends Node3D
## One item on the floor: a shape for its kind, its name and how it compares with the worn one.
## The text is a `Control`, so the zoom of the camera does not change its size. It only draws.

const COLORS: Array[Color] = [
	Color(0.45, 1, 0.45), Color(1, 0.45, 0.4), Color(1, 0.85, 0.35), Color(0.85, 0.85, 0.85)
]

var _words := ItemText.new()

@onready var _shapes: Array[Node3D] = [$Weapon, $Armor, $Charm, $Potion]
@onready var _text: Control = $Text
@onready var _title: Label = $Text/Lines/Title
@onready var _adds: Label = $Text/Lines/Adds
@onready var _comparison: Label = $Text/Lines/Comparison


func _ready() -> void:
	# After the camera has moved, so that the name does not trail one frame behind.
	process_priority = 1


func _process(_delta: float) -> void:
	_place()


## `worn` is what the hero wears of that kind, or null.
func show_item(found: FloorItem, worn: Item) -> void:
	position = Vector3(found.position.x, 0, found.position.y)
	for kind in _shapes.size():
		_shapes[kind].visible = kind == found.item.kind
	if found.item.kind == Item.Kind.POTION:
		_show_potion(found.item)
	else:
		_show_gear(found.item, worn)
	_place()


## A potion has no rarity and replaces nothing, so it says what it does.
func _show_potion(potion: Item) -> void:
	_title.text = tr(potion.title)
	_title.self_modulate = Color.WHITE
	_adds.visible = false
	_comparison.text = tr("POTION_HEALS") % potion.heals
	_comparison.self_modulate = COLORS[ItemText.Verdict.BETTER]


func _show_gear(item: Item, worn: Item) -> void:
	_title.text = _words.title(item)
	_title.self_modulate = ItemText.color(item)
	_adds.text = _words.adds(item)
	# With nothing worn, the comparison already lists all that the item adds.
	_adds.visible = worn != null
	_comparison.text = _words.comparison(item, worn)
	_comparison.self_modulate = COLORS[ItemText.verdict(item, worn)]


## A `Control` neither moves nor hides with a `Node3D`.
func _place() -> void:
	var camera := get_viewport().get_camera_3d()
	_text.visible = camera != null and is_visible_in_tree()
	if _text.visible:
		# Centred under the shape, so that it does not cover a body that stands behind.
		var under := camera.unproject_position(global_position)
		_text.position = under + Vector2(-_text.size.x / 2, 12)
