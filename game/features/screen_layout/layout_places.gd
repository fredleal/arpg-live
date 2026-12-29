class_name LayoutPlaces
extends RefCounted
## Moves controls of the game for a layout, and remembers where they were, to put them back before
## another layout takes them.

const PAUSE := 44.0
const FIELDS: PackedStringArray = [
	"anchor_left",
	"anchor_top",
	"anchor_right",
	"anchor_bottom",
	"offset_left",
	"offset_top",
	"offset_right",
	"offset_bottom",
	"scale",
	"color",
	"horizontal_alignment",
]

## What each moved control had, by the control.
var _before := {}


func restore() -> void:
	for control: Variant in _before:
		if not is_instance_valid(control):
			continue
		if control is SkillButton:
			control.square = false
			control.touch = false
		for field: String in _before[control]:
			control.set(field, _before[control][field])
		_restored(control)
	_before.clear()


## What a layout changed beside `FIELDS`.
func _restored(_control: Control) -> void:
	pass


## The map without its box, `side` wide, at `at`.
func _put_map(game: Node, at: Vector2, side: float) -> void:
	var box: ColorRect = game.get_node("Minimap/Box")
	_put(box, Rect2(at, box.size))
	box.scale = Vector2.ONE * (side / box.size.x)
	box.color.a = 0.0


func _put(control: Control, rect: Rect2) -> void:
	if not _before.has(control):
		var had := {}
		for field: String in FIELDS:
			if field in control:
				had[field] = control.get(field)
		_before[control] = had
	control.set_anchors_preset(Control.PRESET_TOP_LEFT)
	control.position = rect.position
	control.size = rect.size
