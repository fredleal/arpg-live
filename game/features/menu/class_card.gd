class_name ClassCard
extends Button
## One class on the choice of class: its picture, its name, one sentence and three bars. The whole
## card is the button.

## What a full bar stands for.
const MOST_HEALTH := 100.0
const LONGEST_REACH := 8.0
const HARDEST := 3.0
const WIDE := Vector2(360, 420)
const UPRIGHT := Vector2(640, 232)
## A bar takes what its name leaves. This much is left with three cards side by side in a square.
const LEAST_BAR := 40.0
## A card narrower than this has long texts: in a square window only words fit on it.
const NARROW := 240.0
const PADDING := 16
const BACK_OF_CARD := Color(0.07, 0.07, 0.1, 0.92)

var _parts := BoxContainer.new()
var _picture: ClassPicture
var _base := WIDE


func _init(hero_class: HeroClass) -> void:
	name = hero_class.id()
	add_theme_stylebox_override("focus", MenuRows.SELECTED)
	var back := StyleBoxFlat.new()
	back.bg_color = BACK_OF_CARD
	for state: String in ["normal", "hover", "pressed"]:
		add_theme_stylebox_override(state, back)
	_picture = ClassPicture.new(hero_class)
	_parts.add_child(_picture)
	_parts.add_child(_words(hero_class))
	_parts.set_anchors_and_offsets_preset(PRESET_FULL_RECT, PRESET_MODE_MINSIZE, PADDING)
	add_child(_parts)
	_ignore_presses(_parts)
	_parts.minimum_size_changed.connect(_fit)
	arrange(false)


## Picture over the words on a wide screen, and beside them on an upright one. Side by side, the
## cards can be narrower than `WIDE`, and without a picture.
func arrange(upright: bool, wide: float = WIDE.x) -> void:
	_parts.vertical = not upright
	_base = UPRIGHT if upright else Vector2(wide, WIDE.y)
	_picture.visible = _base.x >= NARROW
	_picture.custom_minimum_size = ClassPicture.SIZE if upright else ClassPicture.SHORT
	_fit()


## Larger text needs a higher card: a button does not grow with what is in it.
func _fit() -> void:
	var needed := _parts.get_combined_minimum_size().y + 2 * PADDING
	custom_minimum_size = Vector2(_base.x, maxf(_base.y, needed))


static func _words(hero_class: HeroClass) -> VBoxContainer:
	var words := VBoxContainer.new()
	words.size_flags_horizontal = SIZE_EXPAND_FILL
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.add_theme_constant_override("separation", 0)
	words.add_child(_label(hero_class.shown_name(), 32))
	words.add_child(_label(hero_class.about.get(Language.shown(), ""), 22))
	words.add_child(_bars(hero_class))
	return words


static func _label(text: String, size_of_font: int) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", size_of_font)
	return label


static func _bars(hero_class: HeroClass) -> GridContainer:
	var stats := hero_class.armed_stats()
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 0)
	_add_bar(grid, "HEALTH_BAR", stats.max_health / MOST_HEALTH)
	_add_bar(grid, "REACH_BAR", stats.attack.reach / LONGEST_REACH)
	_add_bar(grid, "DIFFICULTY_BAR", hero_class.difficulty / HARDEST)
	return grid


static func _add_bar(grid: GridContainer, text: String, full: float) -> void:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 20)
	grid.add_child(label)
	var bar := ProgressBar.new()
	bar.max_value = 1.0
	bar.step = 0.0
	bar.value = full
	bar.show_percentage = false
	bar.size_flags_horizontal = SIZE_EXPAND_FILL
	bar.size_flags_vertical = SIZE_SHRINK_CENTER
	bar.custom_minimum_size = Vector2(LEAST_BAR, 14)
	grid.add_child(bar)


static func _ignore_presses(node: Node) -> void:
	if node is Control:
		(node as Control).mouse_filter = MOUSE_FILTER_IGNORE
	for child: Node in node.get_children():
		_ignore_presses(child)
