class_name TextSize
## The larger text of the options: all labels, rich texts and buttons write larger, also new ones.
## Only the text grows, not the buttons of a fight: there is no room for larger ones upright.

const SCALE := 1.25
## Text of this size and larger, such as a title, stays: it is already large.
const LARGE_ALREADY := 40
## Where a control keeps its own size.
const META := &"normal_font_size"

static var _large := false


static func apply(tree: SceneTree, large: bool) -> void:
	_large = large
	if not tree.node_added.is_connected(_resize):
		tree.node_added.connect(_resize)
	for each: Node in tree.root.find_children("*", "Control", true, false):
		_resize(each)


## Gives `control` the size that the option has for it, after a fixed one.
static func give_back(control: Control, normal: int) -> void:
	control.set_meta(META, normal)
	_resize(control)


## For text that is drawn and not a label or a button.
static func is_large() -> bool:
	return _large


static func _resize(node: Node) -> void:
	if not (node is Label or node is Button or node is RichTextLabel):
		return
	var control: Control = node
	var of_size := "normal_font_size" if node is RichTextLabel else "font_size"
	if not (_large or control.has_meta(META)):
		return
	if not control.has_meta(META):
		control.set_meta(META, control.get_theme_font_size(of_size))
	var normal: int = control.get_meta(META)
	var grows := _large and normal < LARGE_ALREADY
	var size := roundi(normal * SCALE) if grows else normal
	control.add_theme_font_size_override(of_size, size)
